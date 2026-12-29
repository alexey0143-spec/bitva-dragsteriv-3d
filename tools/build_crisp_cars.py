#!/usr/bin/env python3
"""
Precision Hard-Surface Automotive 3D Car Builder for Bitva Dragsteriv 3D (20 Legendary Cars).
- Catmull-Rom smooth multi-station profiles with crisp wheel arch cutouts & fender flares.
- Separate centered pivot nodes for all 4 wheels under Wheels_Stock (Wheel_FL/FR/RL/RR at exact axle centers,
  plus static Brake_FL/FR/RL/RR so calipers stay fixed while rims/spokes/tires spin cleanly in CarAssembler3D).
- Recessed headlights & grilles, distinct brand fascias, side mirrors, door seams, splitters, diffusers, exhausts, spoilers.
- Strictly zero hood boxes/bulges (no vaz_bulge/cowl) and single planar front/rear glass panes offset +0.010 m outward.
"""
import json
import math
import os
import struct

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_CARS_DIR = os.path.join(REPO_ROOT, "models", "cars")


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_mul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_norm(a):
    l = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
    if l < 1e-9:
        return (0.0, 1.0, 0.0)
    return (a[0] / l, a[1] / l, a[2] / l)


def rot_x(p, ang):
    c, s = math.cos(ang), math.sin(ang)
    return (p[0], p[1] * c - p[2] * s, p[1] * s + p[2] * c)


def rot_y(p, ang):
    c, s = math.cos(ang), math.sin(ang)
    return (p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c)


def rot_z(p, ang):
    c, s = math.cos(ang), math.sin(ang)
    return (p[0] * c - p[1] * s, p[0] * s + p[1] * c, p[2])


class PrimBuilder:
    def __init__(self):
        self.by_mat = {}

    def is_empty(self):
        return all(len(v[2]) == 0 for v in self.by_mat.values())

    def _bucket(self, mat):
        if mat not in self.by_mat:
            self.by_mat[mat] = [[], [], []]
        return self.by_mat[mat]

    def add_tri(self, mat, p0, p1, p2, n0=None, n1=None, n2=None):
        b = self._bucket(mat)
        pos, nrm, idx = b[0], b[1], b[2]
        if n0 is None:
            fn = v_norm(v_cross(v_sub(p1, p0), v_sub(p2, p0)))
            n0 = n1 = n2 = fn
        base = len(pos)
        pos.extend([p0, p1, p2])
        nrm.extend([n0, n1, n2])
        idx.extend([base, base + 1, base + 2])

    def add_quad(self, mat, p0, p1, p2, p3, n0=None, n1=None, n2=None, n3=None):
        b = self._bucket(mat)
        pos, nrm, idx = b[0], b[1], b[2]
        if n0 is None:
            fn = v_norm(v_cross(v_sub(p1, p0), v_sub(p2, p0)))
            n0 = n1 = n2 = n3 = fn
        base = len(pos)
        pos.extend([p0, p1, p2, p3])
        nrm.extend([n0, n1, n2, n3])
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])

    def add_box(self, mat, cx, cy, cz, sx, sy, sz, rx=0.0, ry=0.0, rz=0.0):
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        corners = [
            (-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
            (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz),
        ]

        def tf(p):
            if rx != 0.0:
                p = rot_x(p, rx)
            if ry != 0.0:
                p = rot_y(p, ry)
            if rz != 0.0:
                p = rot_z(p, rz)
            return (p[0] + cx, p[1] + cy, p[2] + cz)

        tc = [tf(c) for c in corners]
        faces = [
            (4, 5, 6, 7),
            (1, 0, 3, 2),
            (5, 1, 2, 6),
            (0, 4, 7, 3),
            (3, 7, 6, 2),
            (0, 1, 5, 4),
        ]
        for a, b, c, d in faces:
            self.add_quad(mat, tc[a], tc[b], tc[c], tc[d])

    def add_chamfer_box(self, mat, cx, cy, cz, sx, sy, sz, ch=0.02, rx=0.0, ry=0.0, rz=0.0):
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        c = min(ch, hx * 0.45, hy * 0.45)
        prof = [
            (-hx + c, -hy), (hx - c, -hy), (hx, -hy + c), (hx, hy - c),
            (hx - c, hy), (-hx + c, hy), (-hx, hy - c), (-hx, -hy + c),
        ]

        def tf(p):
            if rx != 0.0:
                p = rot_x(p, rx)
            if ry != 0.0:
                p = rot_y(p, ry)
            if rz != 0.0:
                p = rot_z(p, rz)
            return (p[0] + cx, p[1] + cy, p[2] + cz)

        n = len(prof)
        for i in range(n):
            x0, y0 = prof[i]
            x1, y1 = prof[(i + 1) % n]
            p0 = tf((x0, y0, -hz))
            p1 = tf((x1, y1, -hz))
            p2 = tf((x1, y1, hz))
            p3 = tf((x0, y0, hz))
            self.add_quad(mat, p0, p3, p2, p1)
        cf = tf((0.0, 0.0, hz))
        cb = tf((0.0, 0.0, -hz))
        for i in range(n):
            x0, y0 = prof[i]
            x1, y1 = prof[(i + 1) % n]
            self.add_tri(mat, cf, tf((x0, y0, hz)), tf((x1, y1, hz)))
            self.add_tri(mat, cb, tf((x1, y1, -hz)), tf((x0, y0, -hz)))

    def add_cyl(self, mat, p_start, p_end, r0, r1=None, segs=20, cap0=True, cap1=True):
        if r1 is None:
            r1 = r0
        axis = v_sub(p_end, p_start)
        length = math.sqrt(axis[0] ** 2 + axis[1] ** 2 + axis[2] ** 2)
        if length < 1e-7:
            return
        w = v_norm(axis)
        up = (0.0, 1.0, 0.0) if abs(w[1]) < 0.92 else (1.0, 0.0, 0.0)
        u = v_norm(v_cross(up, w))
        v = v_norm(v_cross(w, u))

        ring0, ring1, nrms = [], [], []
        slope = (r0 - r1) / length
        for i in range(segs):
            ang = (2.0 * math.pi * i) / segs
            ca, sa = math.cos(ang), math.sin(ang)
            radial = (u[0] * ca + v[0] * sa, u[1] * ca + v[1] * sa, u[2] * ca + v[2] * sa)
            ring0.append(v_add(p_start, v_mul(radial, r0)))
            ring1.append(v_add(p_end, v_mul(radial, r1)))
            nrms.append(v_norm(v_add(radial, v_mul(w, slope))))

        for i in range(segs):
            j = (i + 1) % segs
            self.add_quad(mat, ring0[i], ring0[j], ring1[j], ring1[i], nrms[i], nrms[j], nrms[j], nrms[i])

        if cap0 and r0 > 1e-5:
            nw = v_mul(w, -1.0)
            for i in range(segs):
                j = (i + 1) % segs
                self.add_tri(mat, p_start, ring0[j], ring0[i], nw, nw, nw)
        if cap1 and r1 > 1e-5:
            for i in range(segs):
                j = (i + 1) % segs
                self.add_tri(mat, p_end, ring1[i], ring1[j], w, w, w)

    def add_lathe_x(self, mat, cx, cy, cz, profile_xr, segs=32):
        rings = []
        r_nrms = []
        m = len(profile_xr)
        for k in range(m):
            lx, r = profile_xr[k]
            prev_x, prev_r = profile_xr[max(0, k - 1)]
            next_x, next_r = profile_xr[min(m - 1, k + 1)]
            dx = next_x - prev_x
            dr = next_r - prev_r
            nx_comp, nr_comp = -dr, dx
            nl = math.sqrt(nx_comp * nx_comp + nr_comp * nr_comp)
            if nl < 1e-8:
                nx_comp, nr_comp = 0.0, 1.0
            else:
                nx_comp /= nl
                nr_comp /= nl
            pts = []
            ns = []
            for i in range(segs):
                ang = (2.0 * math.pi * i) / segs
                ca, sa = math.cos(ang), math.sin(ang)
                pts.append((cx + lx, cy + r * ca, cz + r * sa))
                ns.append(v_norm((nx_comp, nr_comp * ca, nr_comp * sa)))
            rings.append(pts)
            r_nrms.append(ns)

        for k in range(m - 1):
            r0, r1 = rings[k], rings[k + 1]
            n0, n1 = r_nrms[k], r_nrms[k + 1]
            for i in range(segs):
                j = (i + 1) % segs
                p00, p01, p11, p10 = r0[i], r0[j], r1[j], r1[i]
                fn = v_cross(v_sub(p01, p00), v_sub(p11, p00))
                if v_dot(fn, n0[i]) >= 0.0:
                    self.add_quad(mat, p00, p01, p11, p10, n0[i], n0[j], n1[j], n1[i])
                else:
                    self.add_quad(mat, p00, p10, p11, p01, n0[i], n1[i], n1[j], n0[j])

    def add_torus(self, mat, center, axis_dir, major_r, minor_r, seg_maj=24, seg_min=10):
        w = v_norm(axis_dir)
        up = (0.0, 1.0, 0.0) if abs(w[1]) < 0.92 else (1.0, 0.0, 0.0)
        u = v_norm(v_cross(up, w))
        v = v_norm(v_cross(w, u))
        rings = []
        nrms = []
        for i in range(seg_maj):
            t = (2.0 * math.pi * i) / seg_maj
            ct, st = math.cos(t), math.sin(t)
            rad_dir = (u[0] * ct + v[0] * st, u[1] * ct + v[1] * st, u[2] * ct + v[2] * st)
            c_pt = v_add(center, v_mul(rad_dir, major_r))
            pts, ns = [], []
            for j in range(seg_min):
                phi = (2.0 * math.pi * j) / seg_min
                cp, sp = math.cos(phi), math.sin(phi)
                n = v_norm((rad_dir[0] * cp + w[0] * sp, rad_dir[1] * cp + w[1] * sp, rad_dir[2] * cp + w[2] * sp))
                pts.append(v_add(c_pt, v_mul(n, minor_r)))
                ns.append(n)
            rings.append(pts)
            nrms.append(ns)

        for i in range(seg_maj):
            ni = (i + 1) % seg_maj
            for j in range(seg_min):
                nj = (j + 1) % seg_min
                p00, p01, p11, p10 = rings[i][j], rings[i][nj], rings[ni][nj], rings[ni][j]
                fn = v_cross(v_sub(p10, p00), v_sub(p11, p00))
                if v_dot(fn, nrms[i][j]) >= 0:
                    self.add_quad(mat, p00, p10, p11, p01, nrms[i][j], nrms[ni][j], nrms[ni][nj], nrms[i][nj])
                else:
                    self.add_quad(mat, p00, p01, p11, p10, nrms[i][j], nrms[i][nj], nrms[ni][nj], nrms[ni][j])

    def add_tube_path(self, mat, pts, radius, segs=10, cap_ends=True):
        if len(pts) < 2:
            return
        rings = []
        r_nrms = []
        prev_u = None
        for idx, p in enumerate(pts):
            if idx == 0:
                t = v_sub(pts[1], pts[0])
            elif idx == len(pts) - 1:
                t = v_sub(pts[-1], pts[-2])
            else:
                t = v_sub(pts[idx + 1], pts[idx - 1])
            w = v_norm(t)
            if prev_u is None:
                up = (0.0, 1.0, 0.0) if abs(w[1]) < 0.9 else (1.0, 0.0, 0.0)
                u = v_norm(v_cross(up, w))
            else:
                dot = v_dot(prev_u, w)
                u_proj = v_sub(prev_u, v_mul(w, dot))
                if math.sqrt(u_proj[0] ** 2 + u_proj[1] ** 2 + u_proj[2] ** 2) < 1e-5:
                    up = (0.0, 1.0, 0.0) if abs(w[1]) < 0.9 else (1.0, 0.0, 0.0)
                    u = v_norm(v_cross(up, w))
                else:
                    u = v_norm(u_proj)
            v = v_norm(v_cross(w, u))
            prev_u = u
            ring, ns = [], []
            for s in range(segs):
                a = (2.0 * math.pi * s) / segs
                ca, sa = math.cos(a), math.sin(a)
                n = v_norm((u[0] * ca + v[0] * sa, u[1] * ca + v[1] * sa, u[2] * ca + v[2] * sa))
                ring.append(v_add(p, v_mul(n, radius)))
                ns.append(n)
            rings.append(ring)
            r_nrms.append(ns)

        for k in range(len(rings) - 1):
            for s in range(segs):
                ns_i = (s + 1) % segs
                p00, p01, p11, p10 = rings[k][s], rings[k][ns_i], rings[k + 1][ns_i], rings[k + 1][s]
                fn = v_cross(v_sub(p01, p00), v_sub(p11, p00))
                if v_dot(fn, r_nrms[k][s]) >= 0:
                    self.add_quad(mat, p00, p01, p11, p10, r_nrms[k][s], r_nrms[k][ns_i], r_nrms[k + 1][ns_i], r_nrms[k + 1][s])
                else:
                    self.add_quad(mat, p00, p10, p11, p01, r_nrms[k][s], r_nrms[k + 1][s], r_nrms[k + 1][ns_i], r_nrms[k][ns_i])
        if cap_ends:
            w0 = v_mul(v_norm(v_sub(pts[1], pts[0])), -1.0)
            w1 = v_norm(v_sub(pts[-1], pts[-2]))
            for s in range(segs):
                ns_i = (s + 1) % segs
                self.add_tri(mat, pts[0], rings[0][ns_i], rings[0][s], w0, w0, w0)
                self.add_tri(mat, pts[-1], rings[-1][s], rings[-1][ns_i], w1, w1, w1)


COMMON_MATERIALS = {
    "dark_trim": {"color": [0.07, 0.075, 0.085, 1.0], "metal": 0.16, "rough": 0.58},
    "rubber_seal": {"color": [0.04, 0.042, 0.048, 1.0], "metal": 0.05, "rough": 0.85},
    "glass_tint": {"color": [0.03, 0.04, 0.06, 0.85], "metal": 0.25, "rough": 0.06, "alpha": "BLEND"},
    "grille_mesh": {"color": [0.045, 0.05, 0.058, 1.0], "metal": 0.42, "rough": 0.55},
    "carbon": {"color": [0.085, 0.09, 0.10, 1.0], "metal": 0.30, "rough": 0.26},
    "chrome": {"color": [0.91, 0.93, 0.96, 1.0], "metal": 0.96, "rough": 0.08},
    "headlight": {"color": [0.96, 0.98, 1.0, 1.0], "metal": 0.1, "rough": 0.08, "emissive": [0.90, 0.95, 1.0]},
    "amber_light": {"color": [1.0, 0.56, 0.06, 1.0], "metal": 0.1, "rough": 0.16, "emissive": [0.68, 0.34, 0.02]},
    "taillight": {"color": [0.94, 0.05, 0.05, 1.0], "metal": 0.15, "rough": 0.12, "emissive": [0.85, 0.04, 0.04]},
    "exhaust_tip": {"color": [0.76, 0.78, 0.82, 1.0], "metal": 0.94, "rough": 0.15},
    "titanium_blue": {"color": [0.24, 0.50, 0.90, 1.0], "metal": 0.94, "rough": 0.16},
    "chassis_steel": {"color": [0.15, 0.16, 0.18, 1.0], "metal": 0.60, "rough": 0.48},
    "cast_alu": {"color": [0.68, 0.71, 0.75, 1.0], "metal": 0.82, "rough": 0.36},
    "billet_alu": {"color": [0.86, 0.89, 0.93, 1.0], "metal": 0.95, "rough": 0.14},
    "interior_dark": {"color": [0.075, 0.08, 0.09, 1.0], "metal": 0.08, "rough": 0.82},
    "seat_red": {"color": [0.72, 0.10, 0.10, 1.0], "metal": 0.06, "rough": 0.70},
    "rollcage_red": {"color": [0.82, 0.12, 0.10, 1.0], "metal": 0.45, "rough": 0.28},
    "rollcage_chrome": {"color": [0.86, 0.89, 0.93, 1.0], "metal": 0.94, "rough": 0.14},
    "gauge_glow": {"color": [1.0, 0.46, 0.10, 1.0], "metal": 0.05, "rough": 0.2, "emissive": [0.90, 0.40, 0.08]},
    "rubber_tire": {"color": [0.065, 0.068, 0.075, 1.0], "metal": 0.04, "rough": 0.85},
    "rim_black": {"color": [0.09, 0.095, 0.11, 1.0], "metal": 0.80, "rough": 0.22},
    "rim_silver": {"color": [0.82, 0.85, 0.89, 1.0], "metal": 0.92, "rough": 0.14},
    "rim_gold": {"color": [0.86, 0.69, 0.24, 1.0], "metal": 0.90, "rough": 0.16},
    "rim_bronze": {"color": [0.58, 0.42, 0.24, 1.0], "metal": 0.86, "rough": 0.20},
    "rim_gunmetal": {"color": [0.28, 0.30, 0.34, 1.0], "metal": 0.88, "rough": 0.18},
    "brake_disc": {"color": [0.64, 0.66, 0.70, 1.0], "metal": 0.88, "rough": 0.24},
    "caliper_red": {"color": [0.86, 0.10, 0.08, 1.0], "metal": 0.38, "rough": 0.24},
    "caliper_gold": {"color": [0.90, 0.70, 0.12, 1.0], "metal": 0.46, "rough": 0.22},
    "gold_anodized": {"color": [0.92, 0.72, 0.16, 1.0], "metal": 0.90, "rough": 0.16},
    "red_anodized": {"color": [0.86, 0.12, 0.14, 1.0], "metal": 0.82, "rough": 0.20},
    "blue_anodized": {"color": [0.12, 0.42, 0.92, 1.0], "metal": 0.82, "rough": 0.20},
    "stripe_black": {"color": [0.07, 0.075, 0.085, 1.0], "metal": 0.25, "rough": 0.30},
}


def add_quad_outward(pb, mat, p0, p1, p2, p3, outward_hint):
    fn = v_cross(v_sub(p1, p0), v_sub(p2, p0))
    if v_dot(fn, outward_hint) >= 0.0:
        n = v_norm(fn)
        pb.add_quad(mat, p0, p1, p2, p3, n, n, n, n)
    else:
        fn2 = v_cross(v_sub(p3, p0), v_sub(p2, p0))
        n = v_norm(fn2)
        pb.add_quad(mat, p0, p3, p2, p1, n, n, n, n)


def add_tri_outward(pb, mat, p0, p1, p2, outward_hint):
    fn = v_cross(v_sub(p1, p0), v_sub(p2, p0))
    if v_dot(fn, outward_hint) >= 0.0:
        n = v_norm(fn)
        pb.add_tri(mat, p0, p1, p2, n, n, n)
    else:
        fn2 = v_cross(v_sub(p2, p0), v_sub(p1, p0))
        n = v_norm(fn2)
        pb.add_tri(mat, p0, p2, p1, n, n, n)


def write_car_glb(filepath, root_name, mesh_nodes, wheel_children, brake_pbs, empty_mounts, custom_mats=None):
    """
    Writes a clean glTF 2.0 binary (.glb) with:
    - BodyShell, Glass, Trim, Interior
    - Wheels_Stock parent node containing 4 centered wheel MeshInstance3D nodes (Wheel_FL/FR/RL/RR)
      whose local origin (0,0,0) is the exact axle center!
    - Brake calipers placed inside Trim (static on chassis) so calipers never orbit with spinning rims!
    - All 11 Mount_* empty Node3D slots.
    """
    mat_defs = dict(COMMON_MATERIALS)
    if custom_mats:
        mat_defs.update(custom_mats)

    used_mat_names = []
    mat_index_map = {}

    def get_mat_idx(mname):
        if mname not in mat_index_map:
            mat_index_map[mname] = len(used_mat_names)
            used_mat_names.append(mname)
        return mat_index_map[mname]

    for _, pb in mesh_nodes:
        for mname in pb.by_mat.keys():
            if mname.startswith("paint_"):
                get_mat_idx(mname)

    bin_chunks = bytearray()
    buffer_views = []
    accessors = []
    gltf_meshes = []
    gltf_nodes = []

    def pad4(ba):
        rem = len(ba) % 4
        if rem:
            ba.extend(b"\x00" * (4 - rem))

    def append_vec3_accessor(vecs):
        pad4(bin_chunks)
        offset = len(bin_chunks)
        mins = [1e9, 1e9, 1e9]
        maxs = [-1e9, -1e9, -1e9]
        for x, y, z in vecs:
            bin_chunks.extend(struct.pack("<fff", x, y, z))
            if x < mins[0]:
                mins[0] = x
            if y < mins[1]:
                mins[1] = y
            if z < mins[2]:
                mins[2] = z
            if x > maxs[0]:
                maxs[0] = x
            if y > maxs[1]:
                maxs[1] = y
            if z > maxs[2]:
                maxs[2] = z
        length = len(bin_chunks) - offset
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": length, "target": 34962})
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx,
            "componentType": 5126,
            "count": len(vecs),
            "type": "VEC3",
            "min": [round(v, 6) for v in mins],
            "max": [round(v, 6) for v in maxs],
        })
        return acc_idx

    def append_idx_accessor(indices, max_vert):
        pad4(bin_chunks)
        offset = len(bin_chunks)
        use_u32 = max_vert >= 65535
        if use_u32:
            for idx in indices:
                bin_chunks.extend(struct.pack("<I", idx))
            comp_type = 5125
        else:
            for idx in indices:
                bin_chunks.extend(struct.pack("<H", idx))
            comp_type = 5123
        length = len(bin_chunks) - offset
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": length, "target": 34963})
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx,
            "componentType": comp_type,
            "count": len(indices),
            "type": "SCALAR",
        })
        return acc_idx

    def build_gltf_mesh(m_title, pb):
        ordered_items = sorted(pb.by_mat.items(), key=lambda kv: (0 if kv[0].startswith("paint_") else 1))
        prims = []
        for mname, (pos, nrm, idx) in ordered_items:
            if not idx:
                continue
            midx = get_mat_idx(mname)
            p_acc = append_vec3_accessor(pos)
            n_acc = append_vec3_accessor(nrm)
            i_acc = append_idx_accessor(idx, len(pos))
            prims.append({"attributes": {"POSITION": p_acc, "NORMAL": n_acc}, "indices": i_acc, "material": midx})
        if not prims:
            return None
        mesh_idx = len(gltf_meshes)
        gltf_meshes.append({"name": m_title, "primitives": prims})
        return mesh_idx

    root_children = []
    gltf_nodes.append({"name": root_name, "children": root_children})

    for nname, pb in mesh_nodes:
        m_idx = build_gltf_mesh(nname + "_Mesh", pb)
        if m_idx is not None:
            node_idx = len(gltf_nodes)
            gltf_nodes.append({"name": nname, "mesh": m_idx})
            root_children.append(node_idx)

    # Wheels_Stock container with 4 individual centered wheel nodes
    wheels_stock_children = []
    wheels_stock_idx = len(gltf_nodes)
    gltf_nodes.append({"name": "Wheels_Stock", "children": wheels_stock_children})
    root_children.append(wheels_stock_idx)

    for w_name, w_pos, w_pb in wheel_children:
        m_idx = build_gltf_mesh(w_name + "_Mesh", w_pb)
        if m_idx is not None:
            w_node_idx = len(gltf_nodes)
            gltf_nodes.append({
                "name": w_name,
                "translation": [round(float(v), 5) for v in w_pos],
                "mesh": m_idx,
            })
            wheels_stock_children.append(w_node_idx)

    # Static brake calipers (under ChassisBrakes node so they don't spin with rims and hide when drag wheels replace stock)
    if brake_pbs is not None and not brake_pbs.is_empty():
        bm_idx = build_gltf_mesh("Brakes_Static_Mesh", brake_pbs)
        if bm_idx is not None:
            bn_idx = len(gltf_nodes)
            gltf_nodes.append({"name": "Brakes_Static", "mesh": bm_idx})
            root_children.append(bn_idx)

    for mname, trans, rot in empty_mounts:
        nd = {
            "name": mname,
            "translation": [round(float(v), 5) for v in trans],
            "rotation": [float(v) for v in rot] if rot is not None else [0.0, 0.0, 0.0, 1.0],
        }
        node_idx = len(gltf_nodes)
        gltf_nodes.append(nd)
        root_children.append(node_idx)

    gltf_materials = []
    for mname in used_mat_names:
        md = mat_defs[mname]
        gm = {
            "name": mname,
            "pbrMetallicRoughness": {
                "baseColorFactor": md["color"],
                "metallicFactor": md["metal"],
                "roughnessFactor": md["rough"],
            },
        }
        if md.get("alpha") == "BLEND":
            gm["alphaMode"] = "BLEND"
        if "emissive" in md:
            gm["emissiveFactor"] = md["emissive"]
        gltf_materials.append(gm)

    pad4(bin_chunks)
    gltf_dict = {
        "asset": {"version": "2.0", "generator": "BitvaDragsteriv3D Crisp20 Builder"},
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": gltf_nodes,
        "meshes": gltf_meshes,
        "materials": gltf_materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(bin_chunks)}],
    }

    json_bytes = json.dumps(gltf_dict, separators=(",", ":")).encode("utf-8")
    rem = len(json_bytes) % 4
    if rem:
        json_bytes += b" " * (4 - rem)

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunks)
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    with open(filepath, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total_len))
        f.write(struct.pack("<I4s", len(json_bytes), b"JSON"))
        f.write(json_bytes)
        f.write(struct.pack("<I4s", len(bin_chunks), b"BIN\x00"))
        f.write(bin_chunks)


