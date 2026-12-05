#!/usr/bin/env python3
"""STL 同士を体積で比べる採点エンジン（numpy だけで動く）。

XY 平面に細かい格子を敷き、各格子点から真上にレイを飛ばして
「どの Z 区間が中身か」を両方のメッシュで求める。その区間の食い違いを
足し合わせると、ブーリアン演算なしで差分体積が出る。

使い方:
  stlcmp.py strict    REF.stl CAND.stl
  stlcmp.py side-mark REF.stl CAND.stl PLAIN.stl RO
"""
import re
import struct
import sys

import numpy as np

GRID = 0.12          # 格子の間隔 (mm)
OFFSET = 0.0137      # 頂点ぴったりにレイが当たらないようにずらす量


def load_stl(path):
    data = open(path, "rb").read()
    if data[:5] == b"solid" and b"facet" in data[:400]:
        nums = re.findall(rb"vertex\s+(\S+)\s+(\S+)\s+(\S+)", data)
        v = np.array(nums, dtype=float)
    else:
        n = struct.unpack("<I", data[80:84])[0]
        rec = np.frombuffer(data[84:84 + n * 50], dtype=np.dtype([
            ("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")]))
        v = rec["v"].reshape(-1, 3).astype(float)
    if len(v) == 0 or len(v) % 3:
        raise SystemExit(f"STL が読めない: {path}")
    return v.reshape(-1, 3, 3)


def ray_events(tris, x0, y0, nx, ny):
    """各三角形とレイの交点を (列番号, z, 巻き数の増減) で返す。"""
    cols, zs, ds = [], [], []
    a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]
    # 上から見た向き（符号付き面積）。0 に近いのは垂直な面なので無視
    area = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
    keep = np.abs(area) > 1e-12
    for t, ar in zip(tris[keep], area[keep]):
        xs, ys = t[:, 0], t[:, 1]
        i0 = max(int(np.ceil((xs.min() - x0) / GRID)), 0)
        i1 = min(int(np.floor((xs.max() - x0) / GRID)), nx - 1)
        j0 = max(int(np.ceil((ys.min() - y0) / GRID)), 0)
        j1 = min(int(np.floor((ys.max() - y0) / GRID)), ny - 1)
        if i1 < i0 or j1 < j0:
            continue
        I, J = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1), indexing="ij")
        px = x0 + I.ravel() * GRID
        py = y0 + J.ravel() * GRID
        (ax, ay, az), (bx, by, bz), (cx, cy, cz) = t
        w0 = ((bx - px) * (cy - py) - (cx - px) * (by - py)) / ar
        w1 = ((cx - px) * (ay - py) - (ax - px) * (cy - py)) / ar
        w2 = 1.0 - w0 - w1
        m = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
        if not m.any():
            continue
        z = w0[m] * az + w1[m] * bz + w2[m] * cz
        cols.append(I.ravel()[m] * ny + J.ravel()[m])
        zs.append(z)
        # 法線が下向き（上から見て時計回り）の面でレイは中に入る
        ds.append(np.full(m.sum(), -1 if ar > 0 else 1))
    if not cols:
        return np.zeros(0, int), np.zeros(0), np.zeros(0, int)
    return np.concatenate(cols), np.concatenate(zs), np.concatenate(ds)


