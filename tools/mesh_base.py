"""Reusable zero-dependency glTF 2.0 (.glb) PBR MeshBuilder for GameGonka 3D."""
import os
import json
import struct
import math
import numpy as np

MATERIALS = {
    "cast_alu":          ([0.66, 0.68, 0.72, 1.0], 0.85, 0.42),
    "billet_alu":        ([0.84, 0.86, 0.90, 1.0], 0.95, 0.18),
    "chrome":            ([0.95, 0.96, 0.98, 1.0], 1.00, 0.07),
    "dark_iron":         ([0.19, 0.20, 0.22, 1.0], 0.75, 0.55),
    "gunmetal":          ([0.32, 0.34, 0.38, 1.0], 0.82, 0.35),
    "hot_iron":          ([0.38, 0.25, 0.19, 1.0], 0.72, 0.58),
    "stainless_exhaust": ([0.72, 0.64, 0.52, 1.0], 0.92, 0.24),
    "titanium_blue":     ([0.42, 0.52, 0.82, 1.0], 0.94, 0.19),
    "red_crinkle":       ([0.76, 0.08, 0.08, 1.0], 0.30, 0.40),
    "red_anodized":      ([0.88, 0.09, 0.11, 1.0], 0.86, 0.20),
    "blue_nos":          ([0.05, 0.34, 0.88, 1.0], 0.65, 0.16),
    "blue_silicone":     ([0.05, 0.30, 0.85, 1.0], 0.02, 0.32),
    "brass":             ([0.82, 0.66, 0.24, 1.0], 0.92, 0.24),
    "rubber_tire":       ([0.07, 0.07, 0.08, 1.0], 0.00, 0.86),
    "rubber_belt":       ([0.10, 0.10, 0.11, 1.0], 0.00, 0.78),
    "carbon":            ([0.12, 0.13, 0.15, 1.0], 0.25, 0.28),
    "fabric_chute":      ([0.14, 0.14, 0.16, 1.0], 0.00, 0.92),
    "red_strap":         ([0.85, 0.12, 0.10, 1.0], 0.00, 0.75),
    "filter_red":        ([0.62, 0.09, 0.11, 1.0], 0.00, 0.84),
    "gold_cad":          ([0.78, 0.64, 0.28, 1.0], 0.85, 0.32),
}

def rot_matrix(rx=0.0, ry=0.0, rz=0.0):
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]], dtype=np.float64)
    Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]], dtype=np.float64)
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]], dtype=np.float64)
    return Rz @ Ry @ Rx

def basis_from_axis(axis):
    w = np.asarray(axis, dtype=np.float64)
    norm = np.linalg.norm(w)
    w = w / norm if norm > 1e-9 else np.array([0.0, 1.0, 0.0])
    ref = np.array([1.0, 0.0, 0.0]) if abs(w[0]) < 0.85 else np.array([0.0, 1.0, 0.0])
    u = np.cross(ref, w)
    u = u / np.linalg.norm(u)
    v = np.cross(w, u)
    return u, v, w

def bezier_pts(p0, p1, p2, p3, steps=14):
    p0, p1, p2, p3 = map(lambda x: np.asarray(x, dtype=np.float64), (p0, p1, p2, p3))
    pts = []
    for i in range(steps + 1):
        t = i / float(steps)
        mt = 1.0 - t
        pts.append((mt**3)*p0 + 3*(mt**2)*t*p1 + 3*mt*(t**2)*p2 + (t**3)*p3)
    return pts