def build_centered_wheel(spin_pb, brake_pb, world_cx, world_cy, world_cz, side_sign, radius, width,
                         rim_r_ratio=0.62, spoke_style="6spoke", rim_mat="rim_silver",
                         beadlock=False, caliper_mat="caliper_red"):
    """
    Builds a detailed wheel centered at LOCAL (0, 0, 0) in spin_pb so rotating around local X
    spins purely around its axle with zero wobble. Static brake caliper goes to brake_pb in world coords.
    """
    hw = width * 0.5
    rim_r = radius * rim_r_ratio
    sh = radius * 0.058
    s = side_sign

    # Rounded performance tire with subtle tread shoulder Steps
    prof = [
        (-hw * 0.88, rim_r * 0.96),
        (-hw * 0.98, rim_r * 1.03),
        (-hw * 1.02, (rim_r + radius) * 0.53),
        (-hw * 0.96, radius - sh),
        (-hw * 0.82, radius - sh * 0.20),
        (-hw * 0.36, radius),
        (0.0, radius),
        (hw * 0.36, radius),
        (hw * 0.82, radius - sh * 0.20),
        (hw * 0.96, radius - sh),
        (hw * 1.02, (rim_r + radius) * 0.53),
        (hw * 0.98, rim_r * 1.03),
        (hw * 0.88, rim_r * 0.96),
    ]
    spin_pb.add_lathe_x("rubber_tire", 0.0, 0.0, 0.0, prof, segs=32)

    # Stepped deep-dish polished alloy barrel & outer lip
    lip_prof = [
        (-hw * 0.84, rim_r * 0.82),
        (-hw * 0.84, rim_r * 0.96),
        (hw * 0.64, rim_r * 0.96),
        (hw * 0.88, rim_r * 1.01),
        (hw * 0.92, rim_r * 0.97),
        (hw * 0.72, rim_r * 0.86),
        (-hw * 0.72, rim_r * 0.82),
    ]
    if s < 0:
        lip_prof = [(-x, r) for (x, r) in reversed(lip_prof)]
    spin_pb.add_lathe_x("chrome", 0.0, 0.0, 0.0, lip_prof, segs=28)

    face_x = s * (hw * 0.56)
    lip_x = s * (hw * 0.90)
    if beadlock:
        spin_pb.add_torus("gold_anodized", (lip_x, 0.0, 0.0), (1.0, 0.0, 0.0), rim_r * 0.96, radius * 0.022, seg_maj=24, seg_min=8)
        for bi in range(12):
            ba = (2.0 * math.pi * bi) / 12.0
            by = math.cos(ba) * rim_r * 0.96
            bz = math.sin(ba) * rim_r * 0.96
            spin_pb.add_cyl("chrome", (lip_x - s * 0.005, by, bz), (lip_x + s * 0.014, by, bz), 0.008, 0.008, segs=6)

    # Sculpted center hub + 5 lug nuts
    spin_pb.add_cyl(rim_mat, (s * hw * 0.14, 0.0, 0.0), (face_x + s * 0.018, 0.0, 0.0), rim_r * 0.25, rim_r * 0.21, segs=16)
    spin_pb.add_cyl("chrome", (face_x + s * 0.016, 0.0, 0.0), (face_x + s * 0.030, 0.0, 0.0), rim_r * 0.11, rim_r * 0.09, segs=12)
    for li in range(5):
        la = (2.0 * math.pi * li) / 5.0
        ly = math.cos(la) * rim_r * 0.16
        lz = math.sin(la) * rim_r * 0.16
        spin_pb.add_cyl("chrome", (face_x + s * 0.010, ly, lz), (face_x + s * 0.026, ly, lz), 0.0085, 0.0085, segs=6)

    # Distinct spoke architectures
    if spoke_style == "mesh":  # BBS cross-mesh (E30, E36, E46, Golf, RX-7, 911)
        n_sp = 10
        for si in range(n_sp):
            ang = (2.0 * math.pi * si) / n_sp
            for off in (-0.15, 0.15):
                p0 = (face_x + s * 0.008, math.cos(ang) * rim_r * 0.21, math.sin(ang) * rim_r * 0.21)
                p1 = (s * hw * 0.72, math.cos(ang + off) * rim_r * 0.87, math.sin(ang + off) * rim_r * 0.87)
                spin_pb.add_cyl(rim_mat, p0, p1, 0.012, 0.009, segs=6, cap0=False, cap1=False)
    elif spoke_style == "twin5":  # Modern split-5 supercar (GT-R, Huracan, Chiron, Hellcat)
        for si in range(5):
            ang = (2.0 * math.pi * si) / 5.0
            for off in (-0.095, 0.095):
                p0 = (face_x + s * 0.010, math.cos(ang + off * 0.55) * rim_r * 0.21, math.sin(ang + off * 0.55) * rim_r * 0.21)
                p1 = (s * hw * 0.75, math.cos(ang + off) * rim_r * 0.88, math.sin(ang + off) * rim_r * 0.88)
                spin_pb.add_cyl(rim_mat, p0, p1, 0.016, 0.012, segs=8, cap0=False, cap1=False)
    elif spoke_style == "rally_multi":  # OZ / Enkei 10-spoke rally tarmac (Evo IX, WRX STI)
        n_sp = 10
        for si in range(n_sp):
            ang = (2.0 * math.pi * si) / n_sp
            p0 = (face_x + s * 0.012, math.cos(ang) * rim_r * 0.21, math.sin(ang) * rim_r * 0.21)
            p1 = (s * hw * 0.76, math.cos(ang) * rim_r * 0.88, math.sin(ang) * rim_r * 0.88)
            spin_pb.add_cyl(rim_mat, p0, p1, 0.015, 0.012, segs=7, cap0=False, cap1=False)
    elif spoke_style == "drag_star":  # Weld Racing 5-star drag (Muscle / ProMod)
        for si in range(5):
            ang = (2.0 * math.pi * si) / 5.0
            p0 = (face_x + s * 0.008, math.cos(ang) * rim_r * 0.20, math.sin(ang) * rim_r * 0.20)
            p1 = (s * hw * 0.65, math.cos(ang) * rim_r * 0.87, math.sin(ang) * rim_r * 0.87)
            spin_pb.add_cyl(rim_mat, p0, p1, 0.028, 0.020, segs=8, cap0=False, cap1=False)
    elif spoke_style == "classic_steel":  # Classic stamped steelie + chrome cap (VAZ-2107 / 2108)
        spin_pb.add_cyl(rim_mat, (face_x - s * 0.01, 0.0, 0.0), (face_x + s * 0.012, 0.0, 0.0), rim_r * 0.72, rim_r * 0.68, segs=22)
        spin_pb.add_cyl("chrome", (face_x + s * 0.012, 0.0, 0.0), (face_x + s * 0.032, 0.0, 0.0), rim_r * 0.42, rim_r * 0.36, segs=20)
        for si in range(8):
            ang = (2.0 * math.pi * si) / 8.0
            hy = math.cos(ang) * rim_r * 0.56
            hz = math.sin(ang) * rim_r * 0.56
            spin_pb.add_cyl("dark_trim", (face_x + s * 0.006, hy, hz), (face_x + s * 0.016, hy, hz), 0.018, 0.018, segs=8)
    else:  # Volk TE37 concave 6-spoke (Civic, Silvia S15, R34, Supra)
        n_sp = 6 if spoke_style == "6spoke" else 5
        for si in range(n_sp):
            ang = (2.0 * math.pi * si) / n_sp
            p0 = (face_x - s * 0.012, math.cos(ang) * rim_r * 0.21, math.sin(ang) * rim_r * 0.21)
            p1 = (s * hw * 0.76, math.cos(ang) * rim_r * 0.88, math.sin(ang) * rim_r * 0.88)
            spin_pb.add_cyl(rim_mat, p0, p1, 0.024, 0.019, segs=8, cap0=False, cap1=False)

    # Spinning ventilated brake rotor
    disc_x = s * (hw * 0.12)
    spin_pb.add_cyl("brake_disc", (disc_x - s * 0.012, 0.0, 0.0), (disc_x + s * 0.012, 0.0, 0.0), rim_r * 0.75, rim_r * 0.75, segs=22)

    # Static brake caliper in world space
    if caliper_mat and brake_pb is not None:
        brake_pb.add_chamfer_box(
            caliper_mat,
            world_cx + disc_x + s * 0.016,
            world_cy + rim_r * 0.32,
            world_cz - rim_r * 0.40,
            0.052,
            rim_r * 0.38,
            rim_r * 0.25,
            ch=0.009,
        )