def segments(meshes):
    """全メッシュの区間を重ね合わせて、(列, z0, z1, 各メッシュの中か) を返す。"""
    allv = np.concatenate([m.reshape(-1, 3) for m in meshes])
    lo, hi = allv.min(0) - 1, allv.max(0) + 1
    x0, y0 = lo[0] + OFFSET, lo[1] + OFFSET * 1.7
    nx = int((hi[0] - x0) / GRID) + 1
    ny = int((hi[1] - y0) / GRID) + 1
    C, Z, D = [], [], []
    for k, m in enumerate(meshes):
        c, z, d = ray_events(m, x0, y0, nx, ny)
        dd = np.zeros((len(c), len(meshes)), int)
        dd[:, k] = d
        C.append(c); Z.append(z); D.append(dd)
    C = np.concatenate(C); Z = np.concatenate(Z); D = np.concatenate(D)
    order = np.lexsort((Z, C))
    C, Z, D = C[order], Z[order], D[order]
    W = np.cumsum(D, axis=0)
    # 列が変わるところで巻き数を 0 に戻す（メッシュに穴があっても隣に漏れない）
    start = np.r_[True, C[1:] != C[:-1]]
    first = np.maximum.accumulate(np.where(start, np.arange(len(C)), 0))
    W = W - (W - D)[first]
    same = C[1:] == C[:-1]
    col = C[:-1][same]
    z0, z1 = Z[:-1][same], Z[1:][same]
    inside = W[:-1][same] > 0
    xc = x0 + (col // ny) * GRID
    yc = y0 + (col % ny) * GRID
    return xc, yc, z0, z1, inside


def vol(length):
    return float(length.sum() * GRID * GRID)


def clip_len(z0, z1, lo, hi):
    return np.clip(np.minimum(z1, hi) - np.maximum(z0, lo), 0, None)


def verdict(ok_all, ok_some):
    return "PASS" if ok_all else ("PARTIAL" if ok_some else "FAIL")


def strict(ref, cand):
    xc, yc, z0, z1, ins = segments([ref, cand])
    L = z1 - z0
    v_ref, v_cand = vol(L * ins[:, 0]), vol(L * ins[:, 1])
    xor = vol(L * (ins[:, 0] != ins[:, 1]))
    rel = xor / v_ref * 100
    bb_r, bb_c = ref.reshape(-1, 3), cand.reshape(-1, 3)
    bb = np.abs(np.r_[bb_r.min(0) - bb_c.min(0), bb_r.max(0) - bb_c.max(0)]).max()
    print(f"体積      ref={v_ref:.1f} mm3  cand={v_cand:.1f} mm3")
    print(f"差分体積  {xor:.2f} mm3（ref の {rel:.2f}%）")
    print(f"外形のずれ 最大 {bb:.3f} mm")
    # 面取りや刻印は 30mm3 前後しかないので、割合ではなく体積の絶対値で判定する
    print("RESULT", verdict(xor < 2.0 and bb < 0.05, xor < 10.0 and bb < 0.5))


def side_mark(ref, cand, plain, ro):
    xc, yc, z0, z1, ins = segments([ref, cand, plain])
    L = z1 - z0
    r = np.hypot(xc, yc)
    inner = r < ro - 0.8
    p, c, f = ins[:, 2], ins[:, 1], ins[:, 0]
    checks = []

    broken = vol(L * inner * (p != c))
    checks.append(("壁の内側と底面が無傷（底の刻印も消えている）", broken < 1.0, f"{broken:.2f} mm3 の食い違い"))

    added = vol(L * (c & ~p))
    checks.append(("肉を足していない", added < 1.0, f"{added:.2f} mm3"))

    removed = vol(L * (p & ~c))
    ref_removed = vol(L * (p & ~f))
    ok = 0.3 * ref_removed <= removed <= 3 * ref_removed
    checks.append(("側面が彫られている（量が妥当）", ok, f"{removed:.1f} mm3（参考解 {ref_removed:.1f}）"))

    rem = p & ~c
    out_z = vol(L * rem) - vol(clip_len(z0, z1, 3.4, 30.0) * rem)
    checks.append(("彫りが円筒部（Z 3.4〜30）に収まっている", out_z < 1.0, f"範囲外 {out_z:.2f} mm3"))

    for name, ok, info in checks:
        print(f"[{'OK' if ok else 'NG'}] {name}: {info}")
    n_ok = sum(ok for _, ok, _ in checks)
    # 底の刻印を消しただけで側面を彫っていないものは部分点にしない
    print("RESULT", verdict(n_ok == len(checks), checks[0][1] and checks[1][1] and n_ok >= 3 and removed > 1.0))


if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "strict":
        strict(load_stl(sys.argv[2]), load_stl(sys.argv[3]))
    elif mode == "side-mark":
        side_mark(load_stl(sys.argv[2]), load_stl(sys.argv[3]), load_stl(sys.argv[4]), float(sys.argv[5]))
    else:
        raise SystemExit(__doc__)