class MeshBuilder:
    def __init__(self, name="Part"):
        self.name = name
        self.buckets = {}

    def _add_raw(self, pos, norm, idx, mat="cast_alu"):
        pos = np.asarray(pos, dtype=np.float32)
        norm = np.asarray(norm, dtype=np.float32)
        idx = np.asarray(idx, dtype=np.uint32)
        if pos.shape[0] == 0 or idx.shape[0] == 0:
            return
        nlen = np.linalg.norm(norm, axis=1, keepdims=True)
        nlen = np.where(nlen < 1e-7, 1.0, nlen)
        norm = (norm / nlen).astype(np.float32)
        if mat not in self.buckets:
            self.buckets[mat] = {"pos": [], "norm": [], "idx": [], "vcount": 0}
        b = self.buckets[mat]
        off = b["vcount"]
        b["pos"].append(pos)
        b["norm"].append(norm)
        b["idx"].append(idx + off)
        b["vcount"] += pos.shape[0]

    def add_box(self, center, size, rot=(0.0, 0.0, 0.0), mat="cast_alu"):
        cx, cy, cz = center
        hx, hy, hz = size[0]*0.5, size[1]*0.5, size[2]*0.5
        faces = [
            ([(hx,-hy,-hz), (hx,hy,-hz), (hx,hy,hz), (hx,-hy,hz)], (1,0,0)),
            ([(-hx,-hy,hz), (-hx,hy,hz), (-hx,hy,-hz), (-hx,-hy,-hz)], (-1,0,0)),
            ([(-hx,hy,-hz), (-hx,hy,hz), (hx,hy,hz), (hx,hy,-hz)], (0,1,0)),
            ([(-hx,-hy,hz), (-hx,-hy,-hz), (hx,-hy,-hz), (hx,-hy,hz)], (0,-1,0)),
            ([(-hx,-hy,hz), (hx,-hy,hz), (hx,hy,hz), (-hx,hy,hz)], (0,0,1)),
            ([(hx,-hy,-hz), (-hx,-hy,-hz), (-hx,hy,-hz), (hx,hy,-hz)], (0,0,-1)),
        ]
        R = rot_matrix(*rot)
        c_vec = np.array([cx, cy, cz], dtype=np.float64)
        pos_l, norm_l, idx_l = [], [], []
        for i, (verts, n) in enumerate(faces):
            base = i * 4
            rn = R @ np.array(n, dtype=np.float64)
            for v in verts:
                pos_l.append(R @ np.array(v, dtype=np.float64) + c_vec)
                norm_l.append(rn)
            idx_l.append([base, base+1, base+2])
            idx_l.append([base, base+2, base+3])
        self._add_raw(pos_l, norm_l, idx_l, mat)

    def add_cylinder(self, p0, p1, r0, r1=None, segs=20, cap0=True, cap1=True, mat="cast_alu"):
        if r1 is None:
            r1 = r0
        p0 = np.asarray(p0, dtype=np.float64)
        p1 = np.asarray(p1, dtype=np.float64)
        axis = p1 - p0
        length = np.linalg.norm(axis)
        if length < 1e-7:
            return
        u, v, w = basis_from_axis(axis)
        angles = np.linspace(0.0, 2.0*math.pi, segs, endpoint=False)
        ca, sa = np.cos(angles), np.sin(angles)
        slope = (r0 - r1) / length
        pos_l, norm_l, idx_l = [], [], []
        for i in range(segs):
            rd = ca[i]*u + sa[i]*v
            n = rd + slope*w
            n /= np.linalg.norm(n)
            pos_l.append(p0 + r0*rd); norm_l.append(n)
            pos_l.append(p1 + r1*rd); norm_l.append(n)
        for i in range(segs):
            ni = (i + 1) % segs
            idx_l.append([2*i, 2*ni, 2*ni+1])
            idx_l.append([2*i, 2*ni+1, 2*i+1])
        if cap0 and r0 > 1e-6:
            c_idx = len(pos_l); pos_l.append(p0); norm_l.append(-w)
            rs = len(pos_l)
            for i in range(segs):
                pos_l.append(p0 + r0*(ca[i]*u + sa[i]*v)); norm_l.append(-w)
            for i in range(segs):
                ni = (i + 1) % segs
                idx_l.append([c_idx, rs+ni, rs+i])
        if cap1 and r1 > 1e-6:
            c_idx = len(pos_l); pos_l.append(p1); norm_l.append(w)
            rs = len(pos_l)
            for i in range(segs):
                pos_l.append(p1 + r1*(ca[i]*u + sa[i]*v)); norm_l.append(w)
            for i in range(segs):
                ni = (i + 1) % segs
                idx_l.append([c_idx, rs+i, rs+ni])
        self._add_raw(pos_l, norm_l, idx_l, mat)

    def add_lathe(self, profile_zr, center, axis, segs=28, mat="cast_alu", smooth=True):
        center = np.asarray(center, dtype=np.float64)
        u, v, w = basis_from_axis(axis)
        pts = np.asarray(profile_zr, dtype=np.float64)
        m = len(pts)
        if m < 2:
            return
        angles = np.linspace(0.0, 2.0*math.pi, segs, endpoint=False)
        ca, sa = np.cos(angles), np.sin(angles)
        seg_normals = []
        for j in range(m - 1):
            dz = pts[j+1, 0] - pts[j, 0]
            dr = pts[j+1, 1] - pts[j, 1]
            nr, nw = dz, -dr
            l = math.hypot(nr, nw)
            seg_normals.append((nr/l, nw/l) if l > 1e-9 else (1.0, 0.0))
        pos_l, norm_l, idx_l = [], [], []
        if smooth:
            v_norms = []
            for j in range(m):
                if j == 0: v_norms.append(seg_normals[0])
                elif j == m - 1: v_norms.append(seg_normals[-1])
                else:
                    nr = seg_normals[j-1][0] + seg_normals[j][0]
                    nw = seg_normals[j-1][1] + seg_normals[j][1]
                    l = math.hypot(nr, nw)
                    v_norms.append((nr/l, nw/l) if l > 1e-9 else seg_normals[j])
            for j in range(m):
                zv, rv = pts[j, 0], max(0.0, pts[j, 1])
                nr, nw = v_norms[j]
                for i in range(segs):
                    rd = ca[i]*u + sa[i]*v
                    pos_l.append(center + zv*w + rv*rd)
                    norm_l.append(nr*rd + nw*w)
            for j in range(m - 1):
                for i in range(segs):
                    ni = (i + 1) % segs
                    a, b, c, d = j*segs+i, j*segs+ni, (j+1)*segs+ni, (j+1)*segs+i
                    idx_l.append([a, b, c]); idx_l.append([a, c, d])
        else:
            for j in range(m - 1):
                z0, r0 = pts[j, 0], max(0.0, pts[j, 1])
                z1, r1 = pts[j+1, 0], max(0.0, pts[j+1, 1])
                nr, nw = seg_normals[j]
                base = len(pos_l)
                for i in range(segs):
                    rd = ca[i]*u + sa[i]*v
                    n = nr*rd + nw*w
                    pos_l.append(center + z0*w + r0*rd); norm_l.append(n)
                    pos_l.append(center + z1*w + r1*rd); norm_l.append(n)
                for i in range(segs):
                    ni = (i + 1) % segs
                    idx_l.append([base+2*i, base+2*ni, base+2*ni+1])
                    idx_l.append([base+2*i, base+2*ni+1, base+2*i+1])
        self._add_raw(pos_l, norm_l, idx_l, mat)

    def add_torus(self, center, axis, major_r, minor_r, segs_major=28, segs_minor=14, mat="rubber_tire"):
        center = np.asarray(center, dtype=np.float64)
        u, v, w = basis_from_axis(axis)
        pos_l, norm_l, idx_l = [], [], []
        for i in range(segs_major):
            theta = 2.0*math.pi*i/segs_major
            rd = math.cos(theta)*u + math.sin(theta)*v
            rc = center + major_r*rd
            for j in range(segs_minor):
                phi = 2.0*math.pi*j/segs_minor
                n = math.cos(phi)*rd + math.sin(phi)*w
                pos_l.append(rc + minor_r*n); norm_l.append(n)
        for i in range(segs_major):
            ni = (i + 1) % segs_major
            for j in range(segs_minor):
                nj = (j + 1) % segs_minor
                a, b, c, d = i*segs_minor+j, ni*segs_minor+j, ni*segs_minor+nj, i*segs_minor+nj
                idx_l.append([a, b, c]); idx_l.append([a, c, d])
        self._add_raw(pos_l, norm_l, idx_l, mat)

    def add_tube(self, points, radii, segs=14, closed_ends=True, mat="stainless_exhaust"):
        pts = [np.asarray(p, dtype=np.float64) for p in points]
        n_pts = len(pts)
        if n_pts < 2:
            return
        r_arr = [float(radii)]*n_pts if isinstance(radii, (int, float)) else [float(r) for r in radii]
        tangents = []
        for i in range(n_pts):
            t = pts[1]-pts[0] if i == 0 else (pts[-1]-pts[-2] if i == n_pts-1 else pts[i+1]-pts[i-1])
            ln = np.linalg.norm(t)
            tangents.append(t/ln if ln > 1e-9 else np.array([0.0, 1.0, 0.0]))
        u0, v0, _ = basis_from_axis(tangents[0])
        frames = [(u0, v0)]
        for i in range(1, n_pts):
            tp, tc = tangents[i-1], tangents[i]
            up, _ = frames[-1]
            ra = np.cross(tp, tc)
            sa_v = np.linalg.norm(ra)
            ca_v = np.clip(np.dot(tp, tc), -1.0, 1.0)
            if sa_v > 1e-7:
                k = ra / sa_v
                ang = math.atan2(sa_v, ca_v)
                uc = up*math.cos(ang) + np.cross(k, up)*math.sin(ang) + k*np.dot(k, up)*(1.0 - math.cos(ang))
            else:
                uc = up
            uc = uc - np.dot(uc, tc)*tc
            uc /= np.linalg.norm(uc)
            frames.append((uc, np.cross(tc, uc)))
        angles = np.linspace(0.0, 2.0*math.pi, segs, endpoint=False)
        ca, sa = np.cos(angles), np.sin(angles)
        pos_l, norm_l, idx_l = [], [], []
        for i in range(n_pts):
            u, v = frames[i]
            r = r_arr[i]
            for j in range(segs):
                rd = ca[j]*u + sa[j]*v
                pos_l.append(pts[i] + r*rd); norm_l.append(rd)
        for i in range(n_pts - 1):
            for j in range(segs):
                nj = (j + 1) % segs
                a, b, c, d = i*segs+j, i*segs+nj, (i+1)*segs+nj, (i+1)*segs+j
                idx_l.append([a, b, c]); idx_l.append([a, c, d])
        self._add_raw(pos_l, norm_l, idx_l, mat)

    def add_volute(self, center, axis, r_min, r_max, tube_r_min, tube_r_max, turns=1.05, steps=32, segs=14, mat="chrome"):
        center = np.asarray(center, dtype=np.float64)
        u, v, _ = basis_from_axis(axis)
        pts, radii = [], []
        for i in range(steps + 1):
            t = i / float(steps)
            ang = t * turns * 2.0 * math.pi
            R = r_min + (r_max - r_min) * t
            pts.append(center + R*(math.cos(ang)*u + math.sin(ang)*v))
            radii.append(tube_r_min + (tube_r_max - tube_r_min)*t)
        ld = pts[-1] - pts[-2]
        ld /= np.linalg.norm(ld)
        pts.append(pts[-1] + ld*(tube_r_max*1.8))
        radii.append(tube_r_max*0.95)
        self.add_tube(pts, radii, segs=segs, mat=mat)

    def add_bolt_ring(self, center, axis, ring_r, bolt_r, bolt_h, count=8, mat="chrome"):
        center = np.asarray(center, dtype=np.float64)
        u, v, w = basis_from_axis(axis)
        for i in range(count):
            a = 2.0*math.pi*i/count
            bp = center + ring_r*(math.cos(a)*u + math.sin(a)*v)
            self.add_cylinder(bp, bp + bolt_h*w, bolt_r, bolt_r, segs=6, mat=mat)

    def add_pulley(self, center, axis, radius, width, mat="billet_alu", belt_mat="dark_iron"):
        center = np.asarray(center, dtype=np.float64)
        _, _, w = basis_from_axis(axis)
        hw = width*0.5
        prof = [(-hw,0), (-hw,radius), (-hw*0.72,radius), (-hw*0.65,radius*0.88),
                (hw*0.65,radius*0.88), (hw*0.72,radius), (hw,radius), (hw,0)]
        self.add_lathe(prof, center, w, segs=24, mat=mat, smooth=False)
        self.add_cylinder(center + hw*w, center + (hw+0.012)*w, radius*0.32, radius*0.28, segs=6, mat=belt_mat)

    def export_glb(self, filepath):
        os.makedirs(os.path.dirname(filepath) or ".", exist_ok=True)
        mat_names = list(self.buckets.keys())
        materials_json = []
        for mn in mat_names:
            color, metal, rough = MATERIALS.get(mn, ([0.7, 0.7, 0.7, 1.0], 0.5, 0.5))
            materials_json.append({
                "name": mn,
                "pbrMetallicRoughness": {"baseColorFactor": color, "metallicFactor": metal, "roughnessFactor": rough}
            })
        bin_chunks = bytearray()
        buffer_views, accessors, primitives = [], [], []
        def append_bytes(raw_bytes, target):
            while len(bin_chunks) % 4 != 0:
                bin_chunks.append(0)
            off = len(bin_chunks)
            bin_chunks.extend(raw_bytes)
            bv = len(buffer_views)
            buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(raw_bytes), "target": target})
            return bv
        for m_idx, mn in enumerate(mat_names):
            b = self.buckets[mn]
            pos = np.vstack(b["pos"]).astype(np.float32)
            norm = np.vstack(b["norm"]).astype(np.float32)
            idx = np.vstack(b["idx"]).astype(np.uint32).reshape(-1)
            pmin, pmax = pos.min(axis=0), pos.max(axis=0)
            bv_p = append_bytes(pos.tobytes(), 34962)
            acc_p = len(accessors)
            accessors.append({"bufferView": bv_p, "componentType": 5126, "count": int(pos.shape[0]),
                              "type": "VEC3", "min": [float(x) for x in pmin], "max": [float(x) for x in pmax]})
            bv_n = append_bytes(norm.tobytes(), 34962)
            acc_n = len(accessors)
            accessors.append({"bufferView": bv_n, "componentType": 5126, "count": int(norm.shape[0]), "type": "VEC3"})
            bv_i = append_bytes(idx.tobytes(), 34963)
            acc_i = len(accessors)
            accessors.append({"bufferView": bv_i, "componentType": 5125, "count": int(idx.shape[0]), "type": "SCALAR"})
            primitives.append({"attributes": {"POSITION": acc_p, "NORMAL": acc_n}, "indices": acc_i, "material": m_idx, "mode": 4})
        while len(bin_chunks) % 4 != 0:
            bin_chunks.append(0)
        gltf = {
            "asset": {"version": "2.0", "generator": "GameGonka MeshBase"},
            "scene": 0, "scenes": [{"name": self.name, "nodes": [0]}],
            "nodes": [{"name": self.name, "mesh": 0}],
            "meshes": [{"name": self.name, "primitives": primitives}],
            "materials": materials_json, "accessors": accessors,
            "bufferViews": buffer_views, "buffers": [{"byteLength": len(bin_chunks)}]
        }
        jbytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(jbytes) % 4 != 0:
            jbytes += b" "
        total_len = 12 + 8 + len(jbytes) + 8 + len(bin_chunks)
        with open(filepath, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, total_len))
            f.write(struct.pack("<II", len(jbytes), 0x4E4F534A))
            f.write(jbytes)
            f.write(struct.pack("<II", len(bin_chunks), 0x004E4942))
            f.write(bin_chunks)
        return os.path.getsize(filepath)