def catmull_rom_1d(v0, v1, v2, v3, u):
    u2 = u * u
    u3 = u2 * u
    return 0.5 * (
        (2.0 * v1)
        + (-v0 + v2) * u
        + (2.0 * v0 - 5.0 * v1 + 4.0 * v2 - v3) * u2
        + (-v0 + 3.0 * v1 - 3.0 * v2 + v3) * u3
    )


def sample_smooth_station(stations, z):
    if z <= stations[0][0]:
        return stations[0]
    if z >= stations[-1][0]:
        return stations[-1]
    n = len(stations)
    for i in range(n - 1):
        z1 = stations[i][0]
        z2 = stations[i + 1][0]
        if z1 <= z <= z2:
            u = (z - z1) / max(1e-6, (z2 - z1))
            s0 = stations[max(0, i - 1)]
            s1 = stations[i]
            s2 = stations[i + 1]
            s3 = stations[min(n - 1, i + 2)]
            out = [z]
            for k in range(1, len(s1)):
                val = catmull_rom_1d(s0[k], s1[k], s2[k], s3[k], u)
                lo = min(s1[k], s2[k]) - 0.02
                hi = max(s1[k], s2[k]) + 0.02
                out.append(max(lo, min(hi, val)))
            return tuple(out)
    return stations[-1]


def arch_lift(z, y_base, wz, wr):
    dz = abs(z - wz)
    arch_r = wr + 0.046
    if dz < arch_r:
        y_arch = wr + math.sqrt(max(0.0, arch_r * arch_r - dz * dz))
        return max(y_base, y_arch)
    return y_base


def arch_bulge(z, wz, wr, amt):
    dz = abs(z - wz)
    span = wr + 0.17
    if dz < span:
        c = math.cos((dz / span) * math.pi * 0.5)
        return amt * (c * c)
    return 0.0


def build_crisp_car(cfg):
    paint_mat = cfg["paint_mat"]
    custom_mats = {
        paint_mat: {
            "color": cfg["paint_rgba"],
            "metal": cfg.get("paint_metal", 0.45),
            "rough": cfg.get("paint_rough", 0.17),
        }
    }

    body_pb = PrimBuilder()
    glass_pb = PrimBuilder()
    trim_pb = PrimBuilder()
    int_pb = PrimBuilder()
    brake_pb = PrimBuilder()

    mounts = cfg["mounts"]
    zf_w = mounts["Mount_Wheel_FL"][2]
    zr_w = mounts["Mount_Wheel_RL"][2]
    rf_w = mounts["Mount_Wheel_FL"][1]
    rr_w = mounts["Mount_Wheel_RL"][1]
    wf_width = cfg.get("wf_width", 0.23)
    wr_width = cfg.get("wr_width", 0.26)

    low_st = cfg["lower_stations"]
    z_min = low_st[0][0]
    z_max = low_st[-1][0]

    # 84 dense Z stations for silky-smooth arches and Organic curves
    n_z = 84
    z_vals = [z_min + (z_max - z_min) * (i / float(n_z)) for i in range(n_z + 1)]
    c_z0, c_z1, c_z2, c_z3 = cfg["cabin_zones"]
    for cz in (c_z0, c_z1, c_z2, c_z3):
        z_vals.append(cz)
    z_vals = sorted(set(round(v, 4) for v in z_vals))

    flare_f = cfg.get("flare_f", 0.055)
    flare_r = cfg.get("flare_r", 0.065)

    # Enforce arch fender clearance over outer tire shoulder so tires NEVER poke through fenders
    min_f_outer = abs(mounts["Mount_Wheel_FL"][0]) + wf_width * 0.50 + 0.014
    min_r_outer = abs(mounts["Mount_Wheel_RL"][0]) + wr_width * 0.50 + 0.014

    rings = []
    for z in z_vals:
        _, yb, ym, ybelt, ydeck, wb, wm, wbelt = sample_smooth_station(low_st, z)
        yb_a = arch_lift(z, yb, zf_w, rf_w)
        yb_a = arch_lift(z, yb_a, zr_w, rr_w)
        fl_f = arch_bulge(z, zf_w, rf_w, flare_f)
        fl_r = arch_bulge(z, zr_w, rr_w, flare_r)
        fl = fl_f + fl_r

        # Guarantee arch lip covers tire outer sidewall cleanly
        w_arch = wb + fl * 0.96
        if abs(z - zf_w) < rf_w + 0.08:
            w_arch = max(w_arch, min_f_outer)
        if abs(z - zr_w) < rr_w + 0.08:
            w_arch = max(w_arch, min_r_outer)
        w_mid_eff = max(wm + fl * 1.02, w_arch + 0.008)
        w_sh_eff = 0.52 * w_mid_eff + 0.48 * (wbelt + fl * 0.36) + 0.012
        w_belt_eff = wbelt + fl * 0.34

        ym_a = max(ym, yb_a + 0.042)
        ysh_a = max(0.45 * ym_a + 0.55 * ybelt, ym_a + 0.026)
        ybelt_a = max(ybelt, ysh_a + 0.028)
        ydeck_a = max(ydeck, ybelt_a + 0.016)

        # 8-point cross-section (smoother tumblehome & sculpted shoulder crease + hood power lines)
        pts_r = [
            (0.0, yb + 0.02, z),
            (wb * 0.75, yb + 0.01, z),
            (w_arch, yb_a, z),
            (w_mid_eff, ym_a, z),
            (w_sh_eff, ysh_a, z),
            (w_belt_eff, ybelt_a, z),
            (wbelt * 0.66, ydeck_a - 0.005, z),
            (0.0, ydeck_a, z),
        ]
        rings.append((z, yb, yb_a, ym_a, ybelt_a, ydeck_a, wb, wm, wbelt, fl, pts_r))

    # Build Lower Hull (rockers, doors/fenders, sculpted shoulder, smooth hood & rear deck)
    CABIN_DECK_START_K = 5
    for i in range(len(rings) - 1):
        r0 = rings[i]
        r1 = rings[i + 1]
        zm = 0.5 * (r0[0] + r1[0])
        in_cabin_footprint = (c_z0 <= zm <= c_z3)
        p0 = r0[10]
        p1 = r1[10]

        for k in range(len(p0) - 1):
            if in_cabin_footprint and k >= CABIN_DECK_START_K:
                continue
            is_carbon_hood = (cfg.get("hood_mode") == "carbon" and zm > c_z3 and k >= CABIN_DECK_START_K)
            mat = "dark_trim" if k <= 1 else ("carbon" if is_carbon_hood else paint_mat)
            target_mesh_pb = trim_pb if is_carbon_hood else body_pb
            out_y = -1.0 if k <= 1 else (1.0 if k >= CABIN_DECK_START_K else 0.25)
            out_x = 0.0 if k == 0 else (1.0 if k in (2, 3, 4) else 0.42)

            q00, q01, q11, q10 = p0[k], p0[k + 1], p1[k + 1], p1[k]
            add_quad_outward(target_mesh_pb, mat, q00, q01, q11, q10, (out_x, out_y, 0.0))

            m00 = (-q00[0], q00[1], q00[2])
            m01 = (-q01[0], q01[1], q01[2])
            m11 = (-q11[0], q11[1], q11[2])
            m10 = (-q10[0], q10[1], q10[2])
            add_quad_outward(target_mesh_pb, mat, m00, m01, m11, m10, (-out_x, out_y, 0.0))

    # Closed Front (+Z) & Rear (-Z) Fascias
    for end_idx, z_dir in ((0, -1.0), (-1, 1.0)):
        pts_r = rings[end_idx][10]
        zc = rings[end_idx][0]
        for k in range(1, len(pts_r) - 1):
            a = pts_r[k]
            b = pts_r[k + 1]
            c_a = (0.0, a[1], zc)
            c_b = (0.0, b[1], zc)
            add_quad_outward(body_pb, paint_mat, c_a, a, b, c_b, (0.0, 0.0, z_dir))
            ma = (-a[0], a[1], zc)
            mb = (-b[0], b[1], zc)
            add_quad_outward(body_pb, paint_mat, c_a, ma, mb, c_b, (0.0, 0.0, z_dir))

    # Wheel Arch Return Lips & Inner Wheelhouses (deep matte tubs so zero see-through gaps)
    for i in range(len(rings) - 1):
        z0, z1 = rings[i][0], rings[i + 1][0]
        zm = 0.5 * (z0 + z1)
        near_f = abs(zm - zf_w) < (rf_w + 0.09)
        near_r = abs(zm - zr_w) < (rr_w + 0.09)
        if near_f or near_r:
            a0 = rings[i][10][2]
            a1 = rings[i + 1][10][2]
            in_depth = 0.28
            for sx in (1.0, -1.0):
                p_out0 = (sx * a0[0], a0[1], a0[2])
                p_out1 = (sx * a1[0], a1[1], a1[2])
                p_in0 = (sx * max(0.24, a0[0] - in_depth), a0[1], a0[2])
                p_in1 = (sx * max(0.24, a1[0] - in_depth), a1[1], a1[2])
                add_quad_outward(trim_pb, "dark_trim", p_out0, p_out1, p_in1, p_in0, (0.0, -1.0, 0.0))
                p_floor0 = (p_in0[0], rings[i][1] + 0.02, a0[2])
                p_floor1 = (p_in1[0], rings[i + 1][1] + 0.02, a1[2])
                add_quad_outward(int_pb, "dark_trim", p_in0, p_in1, p_floor1, p_floor0, (sx, 0.0, 0.0))

    # ==========================================================================
    # CABIN GREENHOUSE: Crowned Roof + Pillars + Clean Planar Offset Glass!
    # ==========================================================================
    roof_y = cfg["roof_y"]
    roof_w = cfg["roof_w"]
    _, _, _, ybelt_c0, ydeck_c0, _, _, wbelt_c0 = sample_smooth_station(low_st, c_z0)
    _, _, _, ybelt_c3, ydeck_c3, _, _, wbelt_c3 = sample_smooth_station(low_st, c_z3)
    ybelt_mid = 0.5 * (ybelt_c0 + ybelt_c3)
    wbelt_mid = max(wbelt_c0, wbelt_c3) * 0.99

    roof_mat = "carbon" if cfg.get("carbon_roof", False) else paint_mat
    roof_target = trim_pb if cfg.get("carbon_roof", False) else body_pb
    roof_segs = 10
    for ri in range(roof_segs):
        t0 = ri / float(roof_segs)
        t1 = (ri + 1) / float(roof_segs)
        rz0 = c_z1 + (c_z2 - c_z1) * t0
        rz1 = c_z1 + (c_z2 - c_z1) * t1
        dome0 = math.sin(t0 * math.pi) * 0.026
        dome1 = math.sin(t1 * math.pi) * 0.026
        rw0 = roof_w * (1.0 - 0.035 * abs(t0 - 0.5))
        rw1 = roof_w * (1.0 - 0.035 * abs(t1 - 0.5))
        for sx in (1.0, -1.0):
            add_quad_outward(
                roof_target, roof_mat,
                (0.0, roof_y + 0.022 + dome0, rz0),
                (sx * rw0 * 0.55, roof_y + 0.016 + dome0, rz0),
                (sx * rw1 * 0.55, roof_y + 0.016 + dome1, rz1),
                (0.0, roof_y + 0.022 + dome1, rz1),
                (0.0, 1.0, 0.0),
            )
            add_quad_outward(
                body_pb, paint_mat,
                (sx * rw0 * 0.55, roof_y + 0.016 + dome0, rz0),
                (sx * rw0, roof_y + dome0 * 0.55, rz0),
                (sx * rw1, roof_y + dome1 * 0.55, rz1),
                (sx * rw1 * 0.55, roof_y + 0.016 + dome1, rz1),
                (sx * 0.22, 1.0, 0.0),
            )

    ap_w = 0.082
    cp_w = cfg.get("c_pillar_w", 0.18)
    for sx in (1.0, -1.0):
        # A-pillar
        a_bot_out = (sx * wbelt_c3, ybelt_c3, c_z3)
        a_bot_in = (sx * (wbelt_c3 - ap_w), ydeck_c3, c_z3 + 0.004)
        a_top_out = (sx * roof_w, roof_y, c_z2)
        a_top_in = (sx * (roof_w - ap_w), roof_y + 0.010, c_z2 + 0.004)
        add_quad_outward(body_pb, paint_mat, a_bot_in, a_bot_out, a_top_out, a_top_in, (sx * 0.35, 0.65, 0.75))
        a_bot_back = (sx * wbelt_c3, ybelt_c3, c_z3 - 0.11)
        a_top_back = (sx * roof_w, roof_y, c_z2 - 0.09)
        add_quad_outward(body_pb, paint_mat, a_bot_out, a_bot_back, a_top_back, a_top_out, (sx, 0.25, 0.0))

        # C-pillar
        c_bot_out = (sx * wbelt_c0, ybelt_c0, c_z0)
        c_bot_in = (sx * (wbelt_c0 - ap_w * 1.08), ydeck_c0, c_z0 - 0.004)
        c_top_out = (sx * roof_w, roof_y, c_z1)
        c_top_in = (sx * (roof_w - ap_w * 1.08), roof_y + 0.010, c_z1 - 0.004)
        add_quad_outward(body_pb, paint_mat, c_bot_in, c_bot_out, c_top_out, c_top_in, (sx * 0.35, 0.65, -0.75))
        c_bot_fwd = (sx * wbelt_c0, ybelt_c0, c_z0 + cp_w)
        c_top_fwd = (sx * roof_w, roof_y, c_z1 + cp_w * 0.75)
        add_quad_outward(body_pb, paint_mat, c_bot_out, c_bot_fwd, c_top_fwd, c_top_out, (sx, 0.25, 0.0))

        # B-pillar divider
        bz = c_z1 + (c_z2 - c_z1) * 0.44
        add_quad_outward(
            trim_pb, "dark_trim",
            (sx * (wbelt_mid - 0.004), ybelt_mid, bz - 0.042),
            (sx * (wbelt_mid - 0.004), ybelt_mid, bz + 0.042),
            (sx * (roof_w - 0.004), roof_y - 0.008, bz + 0.036),
            (sx * (roof_w - 0.004), roof_y - 0.008, bz - 0.036),
            (sx, 0.2, 0.0),
        )

        # Recessed side door & quarter glass (single planar quads, no overlap with pillars)
        g_in = 0.015
        add_quad_outward(
            glass_pb, "glass_tint",
            (sx * (wbelt_mid - g_in), ybelt_mid, bz + 0.044),
            (sx * (wbelt_c3 - g_in), ybelt_c3, c_z3 - 0.112),
            (sx * (roof_w - g_in), roof_y - 0.010, c_z2 - 0.092),
            (sx * (roof_w - g_in), roof_y - 0.010, bz + 0.038),
            (sx, 0.24, 0.0),
        )
        add_quad_outward(
            glass_pb, "glass_tint",
            (sx * (wbelt_c0 - g_in), ybelt_c0, c_z0 + cp_w * 0.98),
            (sx * (wbelt_mid - g_in), ybelt_mid, bz - 0.044),
            (sx * (roof_w - g_in), roof_y - 0.010, bz - 0.038),
            (sx * (roof_w - g_in), roof_y - 0.010, c_z1 + cp_w * 0.76),
            (sx, 0.24, 0.0),
        )

    # CRITICAL: Single planar Front Windshield & Rear Backlight offset +0.010 m along outward normal (ZERO stripes, ZERO Z-fighting!)
    wf_n = v_norm((0.0, c_z3 - c_z2, roof_y - ydeck_c3))
    wf_off = v_mul(wf_n, 0.010)
    wf_w_b = wbelt_c3 - ap_w * 0.96
    wf_w_t = roof_w - ap_w * 0.96
    wf_b0 = v_add((-wf_w_b, ydeck_c3 + 0.008, c_z3), wf_off)
    wf_b1 = v_add((wf_w_b, ydeck_c3 + 0.008, c_z3), wf_off)
    wf_t1 = v_add((wf_w_t, roof_y + 0.006, c_z2), wf_off)
    wf_t0 = v_add((-wf_w_t, roof_y + 0.006, c_z2), wf_off)
    add_quad_outward(glass_pb, "glass_tint", wf_b0, wf_b1, wf_t1, wf_t0, (0.0, 0.7, 0.7))

    wr_n = v_norm((0.0, c_z1 - c_z0, -(roof_y - ydeck_c0)))
    wr_off = v_mul(wr_n, 0.010)
    wr_w_b = wbelt_c0 - ap_w * 0.98
    wr_w_t = roof_w - ap_w * 0.98
    wr_b0 = v_add((-wr_w_b, ydeck_c0 + 0.008, c_z0), wr_off)
    wr_b1 = v_add((wr_w_b, ydeck_c0 + 0.008, c_z0), wr_off)
    wr_t1 = v_add((wr_w_t, roof_y + 0.006, c_z1), wr_off)
    wr_t0 = v_add((-wr_w_t, roof_y + 0.006, c_z1), wr_off)
    add_quad_outward(glass_pb, "glass_tint", wr_b0, wr_b1, wr_t1, wr_t0, (0.0, 0.7, -0.7))

    # Flush windshield cowl seal (stays forward of glass bottom so never intersects glass!)
    trim_pb.add_box("dark_trim", 0.0, ydeck_c3 + 0.004, c_z3 + 0.065, wbelt_c3 * 1.66, 0.014, 0.055)

    # ==========================================================================
    # DETAILED FRONT / REAR AERO, RECESSED OPTICS, MIRRORS, EXHAUST & SPOILERS
    # ==========================================================================
    _, yb_f, ym_f, ybelt_f, ydeck_f, wb_f, wm_f, wbelt_f = low_st[-1]
    _, yb_r, ym_r, ybelt_r, ydeck_r, wb_r, wm_r, wbelt_r = low_st[0]

    skirt_len = (zf_w - rf_w) - (zr_w + rr_w) - 0.08
    if cfg.get("chrome_bumper", False):
        trim_pb.add_chamfer_box("chrome", 0.0, ym_f - 0.025, z_max + 0.046, wm_f * 2.02, 0.10, 0.095, ch=0.020)
        trim_pb.add_box("rubber_seal", 0.0, ym_f - 0.025, z_max + 0.092, wm_f * 1.94, 0.034, 0.020)
        for sx in (-0.42, 0.42):
            trim_pb.add_box("rubber_seal", sx, ym_f - 0.02, z_max + 0.094, 0.052, 0.125, 0.034)
        trim_pb.add_chamfer_box("chrome", 0.0, ym_r - 0.01, z_min - 0.046, wm_r * 2.00, 0.10, 0.095, ch=0.020)
        trim_pb.add_box("rubber_seal", 0.0, ym_r - 0.01, z_min - 0.092, wm_r * 1.92, 0.034, 0.020)
        trim_pb.add_chamfer_box("dark_trim", 0.0, yb_f + 0.028, z_max - 0.02, wb_f * 1.86, 0.058, 0.14, ch=0.012)
        if skirt_len > 0.4:
            for sx in (-1.0, 1.0):
                trim_pb.add_box("chrome", sx * ((wb_f + wb_r) * 0.5 + 0.006), yb_f + 0.03, 0.5 * (zf_w + zr_w), 0.022, 0.028, skirt_len)
    else:
        # Sculpted Front Carbon Splitter + Struts + Intercooler Core + Side Aero Skirts
        sp_mat = "carbon" if cfg.get("sport_aero", True) else "dark_trim"
        trim_pb.add_chamfer_box(sp_mat, 0.0, yb_f + 0.018, z_max + 0.038, wm_f * 2.04, 0.032, 0.24, ch=0.009)
        if cfg.get("canards", False):
            for sx in (-1.0, 1.0):
                trim_pb.add_box("carbon", sx * (wm_f * 0.99), ym_f - 0.06, z_max + 0.01, 0.09, 0.014, 0.18, ry=-sx * 0.25, rx=-0.16)
        ic_w = wm_f * 1.06
        ic_y = yb_f + 0.14
        trim_pb.add_chamfer_box("dark_trim", 0.0, ic_y, z_max + 0.010, ic_w + 0.08, 0.165, 0.05, ch=0.015)
        trim_pb.add_box("cast_alu", 0.0, ic_y, z_max + 0.020, ic_w * 0.88, 0.13, 0.036)
        for bar_i in range(-2, 3):
            trim_pb.add_box("dark_trim", 0.0, ic_y + bar_i * 0.025, z_max + 0.039, ic_w * 0.90, 0.006, 0.008)
        for sx in (-1.0, 1.0):
            trim_pb.add_chamfer_box("dark_trim", sx * (wm_f * 0.76), ic_y + 0.01, z_max + 0.008, 0.25, 0.125, 0.05, ch=0.014, ry=-sx * 0.14)
        if skirt_len > 0.4:
            for sx in (-1.0, 1.0):
                sx_pos = sx * ((wb_f + wb_r) * 0.5 + 0.014)
                trim_pb.add_chamfer_box(sp_mat, sx_pos, yb_f + 0.026, 0.5 * (zf_w + zr_w), 0.06, 0.054, skirt_len, ch=0.01)

    # Signature Grilles
    grille_mode = cfg.get("grille_mode", "mesh")
    gy = 0.5 * (ym_f + ybelt_f) + 0.02
    if grille_mode == "vaz_chrome":
        trim_pb.add_chamfer_box("chrome", 0.0, gy + 0.03, z_max + 0.026, 0.68, 0.24, 0.05, ch=0.015)
        trim_pb.add_box("grille_mesh", 0.0, gy + 0.025, z_max + 0.040, 0.61, 0.195, 0.03)
        trim_pb.add_box("chrome", 0.0, gy + 0.025, z_max + 0.054, 0.022, 0.195, 0.015)
        for slat in range(-3, 4):
            trim_pb.add_box("dark_trim", 0.0, gy + 0.025 + slat * 0.025, z_max + 0.052, 0.60, 0.006, 0.01)
        trim_pb.add_box("red_anodized", 0.0, gy + 0.055, z_max + 0.060, 0.044, 0.062, 0.014)
    elif grille_mode == "sputnik_beak":  # VAZ-2108/2109 slotted slat nose
        trim_pb.add_chamfer_box("dark_trim", 0.0, gy + 0.01, z_max + 0.018, 0.72, 0.13, 0.04, ch=0.012)
        for slat in (-1, 0, 1):
            trim_pb.add_box(paint_mat if paint_mat in custom_mats else "dark_trim", 0.0, gy + 0.01 + slat * 0.034, z_max + 0.036, 0.68, 0.014, 0.015)
    elif grille_mode == "golf_red":  # Golf GTI red-stripe grille
        trim_pb.add_chamfer_box("red_anodized", 0.0, gy + 0.015, z_max + 0.020, wm_f * 1.72, 0.175, 0.04, ch=0.012)
        trim_pb.add_box("grille_mesh", 0.0, gy + 0.015, z_max + 0.032, wm_f * 1.66, 0.145, 0.03)
        for slat in (-1, 0, 1):
            trim_pb.add_box("dark_trim", 0.0, gy + 0.015 + slat * 0.036, z_max + 0.045, wm_f * 1.64, 0.008, 0.012)
    elif grille_mode == "bmw_kidney":
        trim_pb.add_box("dark_trim", 0.0, gy + 0.01, z_max + 0.010, wm_f * 1.74, 0.16, 0.032)
        for sx in (-0.145, 0.145):
            trim_pb.add_chamfer_box("chrome", sx, gy + 0.015, z_max + 0.028, 0.23, 0.185, 0.04, ch=0.018)
            trim_pb.add_chamfer_box("grille_mesh", sx, gy + 0.015, z_max + 0.038, 0.185, 0.145, 0.03, ch=0.012)
    elif grille_mode == "muscle_wide":
        trim_pb.add_chamfer_box("chrome", 0.0, gy + 0.01, z_max + 0.016, wm_f * 1.76, 0.20, 0.05, ch=0.015)
        trim_pb.add_box("grille_mesh", 0.0, gy + 0.01, z_max + 0.028, wm_f * 1.68, 0.165, 0.035)
    elif grille_mode == "hellcat":
        trim_pb.add_chamfer_box("dark_trim", 0.0, gy + 0.015, z_max + 0.018, wm_f * 1.78, 0.17, 0.05, ch=0.015)
        trim_pb.add_box("grille_mesh", 0.0, gy + 0.015, z_max + 0.030, 0.88, 0.125, 0.03)
    elif grille_mode == "evo_nose":
        trim_pb.add_chamfer_box("dark_trim", 0.0, gy - 0.01, z_max + 0.020, 0.82, 0.16, 0.045, ch=0.016)
        trim_pb.add_box("red_anodized", 0.0, gy + 0.01, z_max + 0.045, 0.055, 0.055, 0.015)
    elif grille_mode == "bugatti_horseshoe":
        trim_pb.add_chamfer_box("chrome", 0.0, gy - 0.05, z_max + 0.026, 0.36, 0.34, 0.055, ch=0.06)
        trim_pb.add_chamfer_box("grille_mesh", 0.0, gy - 0.05, z_max + 0.038, 0.29, 0.28, 0.04, ch=0.05)
        trim_pb.add_box("red_anodized", 0.0, gy + 0.07, z_max + 0.056, 0.07, 0.042, 0.014)
    elif grille_mode == "gtr":
        trim_pb.add_chamfer_box("dark_trim", 0.0, gy - 0.03, z_max + 0.020, 0.84, 0.29, 0.05, ch=0.02)
        trim_pb.add_box("chrome", 0.0, gy + 0.01, z_max + 0.044, 0.74, 0.032, 0.02)
        trim_pb.add_box("red_anodized", 0.0, gy + 0.04, z_max + 0.050, 0.058, 0.042, 0.014)
    elif grille_mode == "none_exotic":
        pass  # Porsche 911 / Lamborghini Huracán clean aerodynamic nose
    else:
        trim_pb.add_chamfer_box("grille_mesh", 0.0, gy, z_max + 0.016, 0.76, 0.125, 0.04, ch=0.014)

    # Recessed Detailed Headlights
    hl_mode = cfg.get("hl_mode", "jdm")
    for sx in (-1.0, 1.0):
        if hl_mode == "vaz_rect":
            trim_pb.add_chamfer_box("dark_trim", sx * 0.50, gy + 0.02, z_max + 0.018, 0.29, 0.175, 0.045, ch=0.01)
            trim_pb.add_chamfer_box("chrome", sx * 0.49, gy + 0.02, z_max + 0.028, 0.25, 0.155, 0.035, ch=0.008)
            trim_pb.add_chamfer_box("headlight", sx * 0.48, gy + 0.02, z_max + 0.038, 0.22, 0.135, 0.028, ch=0.008)
            trim_pb.add_chamfer_box("amber_light", sx * 0.67, gy + 0.02, z_max + 0.026, 0.082, 0.152, 0.038, ch=0.008)
        elif hl_mode == "dual_round":  # BMW E30 / Golf GTI / Challenger Hellcat / Camaro '69
            trim_pb.add_chamfer_box("dark_trim", sx * (wm_f * 0.70), gy + 0.015, z_max + 0.014, 0.36, 0.165, 0.04, ch=0.012)
            for dx, rad in ((0.0, 0.072), (0.152, 0.066)):
                px = sx * (wm_f * 0.78 - dx)
                trim_pb.add_cyl("chrome", (px, gy + 0.015, z_max + 0.010), (px, gy + 0.015, z_max + 0.044), rad + 0.011, rad + 0.009, segs=18)
                trim_pb.add_cyl("headlight", (px, gy + 0.015, z_max + 0.036), (px, gy + 0.015, z_max + 0.050), rad * 0.96, rad * 0.90, segs=18)
            trim_pb.add_chamfer_box("amber_light", sx * (wm_f * 0.90), ym_f - 0.025, z_max + 0.045, 0.105, 0.042, 0.03, ch=0.006)
        elif hl_mode == "porsche_oval":  # Porsche 911 Turbo oval xenon headlamps
            hx = sx * (wm_f * 0.72)
            trim_pb.add_cyl("chrome", (hx, gy + 0.04, z_max - 0.04), (hx, gy + 0.015, z_max + 0.038), 0.108, 0.098, segs=20)
            trim_pb.add_cyl("headlight", (hx, gy + 0.02, z_max + 0.025), (hx, gy + 0.012, z_max + 0.046), 0.092, 0.084, segs=20)
        elif hl_mode == "popup_sleek":  # Mazda RX-7 FC flush pop-up covers + bumper FTP lenses
            hx = sx * (wm_f * 0.66)
            trim_pb.add_box("dark_trim", hx, ydeck_f - 0.002, z_max - 0.16, 0.25, 0.014, 0.22)
            trim_pb.add_chamfer_box("dark_trim", hx, gy - 0.02, z_max + 0.015, 0.26, 0.075, 0.045, ch=0.01)
            trim_pb.add_chamfer_box("headlight", hx - sx * 0.04, gy - 0.02, z_max + 0.030, 0.16, 0.055, 0.03, ch=0.008)
            trim_pb.add_chamfer_box("amber_light", hx + sx * 0.08, gy - 0.02, z_max + 0.030, 0.08, 0.055, 0.03, ch=0.008)
        elif hl_mode == "exotic_led":  # Huracán / Chiron sharp quad-LED / Y-DRL blades
            hx = sx * (wm_f * 0.68)
            trim_pb.add_chamfer_box("dark_trim", hx, gy + 0.01, z_max + 0.012, 0.34, 0.090, 0.055, ch=0.012, ry=-sx * 0.22)
            trim_pb.add_chamfer_box("headlight", hx, gy + 0.01, z_max + 0.030, 0.30, 0.048, 0.038, ch=0.008, ry=-sx * 0.22)
        elif hl_mode == "charger_hidden":
            trim_pb.add_cyl("headlight", (sx * 0.62, gy + 0.01, z_max + 0.022), (sx * 0.62, gy + 0.01, z_max + 0.046), 0.064, 0.060, segs=16)
            trim_pb.add_chamfer_box("amber_light", sx * (wm_f * 0.84), gy + 0.01, z_max + 0.034, 0.09, 0.125, 0.03, ch=0.008)
        else:  # Recessed JDM / Euro projector housing
            hx = sx * (wm_f * 0.68)
            trim_pb.add_chamfer_box("dark_trim", hx, gy + 0.015, z_max + 0.014, 0.33, 0.125, 0.058, ch=0.016, ry=-sx * 0.17)
            trim_pb.add_chamfer_box("headlight", hx - sx * 0.01, gy + 0.015, z_max + 0.032, 0.26, 0.092, 0.038, ch=0.012, ry=-sx * 0.17)
            trim_pb.add_cyl("chrome", (hx - sx * 0.03, gy + 0.015, z_max + 0.028), (hx - sx * 0.03, gy + 0.015, z_max + 0.048), 0.036, 0.034, segs=14)
            trim_pb.add_chamfer_box("amber_light", sx * (wm_f * 0.88), gy + 0.018, z_max - 0.004, 0.075, 0.085, 0.048, ch=0.01, ry=-sx * 0.24)

    # Taillights + Number Plate Recess + Multi-Fin Rear Diffuser + Exhaust
    ty = 0.5 * (ym_r + ybelt_r) + 0.02
    trim_pb.add_box("dark_trim", 0.0, ty - 0.01, z_min - 0.012, 0.44, 0.115, 0.024)
    trim_pb.add_box("chrome", 0.0, ty - 0.01, z_min - 0.023, 0.38, 0.088, 0.014)
    tl_mode = cfg.get("tl_mode", "block")
    if tl_mode == "quad_round":  # Skyline R34 / GT-R R35 / Supra MK4
        for sx in (-1.0, 1.0):
            trim_pb.add_chamfer_box("dark_trim", sx * (wm_r * 0.64), ty, z_min - 0.012, 0.36, 0.13, 0.034, ch=0.014)
            for dx, rad in ((0.0, 0.056), (0.135, 0.046)):
                px = sx * (wm_r * 0.71 - dx)
                trim_pb.add_cyl("taillight", (px, ty, z_min - 0.038), (px, ty, z_min - 0.014), rad * 0.94, rad, segs=16)
    elif tl_mode == "full_bar":  # Charger '69 / Hellcat / Porsche 911 / Bugatti Chiron LED lightbar
        trim_pb.add_chamfer_box("dark_trim", 0.0, ty + 0.015, z_min - 0.014, wm_r * 1.78, 0.11, 0.034, ch=0.012)
        trim_pb.add_chamfer_box("taillight", 0.0, ty + 0.015, z_min - 0.028, wm_r * 1.72, 0.072, 0.024, ch=0.009)
    else:
        for sx in (-1.0, 1.0):
            tx = sx * (wm_r * 0.66)
            trim_pb.add_chamfer_box("dark_trim", tx, ty, z_min - 0.012, 0.36, 0.145, 0.034, ch=0.012)
            trim_pb.add_chamfer_box("taillight", tx, ty - 0.006, z_min - 0.024, 0.34, 0.125, 0.028, ch=0.010)
            trim_pb.add_box("amber_light", sx * (wm_r * 0.76), ty + 0.038, z_min - 0.030, 0.13, 0.042, 0.022)
            trim_pb.add_box("headlight", sx * (wm_r * 0.56), ty + 0.038, z_min - 0.030, 0.095, 0.040, 0.022)

    # Rear Diffuser with Aero Strakes & Exhaust Tips
    diff_mat = "carbon" if not cfg.get("chrome_bumper", False) else "dark_trim"
    trim_pb.add_chamfer_box(diff_mat, 0.0, yb_r + 0.045, z_min + 0.045, wb_r * 1.46, 0.095, 0.16, ch=0.012)
    if not cfg.get("chrome_bumper", False):
        for fx in (-0.36, -0.12, 0.12, 0.36):
            trim_pb.add_box("carbon", fx, yb_r + 0.042, z_min - 0.01, 0.016, 0.085, 0.12)

    exh = cfg.get("exhaust", "dual")
    if exh == "quad":
        for sx in (-1.0, 1.0):
            for dx in (0.0, 0.115):
                px = sx * (wb_r * 0.54 + dx)
                trim_pb.add_cyl("exhaust_tip", (px, yb_r + 0.06, z_min + 0.15), (px, yb_r + 0.06, z_min - 0.085), 0.045, 0.048, segs=14)
                trim_pb.add_cyl("dark_trim", (px, yb_r + 0.06, z_min - 0.080), (px, yb_r + 0.06, z_min - 0.088), 0.036, 0.036, segs=12)
    elif exh == "center_quad":  # Bugatti Chiron / Huracán Performante center exhaust
        for px in (-0.17, -0.06, 0.06, 0.17):
            trim_pb.add_cyl("titanium_blue", (px, yb_r + 0.075, z_min + 0.14), (px, yb_r + 0.075, z_min - 0.085), 0.046, 0.050, segs=14)
    elif exh == "single_jdm":
        px = wb_r * 0.56
        trim_pb.add_cyl("titanium_blue", (px, yb_r + 0.065, z_min + 0.16), (px, yb_r + 0.065, z_min - 0.095), 0.060, 0.064, segs=16)
        trim_pb.add_cyl("dark_trim", (px, yb_r + 0.065, z_min - 0.090), (px, yb_r + 0.065, z_min - 0.098), 0.050, 0.050, segs=14)
    elif exh == "zoomie":
        for sx in (-1.0, 1.0):
            for zi in range(4):
                zz = zf_w - 0.36 - zi * 0.09
                trim_pb.add_cyl("chrome", (sx * (wb_f * 0.92), 0.22, zz), (sx * (wb_f * 1.09), 0.18, zz - 0.04), 0.030, 0.034, segs=10)
    else:
        for sx in (-1.0, 1.0):
            px = sx * (wb_r * 0.58)
            trim_pb.add_cyl("exhaust_tip", (px, yb_r + 0.06, z_min + 0.15), (px, yb_r + 0.06, z_min - 0.085), 0.046, 0.049, segs=14)

    # Side Mirrors + Door Handles
    mir_z = c_z3 - 0.16
    mir_y = ybelt_c3 + 0.055
    for sx in (-1.0, 1.0):
        trim_pb.add_box("dark_trim", sx * (wbelt_c3 + 0.03), mir_y - 0.015, mir_z, 0.09, 0.026, 0.045)
        body_pb.add_chamfer_box(paint_mat, sx * (wbelt_c3 + 0.10), mir_y, mir_z - 0.015, 0.125, 0.080, 0.10, ch=0.02, ry=-sx * 0.18)
        trim_pb.add_box("chrome", sx * (wbelt_c3 + 0.10), mir_y, mir_z - 0.066, 0.095, 0.060, 0.010, ry=-sx * 0.18)
        trim_pb.add_chamfer_box("dark_trim", sx * (wbelt_mid + 0.012), ybelt_mid - 0.08, c_z1 + (c_z2 - c_z1) * 0.52, 0.024, 0.028, 0.135, ch=0.007)
        if cfg.get("four_door", False):
            trim_pb.add_chamfer_box("dark_trim", sx * (wbelt_mid + 0.012), ybelt_mid - 0.08, c_z0 + 0.32, 0.024, 0.028, 0.135, ch=0.007)

    # Rear Spoilers / Wings
    wing = cfg.get("wing", "none")
    wz = z_min + 0.18
    if wing == "lip":
        trim_pb.add_chamfer_box("dark_trim", 0.0, ydeck_r + 0.036, z_min + 0.07, wbelt_r * 1.82, 0.050, 0.125, ch=0.014, rx=-0.22)
    elif wing == "roof_hatch":  # Hot-hatch tailgate roof spoiler (Civic EK, Golf GTI)
        body_pb.add_chamfer_box(paint_mat, 0.0, roof_y + 0.025, c_z1 - 0.09, roof_w * 1.94, 0.042, 0.22, ch=0.012, rx=0.14)
    elif wing == "supra_arch":  # Supra MK4 / Evo IX / WRX STI high arch rally/JDM wing
        for sx in (-1.0, 1.0):
            body_pb.add_chamfer_box(paint_mat, sx * (wbelt_r * 0.78), ydeck_r + 0.14, wz, 0.062, 0.26, 0.22, ch=0.016, rz=-sx * 0.08)
        body_pb.add_chamfer_box(paint_mat, 0.0, ydeck_r + 0.26, wz - 0.02, wbelt_r * 1.74, 0.048, 0.24, ch=0.016, rx=-0.10)
    elif wing == "r34_wing":  # Skyline R34 GT-R twin-pedestal flat aluminum/carbon wing
        for sx in (-0.50, 0.50):
            body_pb.add_chamfer_box(paint_mat, sx, ydeck_r + 0.10, wz, 0.05, 0.19, 0.20, ch=0.01)
        trim_pb.add_chamfer_box("carbon", 0.0, ydeck_r + 0.20, wz - 0.02, wbelt_r * 1.80, 0.036, 0.24, ch=0.01, rx=-0.10)
        for sx in (-1.0, 1.0):
            body_pb.add_chamfer_box(paint_mat, sx * (wbelt_r * 0.91), ydeck_r + 0.20, wz - 0.02, 0.022, 0.11, 0.26, ch=0.006)
    elif wing == "porsche_turbo":  # 911 Turbo bi-plane whale-tail wing
        body_pb.add_chamfer_box(paint_mat, 0.0, ydeck_r + 0.07, wz + 0.02, wbelt_r * 1.66, 0.06, 0.26, ch=0.018)
        for sx in (-0.44, 0.44):
            trim_pb.add_box("dark_trim", sx, ydeck_r + 0.13, wz, 0.04, 0.09, 0.14)
        body_pb.add_chamfer_box(paint_mat, 0.0, ydeck_r + 0.17, wz - 0.03, wbelt_r * 1.76, 0.038, 0.22, ch=0.012, rx=-0.09)
    elif wing == "gt_wing":
        for sx in (-0.48, 0.48):
            trim_pb.add_box("dark_trim", sx, ydeck_r + 0.12, wz, 0.03, 0.23, 0.18)
        trim_pb.add_chamfer_box("carbon", 0.0, ydeck_r + 0.23, wz - 0.02, wbelt_r * 1.86, 0.038, 0.25, ch=0.012, rx=-0.12)
        for sx in (-1.0, 1.0):
            body_pb.add_chamfer_box(paint_mat, sx * (wbelt_r * 0.94), ydeck_r + 0.23, wz - 0.02, 0.024, 0.13, 0.28, ch=0.008)
    elif wing == "promod_deck":
        body_pb.add_chamfer_box(paint_mat, 0.0, ydeck_r + 0.04, z_min - 0.16, wbelt_r * 1.82, 0.032, 0.56, ch=0.01, rx=-0.07)
        for sx in (-1.0, 1.0):
            trim_pb.add_box("carbon", sx * (wbelt_r * 0.91), ydeck_r + 0.09, z_min - 0.15, 0.020, 0.17, 0.58)

    # ==========================================================================
    # INTERIOR & ROLL CAGE (strictly tucked inside cabin envelope!)
    # ==========================================================================
    for sx in (-0.34, 0.34):
        int_pb.add_box("chassis_steel", sx, 0.26, 0.5 * (zr_w + zf_w), 0.07, 0.075, (zf_w - zr_w) + 0.65)
    int_pb.add_box("cast_alu", 0.0, 0.43, z_max - 0.22, 0.74, 0.28, 0.05)
    int_pb.add_box("interior_dark", 0.0, 0.23, 0.5 * (c_z0 + c_z3), wbelt_mid * 1.52, 0.04, (c_z3 - c_z0) * 0.88)
    dash_z = c_z3 - 0.17
    int_pb.add_chamfer_box("interior_dark", 0.0, ybelt_c3 - 0.06, dash_z, wbelt_c3 * 1.50, 0.19, 0.28, ch=0.03)
    drv_x = 0.31
    int_pb.add_box("gauge_glow", drv_x, ybelt_c3 + 0.005, dash_z - 0.14, 0.19, 0.08, 0.024)
    int_pb.add_cyl("dark_trim", (drv_x, ybelt_c3 - 0.05, dash_z - 0.10), (drv_x, ybelt_c3 - 0.01, dash_z - 0.31), 0.022, 0.020, segs=10)
    int_pb.add_torus("dark_trim", (drv_x, ybelt_c3 - 0.01, dash_z - 0.32), (0.0, 0.25, -1.0), 0.13, 0.016, seg_maj=16, seg_min=8)

    seat_z = c_z1 + (c_z2 - c_z1) * 0.38
    seat_xs = [drv_x] if cfg.get("single_seat", False) else [drv_x, -drv_x]
    for sx_s in seat_xs:
        int_pb.add_chamfer_box("seat_red", sx_s, 0.33, seat_z + 0.07, 0.36, 0.085, 0.40, ch=0.02)
        int_pb.add_chamfer_box("seat_red", sx_s, 0.60, seat_z - 0.10, 0.35, 0.50, 0.085, ch=0.02, rx=-0.16)
        int_pb.add_chamfer_box("dark_trim", sx_s, 0.87, seat_z - 0.14, 0.23, 0.15, 0.075, ch=0.016, rx=-0.14)

    cage_mat = cfg.get("cage_mat", "rollcage_red")
    cw = roof_w - 0.13
    ct = roof_y - 0.09
    cz_f = c_z2 - 0.11
    cz_b = c_z1 + 0.13
    if cz_f > cz_b + 0.12:
        for sx in (-1.0, 1.0):
            int_pb.add_cyl(cage_mat, (sx * cw, 0.28, dash_z - 0.08), (sx * cw, ct, cz_f), 0.019, 0.019, segs=8)
            int_pb.add_cyl(cage_mat, (sx * cw, ct, cz_f), (sx * cw, ct, cz_b), 0.019, 0.019, segs=8)
            int_pb.add_cyl(cage_mat, (sx * cw, ct, cz_b), (sx * cw, 0.28, cz_b), 0.019, 0.019, segs=8)
        int_pb.add_cyl(cage_mat, (-cw, ct, cz_b), (cw, ct, cz_b), 0.019, 0.019, segs=8)

    # ==========================================================================
    # 4 INDIVIDUAL CENTERED WHEEL NODES (Y_min == 0.0000 exact)
    # ==========================================================================
    rim_mat = cfg.get("rim_mat", "rim_silver")
    spoke_style = cfg.get("spoke_style", "6spoke")
    cal_mat = cfg.get("caliper_mat", "caliper_red")
    wheel_children = []
    for m_key, w_node_name, is_f, side in (
        ("Mount_Wheel_FL", "Wheel_FL", True, 1.0),
        ("Mount_Wheel_FR", "Wheel_FR", True, -1.0),
        ("Mount_Wheel_RL", "Wheel_RL", False, 1.0),
        ("Mount_Wheel_RR", "Wheel_RR", False, -1.0),
    ):
        mx, my, mz = mounts[m_key]
        w_pb = PrimBuilder()
        build_centered_wheel(
            w_pb, brake_pb, mx, my, mz, side, my,
            wf_width if is_f else wr_width,
            rim_r_ratio=cfg.get("rim_ratio", 0.62),
            spoke_style=spoke_style,
            rim_mat=rim_mat,
            beadlock=cfg.get("beadlock", False) and (not is_f),
            caliper_mat=cal_mat,
        )
        wheel_children.append((w_node_name, (mx, my, mz), w_pb))

    rot_180_y = [0.0, 1.0, 0.0, 0.0]
    empty_mounts = [
        (k, v, rot_180_y if k in ("Mount_Wheel_FR", "Mount_Wheel_RR") else [0.0, 0.0, 0.0, 1.0])
        for k, v in mounts.items()
    ]
    mesh_nodes = [
        ("BodyShell", body_pb),
        ("Glass", glass_pb),
        ("Trim", trim_pb),
        ("Interior", int_pb),
    ]
    write_car_glb(
        os.path.join(OUT_CARS_DIR, cfg["filename"]),
        cfg["root_name"],
        mesh_nodes,
        wheel_children,
        brake_pb,
        empty_mounts,
        custom_mats,
    )


def build_crisp_top_fuel():
    paint_mat = "paint_topfuel_gold"
    custom_mats = {paint_mat: {"color": [0.95, 0.72, 0.06, 1.0], "metal": 0.50, "rough": 0.15}}
    body_pb, glass_pb, trim_pb, int_pb, brake_pb = PrimBuilder(), PrimBuilder(), PrimBuilder(), PrimBuilder(), PrimBuilder()

    mounts = {
        "Mount_Engine": [0.0, 0.56, -2.05], "Mount_Blower": [0.0, 0.90, -2.05], "Mount_Turbo": [0.0, 0.56, -1.75],
        "Mount_Gearbox": [0.0, 0.44, -2.45], "Mount_NOS": [0.0, 0.34, 0.40], "Mount_WheelieBar": [0.0, 0.24, -2.90],
        "Mount_Parachute": [0.0, 0.62, -2.96], "Mount_Wheel_FL": [0.72, 0.25, 3.65], "Mount_Wheel_FR": [-0.72, 0.25, 3.65],
        "Mount_Wheel_RL": [0.72, 0.44, -2.45], "Mount_Wheel_RR": [-0.72, 0.44, -2.45],
    }

    stations = [
        (-2.85, 0.24, 0.60, 0.34, 0.30),
        (-1.60, 0.20, 0.74, 0.38, 0.34),
        (-0.85, 0.18, 0.76, 0.35, 0.30),
        (0.10, 0.17, 0.58, 0.29, 0.24),
        (1.40, 0.17, 0.48, 0.22, 0.18),
        (2.75, 0.17, 0.39, 0.16, 0.13),
        (3.85, 0.18, 0.31, 0.10, 0.08),
        (4.26, 0.20, 0.26, 0.04, 0.03),
    ]
    rings = []
    for z, yb, yt, wb, wt in stations:
        ym = 0.5 * (yb + yt)
        wm = 0.55 * wb + 0.45 * wt + 0.025
        rings.append([(0.0, yb, z), (wb, yb + 0.03, z), (wm, ym, z), (wt, yt, z), (0.0, yt + 0.03, z)])

    for si in range(len(rings) - 1):
        r0, r1 = rings[si], rings[si + 1]
        for k in range(4):
            mat = "stripe_black" if k == 3 and si >= 2 else paint_mat
            out_y = -1.0 if k == 0 else (1.0 if k >= 2 else 0.2)
            out_x = 0.2 if k in (0, 3) else 1.0
            add_quad_outward(body_pb, mat, r0[k], r0[k + 1], r1[k + 1], r1[k], (out_x, out_y, 0.0))
            m00, m01 = (-r0[k][0], r0[k][1], r0[k][2]), (-r0[k + 1][0], r0[k + 1][1], r0[k + 1][2])
            m11, m10 = (-r1[k + 1][0], r1[k + 1][1], r1[k + 1][2]), (-r1[k][0], r1[k][1], r1[k][2])
            add_quad_outward(body_pb, mat, m00, m01, m11, m10, (-out_x, out_y, 0.0))

    tip = (0.0, 0.23, 4.35)
    for k in range(4):
        add_tri_outward(body_pb, paint_mat, tip, rings[-1][k], rings[-1][k + 1], (0.4, 0.2, 1.0))
        add_tri_outward(body_pb, paint_mat, tip, (-rings[-1][k][0], rings[-1][k][1], rings[-1][k][2]), (-rings[-1][k + 1][0], rings[-1][k + 1][1], rings[-1][k + 1][2]), (-0.4, 0.2, 1.0))
        add_tri_outward(body_pb, paint_mat, (0.0, 0.42, -2.85), rings[0][k], rings[0][k + 1], (0.0, 0.0, -1.0))
        add_tri_outward(body_pb, paint_mat, (0.0, 0.42, -2.85), (-rings[0][k][0], rings[0][k][1], -2.85), (-rings[0][k + 1][0], rings[0][k + 1][1], -2.85), (0.0, 0.0, -1.0))

    # Clean planar canopy windscreen
    add_quad_outward(
        glass_pb, "glass_tint",
        (-0.24, 0.77, -0.58), (0.24, 0.77, -0.58),
        (0.21, 0.92, -1.32), (-0.21, 0.92, -1.32),
        (0.0, 0.85, 0.55),
    )

    for sx in (-0.34, 0.34):
        trim_pb.add_cyl("rollcage_chrome", (sx, 0.54, -2.55), (sx * 0.95, 2.08, -2.92), 0.026, 0.022, segs=10)
        trim_pb.add_cyl("rollcage_chrome", (sx, 0.48, -2.85), (sx * 0.95, 2.04, -2.74), 0.020, 0.018, segs=8)
    body_pb.add_chamfer_box(paint_mat, 0.0, 2.12, -2.86, 1.56, 0.065, 0.48, ch=0.02, rx=-0.18)
    trim_pb.add_chamfer_box("carbon", 0.0, 2.23, -3.06, 1.54, 0.045, 0.24, ch=0.012, rx=-0.34)
    for sx in (-0.80, 0.80):
        body_pb.add_chamfer_box(paint_mat, sx, 2.10, -2.90, 0.03, 0.42, 0.68, ch=0.01)

    body_pb.add_chamfer_box(paint_mat, 0.0, 0.28, 3.88, 1.48, 0.045, 0.34, ch=0.012, rx=-0.12)
    for sx in (-0.75, 0.75):
        trim_pb.add_box("carbon", sx, 0.30, 3.88, 0.022, 0.18, 0.38)
    for sx in (-1.0, 1.0):
        trim_pb.add_cyl("rollcage_chrome", (sx * 0.12, 0.26, 3.65), (sx * 0.68, 0.25, 3.65), 0.018, 0.016, segs=8)
        trim_pb.add_cyl("rollcage_chrome", (sx * 0.14, 0.31, 3.42), (sx * 0.66, 0.25, 3.65), 0.016, 0.015, segs=8)
        for hi in range(4):
            hz = -1.82 - hi * 0.14
            trim_pb.add_tube_path("chrome", [(sx * 0.26, 0.62, hz), (sx * 0.48, 0.66, hz - 0.03), (sx * 0.62, 0.84, hz - 0.08)], 0.034, segs=10)
    int_pb.add_chamfer_box("seat_red", 0.0, 0.44, -1.25, 0.44, 0.46, 0.50, ch=0.03, rx=-0.28)

    wheel_children = []
    for w_name, (mx, my, mz), side, is_f in (
        ("Wheel_FL", (0.72, 0.25, 3.65), 1.0, True),
        ("Wheel_FR", (-0.72, 0.25, 3.65), -1.0, True),
        ("Wheel_RL", (0.72, 0.44, -2.45), 1.0, False),
        ("Wheel_RR", (-0.72, 0.44, -2.45), -1.0, False),
    ):
        w_pb = PrimBuilder()
        if is_f:
            build_centered_wheel(w_pb, None, mx, my, mz, side, 0.25, 0.09, rim_r_ratio=0.68, spoke_style="mesh", rim_mat="rim_gold", beadlock=False, caliper_mat=None)
        else:
            build_centered_wheel(w_pb, brake_pb, mx, my, mz, side, 0.44, 0.42, rim_r_ratio=0.46, spoke_style="drag_star", rim_mat="rim_black", beadlock=True, caliper_mat="caliper_red")
        wheel_children.append((w_name, (mx, my, mz), w_pb))

    rot_180_y = [0.0, 1.0, 0.0, 0.0]
    empty_mounts = [(k, v, rot_180_y if k in ("Mount_Wheel_FR", "Mount_Wheel_RR") else [0.0, 0.0, 0.0, 1.0]) for k, v in mounts.items()]
    mesh_nodes = [("BodyShell", body_pb), ("Glass", glass_pb), ("Trim", trim_pb), ("Interior", int_pb)]
    write_car_glb(os.path.join(OUT_CARS_DIR, "car_10_top_fuel_dragster.glb"), "car_10_top_fuel_dragster", mesh_nodes, wheel_children, brake_pb, empty_mounts, custom_mats)


def std_mounts(zf, zr, rf, rr, track_f, track_r, z_min, z_max, mid_engine=False):
    if mid_engine:
        eng_z = zr + 0.58
        trb_z = zr + 0.14
        gb_z = zr + 0.05
        nos_z = zf - 0.35
    else:
        eng_z = zf - 0.05
        trb_z = min(z_max - 0.28, zf + 0.56)
        gb_z = zf - 0.70
        nos_z = zr - 0.20
    return {
        "Mount_Engine": [0.0, round(rf + 0.20, 3), round(eng_z, 3)],
        "Mount_Turbo": [0.0, round(rf + 0.24, 3), round(trb_z, 3)],
        "Mount_Blower": [0.0, round(rf + 0.54, 3), round(eng_z, 3)],
        "Mount_Gearbox": [0.0, round(rf + 0.12, 3), round(gb_z, 3)],
        "Mount_NOS": [0.0, round(rr + 0.12, 3), round(nos_z, 3)],
        "Mount_WheelieBar": [0.0, round(rr - 0.11, 3), round(z_min + 0.06, 3)],
        "Mount_Parachute": [0.0, round(rr + 0.18, 3), round(z_min - 0.20, 3)],
        "Mount_Wheel_FL": [round(track_f, 4), round(rf, 3), round(zf, 3)],
        "Mount_Wheel_FR": [round(-track_f, 4), round(rf, 3), round(zf, 3)],
        "Mount_Wheel_RL": [round(track_r, 4), round(rr, 3), round(zr, 3)],
        "Mount_Wheel_RR": [round(-track_r, 4), round(rr, 3), round(zr, 3)],
    }


def generate_all_crisp_cars():
    # lower_stations: (z, y_bot, y_mid, y_belt, y_deck_center, w_bot, w_mid, w_belt)
    car_defs = [
        # ==================== TIER 1 ====================
        # 1. VAZ-2107 (RWD)
        {
            "filename": "car_01_vaz_2107.glb", "root_name": "car_01_vaz_2107",
            "paint_mat": "paint_vaz_red", "paint_rgba": [0.76, 0.10, 0.09, 1.0],
            "chrome_bumper": True, "grille_mode": "vaz_chrome", "hl_mode": "vaz_rect", "tl_mode": "block",
            "hood_mode": "clean", "wing": "lip", "exhaust": "single_jdm", "four_door": True,
            "rim_mat": "rim_silver", "spoke_style": "classic_steel", "wf_width": 0.20, "wr_width": 0.21,
            "flare_f": 0.038, "flare_r": 0.042, "c_pillar_w": 0.18,
            "roof_y": 1.40, "roof_w": 0.63, "cabin_zones": (-1.08, -0.76, 0.34, 0.72),
            "mounts": std_mounts(1.24, -1.22, 0.305, 0.305, 0.705, 0.705, -2.08, 2.08),
            "lower_stations": [
                (-2.08, 0.22, 0.51, 0.84, 0.87, 0.73, 0.79, 0.75),
                (-1.12, 0.20, 0.50, 0.87, 0.90, 0.77, 0.83, 0.78),
                (0.74,  0.20, 0.49, 0.86, 0.89, 0.77, 0.83, 0.78),
                (1.55,  0.20, 0.48, 0.83, 0.86, 0.76, 0.82, 0.77),
                (2.08,  0.22, 0.47, 0.79, 0.82, 0.73, 0.78, 0.74),
            ],
        },
        # 2. VAZ-2108 Sputnik (FWD chisel wedge 3-door hatch)
        {
            "filename": "car_11_vaz_2108.glb", "root_name": "car_11_vaz_2108",
            "paint_mat": "paint_2108_baltic", "paint_rgba": [0.16, 0.44, 0.68, 1.0],
            "chrome_bumper": False, "sport_aero": False, "grille_mode": "sputnik_beak", "hl_mode": "vaz_rect", "tl_mode": "block",
            "hood_mode": "clean", "wing": "roof_hatch", "exhaust": "single_jdm",
            "rim_mat": "rim_silver", "spoke_style": "classic_steel", "wf_width": 0.20, "wr_width": 0.20,
            "flare_f": 0.042, "flare_r": 0.040, "c_pillar_w": 0.24,
            "roof_y": 1.37, "roof_w": 0.64, "cabin_zones": (-1.86, -1.36, 0.30, 0.76),
            "mounts": std_mounts(1.24, -1.22, 0.30, 0.30, 0.71, 0.70, -2.02, 2.04),
            "lower_stations": [
                (-2.02, 0.21, 0.50, 0.86, 0.89, 0.75, 0.81, 0.77),
                (-1.22, 0.19, 0.49, 0.86, 0.89, 0.78, 0.84, 0.79),
                (0.76,  0.19, 0.47, 0.82, 0.85, 0.78, 0.84, 0.79),
                (1.52,  0.19, 0.44, 0.76, 0.79, 0.76, 0.82, 0.76),
                (2.04,  0.20, 0.41, 0.69, 0.72, 0.73, 0.78, 0.73),
            ],
        },
        # 3. VW Golf GTI Mk2 (FWD hot-hatch icon with red grille frame & dual round lamps)
        {
            "filename": "car_12_vw_golf_gti.glb", "root_name": "car_12_vw_golf_gti",
            "paint_mat": "paint_golf_tornado", "paint_rgba": [0.84, 0.11, 0.11, 1.0],
            "chrome_bumper": False, "sport_aero": False, "grille_mode": "golf_red", "hl_mode": "dual_round", "tl_mode": "block",
            "hood_mode": "clean", "wing": "roof_hatch", "exhaust": "dual",
            "rim_mat": "rim_silver", "spoke_style": "mesh", "wf_width": 0.21, "wr_width": 0.21,
            "flare_f": 0.048, "flare_r": 0.048, "c_pillar_w": 0.24,
            "roof_y": 1.39, "roof_w": 0.65, "cabin_zones": (-1.88, -1.42, 0.30, 0.76),
            "mounts": std_mounts(1.24, -1.24, 0.305, 0.305, 0.72, 0.72, -2.02, 2.04),
            "lower_stations": [
                (-2.02, 0.20, 0.50, 0.87, 0.90, 0.76, 0.83, 0.78),
                (-1.24, 0.18, 0.49, 0.87, 0.90, 0.79, 0.86, 0.80),
                (0.76,  0.18, 0.47, 0.83, 0.86, 0.79, 0.86, 0.80),
                (1.52,  0.18, 0.45, 0.79, 0.82, 0.77, 0.83, 0.78),
                (2.04,  0.19, 0.43, 0.74, 0.77, 0.74, 0.80, 0.74),
            ],
        },
        # 4. BMW E30 (RWD DTM legend)
        {
            "filename": "car_02_bmw_e30.glb", "root_name": "car_02_bmw_e30",
            "paint_mat": "paint_e30_gunmetal", "paint_rgba": [0.18, 0.21, 0.27, 1.0],
            "chrome_bumper": False, "grille_mode": "bmw_kidney", "hl_mode": "dual_round", "tl_mode": "block",
            "hood_mode": "clean", "wing": "gt_wing", "exhaust": "dual",
            "rim_mat": "rim_gold", "spoke_style": "mesh", "wf_width": 0.23, "wr_width": 0.25,
            "flare_f": 0.068, "flare_r": 0.074, "c_pillar_w": 0.17,
            "roof_y": 1.36, "roof_w": 0.65, "cabin_zones": (-1.08, -0.72, 0.36, 0.76),
            "mounts": std_mounts(1.32, -1.25, 0.315, 0.32, 0.73, 0.725, -2.20, 2.22),
            "lower_stations": [
                (-2.20, 0.19, 0.48, 0.85, 0.88, 0.76, 0.83, 0.78),
                (-1.12, 0.17, 0.47, 0.86, 0.89, 0.79, 0.86, 0.80),
                (0.76,  0.17, 0.46, 0.83, 0.86, 0.79, 0.86, 0.80),
                (1.62,  0.17, 0.45, 0.79, 0.82, 0.78, 0.84, 0.78),
                (2.22,  0.18, 0.44, 0.74, 0.77, 0.74, 0.80, 0.75),
            ],
        },

        # ==================== TIER 2 ====================
        # 5. Honda Civic EK9 Type-R (FWD VTEC hot-hatch)
        {
            "filename": "car_03_honda_civic_ek.glb", "root_name": "car_03_honda_civic_ek",
            "paint_mat": "paint_civic_yellow", "paint_rgba": [0.95, 0.77, 0.06, 1.0],
            "chrome_bumper": False, "grille_mode": "mesh", "hl_mode": "jdm", "tl_mode": "block",
            "hood_mode": "carbon", "wing": "roof_hatch", "exhaust": "single_jdm",
            "rim_mat": "rim_silver", "spoke_style": "6spoke", "wf_width": 0.23, "wr_width": 0.22,
            "flare_f": 0.052, "flare_r": 0.048, "c_pillar_w": 0.22,
            "roof_y": 1.37, "roof_w": 0.65, "cabin_zones": (-1.92, -1.42, 0.28, 0.82),
            "mounts": std_mounts(1.28, -1.32, 0.31, 0.31, 0.74, 0.74, -2.10, 2.14),
            "lower_stations": [
                (-2.10, 0.19, 0.50, 0.87, 0.90, 0.77, 0.84, 0.79),
                (-1.20, 0.17, 0.48, 0.87, 0.90, 0.80, 0.87, 0.81),
                (0.82,  0.17, 0.46, 0.81, 0.84, 0.80, 0.86, 0.80),
                (1.58,  0.17, 0.42, 0.73, 0.76, 0.78, 0.84, 0.77),
                (2.14,  0.18, 0.38, 0.65, 0.68, 0.73, 0.79, 0.73),
            ],
        },
        # 6. Mazda RX-7 FC3S Turbo II (RWD rotary fastback coupe)
        {
            "filename": "car_13_mazda_rx7_fc.glb", "root_name": "car_13_mazda_rx7_fc",
            "paint_mat": "paint_rx7_white", "paint_rgba": [0.94, 0.95, 0.97, 1.0],
            "chrome_bumper": False, "grille_mode": "mesh", "hl_mode": "popup_sleek", "tl_mode": "full_bar",
            "hood_mode": "clean", "wing": "lip", "exhaust": "dual",
            "rim_mat": "rim_bronze", "spoke_style": "mesh", "wf_width": 0.23, "wr_width": 0.25,
            "flare_f": 0.052, "flare_r": 0.058, "c_pillar_w": 0.28,
            "roof_y": 1.27, "roof_w": 0.65, "cabin_zones": (-1.44, -0.74, 0.22, 0.76),
            "mounts": std_mounts(1.25, -1.18, 0.315, 0.32, 0.735, 0.735, -2.16, 2.20),
            "lower_stations": [
                (-2.16, 0.17, 0.47, 0.83, 0.86, 0.78, 0.85, 0.80),
                (-1.25, 0.16, 0.46, 0.84, 0.87, 0.80, 0.88, 0.82),
                (0.76,  0.16, 0.43, 0.78, 0.81, 0.80, 0.87, 0.81),
                (1.58,  0.16, 0.39, 0.70, 0.73, 0.78, 0.84, 0.78),
                (2.20,  0.17, 0.35, 0.62, 0.65, 0.74, 0.80, 0.74),
            ],
        },
        # 7. BMW E36 M3 (RWD 3.0 I6 coupe)
        {
            "filename": "car_04_bmw_e36_m3.glb", "root_name": "car_04_bmw_e36_m3",
            "paint_mat": "paint_e36_blue", "paint_rgba": [0.07, 0.34, 0.82, 1.0],
            "chrome_bumper": False, "grille_mode": "bmw_kidney", "hl_mode": "jdm", "tl_mode": "block",
            "hood_mode": "clean", "wing": "lip", "exhaust": "dual",
            "rim_mat": "rim_silver", "spoke_style": "twin5", "wf_width": 0.24, "wr_width": 0.26,
            "flare_f": 0.054, "flare_r": 0.062, "c_pillar_w": 0.20,
            "roof_y": 1.34, "roof_w": 0.67, "cabin_zones": (-1.22, -0.74, 0.30, 0.80),
            "mounts": std_mounts(1.36, -1.32, 0.32, 0.325, 0.75, 0.745, -2.25, 2.28),
            "lower_stations": [
                (-2.25, 0.18, 0.48, 0.86, 0.89, 0.78, 0.86, 0.80),
                (-1.25, 0.16, 0.47, 0.87, 0.90, 0.81, 0.89, 0.82),
                (0.80,  0.16, 0.45, 0.82, 0.85, 0.81, 0.88, 0.82),
                (1.66,  0.16, 0.42, 0.75, 0.78, 0.80, 0.86, 0.79),
                (2.28,  0.17, 0.40, 0.69, 0.72, 0.75, 0.81, 0.75),
            ],
        },
        # 8. Nissan Silvia S15 Spec-R (RWD low-slung JDM drift/drag icon)
        {
            "filename": "car_14_nissan_silvia_s15.glb", "root_name": "car_14_nissan_silvia_s15",
            "paint_mat": "paint_s15_lightning", "paint_rgba": [0.14, 0.46, 0.92, 1.0],
            "chrome_bumper": False, "canards": True, "grille_mode": "mesh", "hl_mode": "jdm", "tl_mode": "block",
            "hood_mode": "carbon", "wing": "gt_wing", "exhaust": "single_jdm",
            "rim_mat": "rim_bronze", "spoke_style": "6spoke", "wf_width": 0.24, "wr_width": 0.27,
            "flare_f": 0.056, "flare_r": 0.066, "c_pillar_w": 0.24,
            "roof_y": 1.28, "roof_w": 0.66, "cabin_zones": (-1.34, -0.70, 0.24, 0.78),
            "mounts": std_mounts(1.28, -1.25, 0.32, 0.325, 0.75, 0.75, -2.24, 2.26),
            "lower_stations": [
                (-2.24, 0.17, 0.46, 0.84, 0.87, 0.79, 0.87, 0.81),
                (-1.28, 0.15, 0.45, 0.85, 0.88, 0.82, 0.90, 0.83),
                (0.78,  0.15, 0.43, 0.79, 0.82, 0.82, 0.89, 0.82),
                (1.62,  0.15, 0.40, 0.72, 0.75, 0.80, 0.87, 0.80),
                (2.26,  0.16, 0.36, 0.64, 0.67, 0.75, 0.81, 0.75),
            ],
        },

        # ==================== TIER 3 ====================
        # 9. Subaru Impreza WRX STI GDB (AWD rally blue + gold multi-spoke rims + tall STI wing)
        {
            "filename": "car_15_subaru_wrx_sti.glb", "root_name": "car_15_subaru_wrx_sti",
            "paint_mat": "paint_sti_rallyblue", "paint_rgba": [0.05, 0.26, 0.76, 1.0],
            "chrome_bumper": False, "grille_mode": "mesh", "hl_mode": "jdm", "tl_mode": "block",
            "hood_mode": "clean", "wing": "supra_arch", "exhaust": "single_jdm", "four_door": True,
            "rim_mat": "rim_gold", "spoke_style": "rally_multi", "wf_width": 0.24, "wr_width": 0.24,
            "flare_f": 0.064, "flare_r": 0.066, "c_pillar_w": 0.19,
            "roof_y": 1.39, "roof_w": 0.67, "cabin_zones": (-1.18, -0.76, 0.34, 0.80),
            "mounts": std_mounts(1.29, -1.25, 0.325, 0.325, 0.755, 0.755, -2.22, 2.24),
            "lower_stations": [
                (-2.22, 0.18, 0.49, 0.88, 0.91, 0.79, 0.88, 0.82),
                (-1.25, 0.16, 0.48, 0.89, 0.92, 0.82, 0.91, 0.84),
                (0.80,  0.16, 0.46, 0.84, 0.87, 0.82, 0.90, 0.84),
                (1.60,  0.16, 0.43, 0.78, 0.81, 0.80, 0.88, 0.81),
                (2.24,  0.17, 0.40, 0.71, 0.74, 0.76, 0.83, 0.77),
            ],
        },
        # 10. Mitsubishi Lancer Evolution IX MR (AWD aggressive tarmac weapon)
        {
            "filename": "car_16_mitsubishi_evo9.glb", "root_name": "car_16_mitsubishi_evo9",
            "paint_mat": "paint_evo_crimson", "paint_rgba": [0.82, 0.08, 0.10, 1.0],
            "chrome_bumper": False, "canards": True, "grille_mode": "evo_nose", "hl_mode": "jdm", "tl_mode": "block",
            "hood_mode": "carbon", "wing": "r34_wing", "exhaust": "single_jdm", "four_door": True,
            "rim_mat": "rim_gunmetal", "spoke_style": "rally_multi", "wf_width": 0.24, "wr_width": 0.24,
            "flare_f": 0.062, "flare_r": 0.064, "c_pillar_w": 0.19,
            "roof_y": 1.39, "roof_w": 0.67, "cabin_zones": (-1.20, -0.76, 0.34, 0.82),
            "mounts": std_mounts(1.32, -1.30, 0.325, 0.325, 0.76, 0.76, -2.25, 2.26),
            "lower_stations": [
                (-2.25, 0.18, 0.49, 0.88, 0.91, 0.79, 0.88, 0.82),
                (-1.26, 0.16, 0.48, 0.89, 0.92, 0.82, 0.91, 0.84),
                (0.82,  0.16, 0.46, 0.84, 0.87, 0.82, 0.90, 0.84),
                (1.62,  0.16, 0.43, 0.77, 0.80, 0.81, 0.88, 0.81),
                (2.26,  0.17, 0.39, 0.70, 0.73, 0.77, 0.84, 0.77),
            ],
        },
        # 11. BMW M3 E46 GTR (RWD widebody muscular coupe with quad exhaust & BBS mesh)
        {
            "filename": "car_17_bmw_m3_e46.glb", "root_name": "car_17_bmw_m3_e46",
            "paint_mat": "paint_e46_phoenix", "paint_rgba": [0.85, 0.68, 0.08, 1.0],
            "chrome_bumper": False, "carbon_roof": True, "grille_mode": "bmw_kidney", "hl_mode": "jdm", "tl_mode": "block",
            "hood_mode": "clean", "wing": "gt_wing", "exhaust": "quad",
            "rim_mat": "rim_silver", "spoke_style": "mesh", "wf_width": 0.25, "wr_width": 0.28,
            "flare_f": 0.068, "flare_r": 0.076, "c_pillar_w": 0.21,
            "roof_y": 1.34, "roof_w": 0.68, "cabin_zones": (-1.24, -0.74, 0.30, 0.80),
            "mounts": std_mounts(1.37, -1.36, 0.33, 0.335, 0.77, 0.77, -2.26, 2.28),
            "lower_stations": [
                (-2.26, 0.17, 0.48, 0.87, 0.90, 0.80, 0.89, 0.83),
                (-1.28, 0.15, 0.47, 0.88, 0.91, 0.84, 0.93, 0.86),
                (0.80,  0.15, 0.45, 0.83, 0.86, 0.84, 0.92, 0.85),
                (1.66,  0.15, 0.42, 0.76, 0.79, 0.82, 0.90, 0.82),
                (2.28,  0.16, 0.39, 0.70, 0.73, 0.77, 0.84, 0.77),
            ],
        },
        # 12. Dodge Charger R/T '69 + Camaro SS '69 (Classic Muscle Icons)
        {
            "filename": "car_05_dodge_charger_69.glb", "root_name": "car_05_dodge_charger_69",
            "paint_mat": "paint_charger_orange", "paint_rgba": [0.92, 0.28, 0.04, 1.0],
            "chrome_bumper": True, "grille_mode": "muscle_wide", "hl_mode": "charger_hidden", "tl_mode": "full_bar",
            "hood_mode": "clean", "wing": "lip", "exhaust": "dual",
            "rim_mat": "rim_silver", "spoke_style": "drag_star", "wf_width": 0.24, "wr_width": 0.31,
            "flare_f": 0.052, "flare_r": 0.072, "c_pillar_w": 0.32,
            "roof_y": 1.34, "roof_w": 0.72, "cabin_zones": (-1.62, -0.84, 0.30, 0.82),
            "mounts": std_mounts(1.56, -1.42, 0.34, 0.36, 0.83, 0.81, -2.64, 2.64),
            "lower_stations": [
                (-2.64, 0.21, 0.50, 0.86, 0.89, 0.86, 0.96, 0.90),
                (-1.60, 0.18, 0.49, 0.89, 0.92, 0.89, 1.00, 0.93),
                (0.82,  0.18, 0.48, 0.85, 0.88, 0.90, 0.98, 0.92),
                (1.86,  0.18, 0.47, 0.83, 0.86, 0.90, 0.98, 0.91),
                (2.64,  0.20, 0.46, 0.79, 0.82, 0.86, 0.94, 0.88),
            ],
        },
        {
            "filename": "car_06_chevy_camaro_69.glb", "root_name": "car_06_chevy_camaro_69",
            "paint_mat": "paint_camaro_green", "paint_rgba": [0.08, 0.40, 0.20, 1.0],
            "chrome_bumper": True, "grille_mode": "muscle_wide", "hl_mode": "dual_round", "tl_mode": "block",
            "hood_mode": "clean", "wing": "lip", "exhaust": "dual",
            "rim_mat": "rim_silver", "spoke_style": "drag_star", "wf_width": 0.24, "wr_width": 0.30,
            "flare_f": 0.056, "flare_r": 0.074, "c_pillar_w": 0.24,
            "roof_y": 1.32, "roof_w": 0.70, "cabin_zones": (-1.28, -0.74, 0.28, 0.78),
            "mounts": std_mounts(1.44, -1.30, 0.335, 0.36, 0.81, 0.785, -2.40, 2.40),
            "lower_stations": [
                (-2.40, 0.19, 0.48, 0.84, 0.87, 0.83, 0.93, 0.87),
                (-1.32, 0.17, 0.47, 0.87, 0.90, 0.87, 0.97, 0.90),
                (0.78,  0.17, 0.46, 0.83, 0.86, 0.87, 0.95, 0.89),
                (1.72,  0.17, 0.45, 0.80, 0.83, 0.87, 0.95, 0.88),
                (2.40,  0.18, 0.44, 0.76, 0.79, 0.82, 0.89, 0.83),
            ],
        },

        # ==================== TIER 4 ====================
        # 14. Toyota Supra MK4 (RWD 2JZ legend)
        {
            "filename": "car_07_toyota_supra_mk4.glb", "root_name": "car_07_toyota_supra_mk4",
            "paint_mat": "paint_supra_white", "paint_rgba": [0.94, 0.95, 0.97, 1.0],
            "chrome_bumper": False, "grille_mode": "mesh", "hl_mode": "jdm", "tl_mode": "quad_round",
            "hood_mode": "carbon", "wing": "supra_arch", "exhaust": "single_jdm",
            "rim_mat": "rim_bronze", "spoke_style": "6spoke", "wf_width": 0.25, "wr_width": 0.30,
            "flare_f": 0.060, "flare_r": 0.076, "c_pillar_w": 0.26,
            "roof_y": 1.28, "roof_w": 0.67, "cabin_zones": (-1.42, -0.72, 0.20, 0.74),
            "mounts": std_mounts(1.32, -1.24, 0.325, 0.34, 0.79, 0.775, -2.30, 2.32),
            "lower_stations": [
                (-2.30, 0.17, 0.47, 0.85, 0.88, 0.82, 0.92, 0.86),
                (-1.35, 0.15, 0.46, 0.87, 0.90, 0.86, 0.96, 0.89),
                (0.74,  0.15, 0.43, 0.79, 0.82, 0.86, 0.94, 0.87),
                (1.62,  0.15, 0.40, 0.73, 0.76, 0.84, 0.91, 0.84),
                (2.32,  0.16, 0.37, 0.65, 0.68, 0.78, 0.85, 0.78),
            ],
        },
        # 15. Nissan Skyline GT-R R34 V-Spec II (AWD Bayside Blue box-flared Godzilla)
        {
            "filename": "car_18_nissan_skyline_r34.glb", "root_name": "car_18_nissan_skyline_r34",
            "paint_mat": "paint_r34_bayside", "paint_rgba": [0.06, 0.34, 0.88, 1.0],
            "chrome_bumper": False, "canards": True, "grille_mode": "gtr", "hl_mode": "jdm", "tl_mode": "quad_round",
            "hood_mode": "carbon", "wing": "r34_wing", "exhaust": "single_jdm",
            "rim_mat": "rim_bronze", "spoke_style": "6spoke", "wf_width": 0.26, "wr_width": 0.28, "caliper_mat": "caliper_gold",
            "flare_f": 0.066, "flare_r": 0.074, "c_pillar_w": 0.22,
            "roof_y": 1.35, "roof_w": 0.68, "cabin_zones": (-1.28, -0.74, 0.28, 0.78),
            "mounts": std_mounts(1.34, -1.32, 0.335, 0.335, 0.775, 0.775, -2.32, 2.32),
            "lower_stations": [
                (-2.32, 0.16, 0.48, 0.88, 0.91, 0.82, 0.92, 0.86),
                (-1.32, 0.15, 0.47, 0.89, 0.92, 0.85, 0.95, 0.88),
                (0.78,  0.15, 0.45, 0.83, 0.86, 0.85, 0.94, 0.87),
                (1.66,  0.15, 0.43, 0.78, 0.81, 0.84, 0.92, 0.85),
                (2.32,  0.16, 0.40, 0.72, 0.75, 0.79, 0.87, 0.80),
            ],
        },
        # 16. Porsche 911 Turbo S (992 AWD rear-engine launch monster)
        {
            "filename": "car_19_porsche_911_turbo.glb", "root_name": "car_19_porsche_911_turbo",
            "paint_mat": "paint_911_guardsred", "paint_rgba": [0.88, 0.10, 0.08, 1.0],
            "chrome_bumper": False, "grille_mode": "none_exotic", "hl_mode": "porsche_oval", "tl_mode": "full_bar",
            "hood_mode": "clean", "wing": "porsche_turbo", "exhaust": "quad",
            "rim_mat": "rim_black", "spoke_style": "mesh", "wf_width": 0.25, "wr_width": 0.32, "caliper_mat": "caliper_gold",
            "flare_f": 0.056, "flare_r": 0.088, "c_pillar_w": 0.30,
            "roof_y": 1.29, "roof_w": 0.67, "cabin_zones": (-1.52, -0.62, 0.20, 0.76),
            "mounts": std_mounts(1.22, -1.23, 0.335, 0.35, 0.79, 0.82, -2.26, 2.28, mid_engine=True),
            "lower_stations": [
                (-2.26, 0.16, 0.46, 0.84, 0.87, 0.86, 0.97, 0.90),
                (-1.30, 0.14, 0.45, 0.86, 0.89, 0.90, 1.01, 0.92),
                (0.76,  0.14, 0.42, 0.78, 0.81, 0.85, 0.94, 0.86),
                (1.60,  0.14, 0.38, 0.70, 0.73, 0.83, 0.91, 0.83),
                (2.28,  0.15, 0.34, 0.60, 0.63, 0.76, 0.84, 0.76),
            ],
        },
        # 17. Dodge Challenger SRT Hellcat Widebody (RWD supercharged V8 muscle bruiser)
        {
            "filename": "car_20_dodge_hellcat.glb", "root_name": "car_20_dodge_hellcat",
            "paint_mat": "paint_hellcat_plum", "paint_rgba": [0.46, 0.08, 0.64, 1.0],
            "chrome_bumper": False, "grille_mode": "hellcat", "hl_mode": "dual_round", "tl_mode": "full_bar",
            "hood_mode": "carbon", "wing": "lip", "exhaust": "quad",
            "rim_mat": "rim_black", "spoke_style": "twin5", "wf_width": 0.28, "wr_width": 0.32,
            "flare_f": 0.076, "flare_r": 0.084, "c_pillar_w": 0.28,
            "roof_y": 1.38, "roof_w": 0.72, "cabin_zones": (-1.42, -0.78, 0.28, 0.82),
            "mounts": std_mounts(1.48, -1.46, 0.35, 0.36, 0.83, 0.83, -2.52, 2.52),
            "lower_stations": [
                (-2.52, 0.18, 0.52, 0.92, 0.95, 0.88, 0.99, 0.93),
                (-1.46, 0.16, 0.51, 0.93, 0.96, 0.92, 1.03, 0.96),
                (0.82,  0.16, 0.49, 0.88, 0.91, 0.92, 1.02, 0.95),
                (1.78,  0.16, 0.47, 0.84, 0.87, 0.91, 1.00, 0.93),
                (2.52,  0.17, 0.44, 0.79, 0.82, 0.86, 0.95, 0.88),
            ],
        },

        # ==================== TIER 5 ====================
        # 18. Nissan GT-R R35 NISMO (AWD twin-turbo Godzilla)
        {
            "filename": "car_08_nissan_gtr_r35.glb", "root_name": "car_08_nissan_gtr_r35",
            "paint_mat": "paint_gtr_silver", "paint_rgba": [0.58, 0.61, 0.66, 1.0],
            "chrome_bumper": False, "canards": True, "carbon_roof": True, "grille_mode": "gtr", "hl_mode": "jdm", "tl_mode": "quad_round",
            "hood_mode": "carbon", "wing": "gt_wing", "exhaust": "quad",
            "rim_mat": "rim_black", "spoke_style": "twin5", "wf_width": 0.26, "wr_width": 0.31, "caliper_mat": "caliper_gold",
            "flare_f": 0.064, "flare_r": 0.074, "c_pillar_w": 0.25,
            "roof_y": 1.35, "roof_w": 0.69, "cabin_zones": (-1.38, -0.70, 0.24, 0.78),
            "mounts": std_mounts(1.40, -1.38, 0.34, 0.35, 0.81, 0.80, -2.38, 2.40),
            "lower_stations": [
                (-2.38, 0.16, 0.49, 0.90, 0.93, 0.86, 0.96, 0.90),
                (-1.38, 0.14, 0.48, 0.91, 0.94, 0.89, 0.99, 0.92),
                (0.78,  0.14, 0.45, 0.83, 0.86, 0.89, 0.97, 0.90),
                (1.68,  0.14, 0.42, 0.77, 0.80, 0.87, 0.95, 0.88),
                (2.40,  0.15, 0.39, 0.70, 0.73, 0.82, 0.90, 0.83),
            ],
        },
        # 19. Lamborghini Huracán Performante (AWD ultra-low V10 wedge supercar)
        {
            "filename": "car_21_lambo_huracan.glb", "root_name": "car_21_lambo_huracan",
            "paint_mat": "paint_lambo_mantis", "paint_rgba": [0.34, 0.84, 0.10, 1.0],
            "chrome_bumper": False, "canards": True, "grille_mode": "none_exotic", "hl_mode": "exotic_led", "tl_mode": "full_bar",
            "hood_mode": "clean", "wing": "gt_wing", "exhaust": "center_quad",
            "rim_mat": "rim_black", "spoke_style": "twin5", "wf_width": 0.25, "wr_width": 0.33, "caliper_mat": "caliper_gold",
            "flare_f": 0.056, "flare_r": 0.078, "c_pillar_w": 0.34,
            "roof_y": 1.17, "roof_w": 0.68, "cabin_zones": (-1.38, -0.42, 0.32, 1.02),
            "mounts": std_mounts(1.31, -1.31, 0.33, 0.345, 0.82, 0.83, -2.26, 2.28, mid_engine=True),
            "lower_stations": [
                (-2.26, 0.14, 0.44, 0.82, 0.85, 0.88, 0.99, 0.92),
                (-1.32, 0.12, 0.43, 0.84, 0.87, 0.91, 1.02, 0.94),
                (0.95,  0.12, 0.38, 0.72, 0.75, 0.88, 0.98, 0.89),
                (1.68,  0.12, 0.32, 0.61, 0.64, 0.85, 0.93, 0.84),
                (2.28,  0.13, 0.26, 0.50, 0.53, 0.78, 0.86, 0.78),
            ],
        },
        # 20. Bugatti Chiron Super Sport (AWD W16 quad-turbo hypercar)
        {
            "filename": "car_22_bugatti_chiron.glb", "root_name": "car_22_bugatti_chiron",
            "paint_mat": "paint_bugatti_royal", "paint_rgba": [0.05, 0.22, 0.68, 1.0],
            "chrome_bumper": False, "carbon_roof": True, "grille_mode": "bugatti_horseshoe", "hl_mode": "exotic_led", "tl_mode": "full_bar",
            "hood_mode": "clean", "wing": "r34_wing", "exhaust": "center_quad",
            "rim_mat": "rim_silver", "spoke_style": "twin5", "wf_width": 0.27, "wr_width": 0.35, "caliper_mat": "caliper_red",
            "flare_f": 0.064, "flare_r": 0.086, "c_pillar_w": 0.32,
            "roof_y": 1.21, "roof_w": 0.70, "cabin_zones": (-1.42, -0.48, 0.28, 0.92),
            "mounts": std_mounts(1.36, -1.35, 0.345, 0.36, 0.84, 0.85, -2.34, 2.34, mid_engine=True),
            "lower_stations": [
                (-2.34, 0.14, 0.46, 0.86, 0.89, 0.90, 1.02, 0.94),
                (-1.35, 0.12, 0.45, 0.88, 0.91, 0.93, 1.05, 0.96),
                (0.88,  0.12, 0.40, 0.76, 0.79, 0.90, 1.00, 0.91),
                (1.68,  0.12, 0.36, 0.68, 0.71, 0.87, 0.96, 0.87),
                (2.34,  0.13, 0.31, 0.58, 0.61, 0.80, 0.89, 0.80),
            ],
        },
        # 21. Camaro Pro Mod Dragster
        {
            "filename": "car_09_camaro_promod.glb", "root_name": "car_09_camaro_promod",
            "paint_mat": "paint_promod_purple", "paint_rgba": [0.44, 0.07, 0.66, 1.0],
            "chrome_bumper": False, "grille_mode": "muscle_wide", "hl_mode": "dual_round", "tl_mode": "block",
            "hood_mode": "clean", "wing": "promod_deck", "exhaust": "zoomie", "single_seat": True, "cage_mat": "rollcage_chrome",
            "rim_mat": "rim_black", "spoke_style": "drag_star", "wf_width": 0.15, "wr_width": 0.39, "beadlock": True,
            "flare_f": 0.058, "flare_r": 0.090, "c_pillar_w": 0.28,
            "roof_y": 1.20, "roof_w": 0.68, "cabin_zones": (-1.42, -0.74, 0.18, 0.70),
            "mounts": std_mounts(1.56, -1.36, 0.335, 0.385, 0.84, 0.76, -2.60, 2.66),
            "lower_stations": [
                (-2.60, 0.12, 0.44, 0.80, 0.83, 0.88, 0.98, 0.92),
                (-1.40, 0.10, 0.44, 0.83, 0.86, 0.92, 1.03, 0.96),
                (0.70,  0.10, 0.41, 0.76, 0.79, 0.93, 1.01, 0.94),
                (1.82,  0.09, 0.38, 0.70, 0.73, 0.92, 1.00, 0.92),
                (2.66,  0.08, 0.33, 0.58, 0.61, 0.82, 0.90, 0.82),
            ],
        },
    ]

    for cd in car_defs:
        build_crisp_car(cd)
    build_crisp_top_fuel()
    print(f"GENERATED {len(car_defs) + 1} CRISP 3D CARS IN {OUT_CARS_DIR}!")


if __name__ == "__main__":
    generate_all_crisp_cars()
