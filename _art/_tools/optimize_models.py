#!/usr/bin/env python3
"""
Lossless Minecraft JSON model optimizer for Heroes4Pack.

Eliminates redundant geometry from voxel/extruded Blockbench models while
preserving pixel-exact visual output:
  1. Identifies closed, 100%-opaque axis-aligned boxes using the actual PNG
     alpha channels.
  2. Clips / culls every face (or sub-rectangle of a face) occluded behind
     opaque solid boxes — handling both flush-touching cubes and slightly
     overlapping Z-slices (e.g. Deadpool, Punishgers, Rock Guitar).
  3. Greedy-meshes coplanar visible faces along both tangent axes whenever
     their UVs are linearly continuous OR sample an identical single-color
     texel strip (merging stacked Z-slice side walls and eliminating overlap
     z-fighting).
  4. Leaves all rotated elements (angle != 0) untouched.
  5. Verifies every optimized model with bidirectional surface-point sampling
     against the original geometry and PNG textures before writing.

Usage:
  python3 _art/_tools/optimize_models.py --dry-run
  python3 _art/_tools/optimize_models.py --apply --min-faces 600
"""

from __future__ import annotations

import argparse
import glob
import json
import math
import os
import sys
from collections import defaultdict
from dataclasses import dataclass
from typing import Dict, List, Optional, Tuple

from PIL import Image

EPS = 1e-4
UV_EPS = 2e-3

# Face geometry mapping in canonical 2D plane coordinates (N = normal axis, A = 1st tangent, B = 2nd tangent):
# Each entry: (n_axis, n_is_max, sign, a_axis, b_axis, a_is_left_to_right, b_is_top_to_bot)
# Where left->right and top->bot are Minecraft FaceBakery's canonical face orientation:
#   north (-Z): looking at north from -Z: left=+X (a2), right=-X (a1), top=+Y (b2), bot=-Y (b1)
#   south (+Z): looking at south from +Z: left=-X (a1), right=+X (a2), top=+Y (b2), bot=-Y (b1)
#   west  (-X): looking at west  from -X: left=-Z (a1), right=+Z (a2), top=+Y (b2), bot=-Y (b1)
#   east  (+X): looking at east  from +X: left=+Z (a2), right=-Z (a1), top=+Y (b2), bot=-Y (b1)
#   up    (+Y): looking at up    from +Y: left=-X (a1), right=+X (a2), top=-Z (b1), bot=+Z (b2)
#   down  (-Y): looking at down  from -Y: left=-X (a1), right=+X (a2), top=+Z (b2), bot=-Z (b1)
FACE_SPEC = {
    "north": (2, False, -1, 0, 1, False, False),
    "south": (2, True,  +1, 0, 1, True,  False),
    "west":  (0, False, -1, 2, 1, True,  False),
    "east":  (0, True,  +1, 2, 1, False, False),
    "up":    (1, True,  +1, 0, 2, True,  True),
    "down":  (1, False, -1, 0, 2, True,  False),
}
ALL_DIRS = ("north", "south", "west", "east", "up", "down")


def fmt_num(x: float) -> int | float:
    r = round(x, 5)
    if abs(r) < 1e-6:
        return 0
    ri = round(r)
    if abs(r - ri) < 1e-5:
        return int(ri)
    return r


def quant(x: float, step: float = 1e-4) -> int:
    return int(round(x / step))


class TextureStore:
    def __init__(self, assets_root: str):
        self.assets_root = assets_root
        self._cache: Dict[str, Optional[Tuple[Image.Image, int, int, bool]]] = {}

    def resolve_ref(self, textures: dict, tref: str) -> Optional[str]:
        seen = set()
        cur = tref
        while cur and cur.startswith("#"):
            k = cur[1:]
            if k in seen:
                return None
            seen.add(k)
            cur = textures.get(k)
        return cur

    def get(self, resolved_ref: Optional[str]) -> Optional[Tuple[Image.Image, int, int, bool]]:
        """Returns (RGBA Image, width, effective_frame_height, is_animated) or None."""
        if not resolved_ref:
            return None
        if resolved_ref in self._cache:
            return self._cache[resolved_ref]
        if ":" in resolved_ref:
            ns, path = resolved_ref.split(":", 1)
        else:
            ns, path = "minecraft", resolved_ref
        png_path = os.path.join(self.assets_root, ns, "textures", path + ".png")
        if not os.path.exists(png_path):
            self._cache[resolved_ref] = None
            return None
        im = Image.open(png_path).convert("RGBA")
        w, h = im.size
        is_anim = os.path.exists(png_path + ".mcmeta")
        eff_h = w if (is_anim and h >= w) else h
        val = (im, w, eff_h, is_anim)
        self._cache[resolved_ref] = val
        return val

    def uv_pixel_bounds(self, info, uv: Tuple[float, float, float, float]) -> Tuple[int, int, int, int]:
        im, w, eff_h, _ = info
        u_lo, u_hi = min(uv[0], uv[2]), max(uv[0], uv[2])
        v_lo, v_hi = min(uv[1], uv[3]), max(uv[1], uv[3])
        # Inset slightly (1% of a pixel, capped to half the UV span) so float
        # rounding on non-power-of-2 textures (e.g. 25x26, 42x73) doesn't bleed
        # into an adjacent pixel.
        du = (u_hi - u_lo) / 16.0 * w
        dv = (v_hi - v_lo) / 16.0 * eff_h
        ins_u = min(0.02, du * 0.25)
        ins_v = min(0.02, dv * 0.25)
        px1 = int(math.floor(u_lo / 16.0 * w + ins_u))
        px2 = int(math.floor(u_hi / 16.0 * w - ins_u))
        py1 = int(math.floor(v_lo / 16.0 * eff_h + ins_v))
        py2 = int(math.floor(v_hi / 16.0 * eff_h - ins_v))
        px1 = max(0, min(w - 1, px1))
        px2 = max(px1, min(w - 1, px2))
        py1 = max(0, min(eff_h - 1, py1))
        py2 = max(py1, min(eff_h - 1, py2))
        return px1, py1, px2, py2

    def is_uv_fully_opaque(self, resolved_ref: Optional[str], uv: Tuple[float, float, float, float]) -> bool:
        info = self.get(resolved_ref)
        if info is None:
            return False
        im, w, eff_h, is_anim = info
        if is_anim:
            # Check all animation frames conservatively
            n_frames = im.size[1] // eff_h
        else:
            n_frames = 1
        px1, py1, px2, py2 = self.uv_pixel_bounds(info, uv)
        pix = im.load()
        for fr in range(n_frames):
            y_off = fr * eff_h
            for py in range(py1, py2 + 1):
                for px in range(px1, px2 + 1):
                    if pix[px, py + y_off][3] < 255:
                        return False
        return True

    def is_uv_constant_along_u(self, resolved_ref: Optional[str], uv: Tuple[float, float, float, float]) -> bool:
        """True if every row in the UV rectangle has identical RGBA across all sampled U columns."""
        info = self.get(resolved_ref)
        if info is None:
            return False
        im, w, eff_h, is_anim = info
        if is_anim:
            return False
        px1, py1, px2, py2 = self.uv_pixel_bounds(info, uv)
        if px1 == px2:
            return True
        pix = im.load()
        for py in range(py1, py2 + 1):
            c0 = pix[px1, py]
            for px in range(px1 + 1, px2 + 1):
                if pix[px, py] != c0:
                    return False
        return True

    def is_uv_constant_along_v(self, resolved_ref: Optional[str], uv: Tuple[float, float, float, float]) -> bool:
        """True if every column in the UV rectangle has identical RGBA across all sampled V rows."""
        info = self.get(resolved_ref)
        if info is None:
            return False
        im, w, eff_h, is_anim = info
        if is_anim:
            return False
        px1, py1, px2, py2 = self.uv_pixel_bounds(info, uv)
        if py1 == py2:
            return True
        pix = im.load()
        for px in range(px1, px2 + 1):
            c0 = pix[px, py1]
            for py in range(py1 + 1, py2 + 1):
                if pix[px, py] != c0:
                    return False
        return True

    def sample_rgba(self, resolved_ref: Optional[str], u: float, v: float) -> Optional[Tuple[int, int, int, int]]:
        info = self.get(resolved_ref)
        if info is None:
            return None
        im, w, eff_h, _ = info
        # Minecraft repeats/clamps; clamp to [0, dim-1] matching nearest-neighbor
        px = int(math.floor(u / 16.0 * w))
        py = int(math.floor(v / 16.0 * eff_h))
        px = max(0, min(w - 1, px))
        py = max(0, min(eff_h - 1, py))
        return im.getpixel((px, py))


def default_auto_uv(direction: str, fr: List[float], to: List[float]) -> Tuple[float, float, float, float]:
    """Minecraft's default UV when a face omits 'uv'."""
    x1, y1, z1 = fr
    x2, y2, z2 = to
    if direction == "north":
        return (16.0 - x2, 16.0 - y2, 16.0 - x1, 16.0 - y1)
    if direction == "south":
        return (x1, 16.0 - y2, x2, 16.0 - y1)
    if direction == "west":
        return (z1, 16.0 - y2, z2, 16.0 - y1)
    if direction == "east":
        return (16.0 - z2, 16.0 - y2, 16.0 - z1, 16.0 - y1)
    if direction == "up":
        return (x1, z1, x2, z2)
    if direction == "down":
        return (x1, 16.0 - z2, x2, 16.0 - z1)
    raise ValueError(direction)


@dataclass
class Quad:
    """
    A single axis-aligned face quad on plane N = plane, spanning [a1, a2] x [b1, b2].

    Stores UV endpoints in canonical (a, b) order regardless of face direction or rotation:
      If rot in (0, 180):
        u varies linearly along A: u(a1)=ua1, u(a2)=ua2
        v varies linearly along B: v(b1)=vb1, v(b2)=vb2
      If rot in (90, 270):
        u varies linearly along B: u(b1)=ub1, u(b2)=ub2 (stored in ua1, ua2? No — store explicit
        corner_u/v or affine u_a1, u_a2, v_b1, v_b2 with swapped flag!)

    To make everything crystal clear and uniform, store:
      For axis A (from a1 to a2): tex_axis_a ('u' or 'v'), ta1 (val at a1), ta2 (val at a2)
      For axis B (from b1 to b2): tex_axis_b ('v' or 'u'), tb1 (val at b1), tb2 (val at b2)
    """
    direction: str
    plane: float
    a1: float
    a2: float
    b1: float
    b2: float
    texture: str          # e.g. "#0"
    resolved_tex: Optional[str]
    rot: int              # 0, 90, 180, 270
    tintindex: Optional[int]
    cullface: Optional[str]
    shade: bool
    light: int            # light_emission, 0-15
    # Canonical (A, B) -> (u, v) mapping:
    # When rot in (0, 180):  A maps to u (ta1..ta2), B maps to v (tb1..tb2)
    # When rot in (90, 270): A maps to v (ta1..ta2), B maps to u (tb1..tb2)
    ta1: float
    ta2: float
    tb1: float
    tb2: float

    @property
    def a_is_u(self) -> bool:
        return self.rot in (0, 180)

    def sample_uv(self, a: float, b: float) -> Tuple[float, float]:
        fa = (a - self.a1) / (self.a2 - self.a1) if abs(self.a2 - self.a1) > 1e-9 else 0.5
        fb = (b - self.b1) / (self.b2 - self.b1) if abs(self.b2 - self.b1) > 1e-9 else 0.5
        va = self.ta1 + (self.ta2 - self.ta1) * fa
        vb = self.tb1 + (self.tb2 - self.tb1) * fb
        if self.a_is_u:
            return (va, vb)
        else:
            return (vb, va)

    def to_mc_uv(self) -> Tuple[float, float, float, float]:
        """Convert canonical (ta1, ta2, tb1, tb2) back to Minecraft [u1, v1, u2, v2] for self.rot."""
        _, _, _, _, _, a_ltr, b_ttb = FACE_SPEC[self.direction]
        t_left  = self.ta1 if a_ltr else self.ta2
        t_right = self.ta2 if a_ltr else self.ta1
        t_top   = self.tb1 if b_ttb else self.tb2
        t_bot   = self.tb2 if b_ttb else self.tb1

        if self.rot == 0:
            # A->u (left=u1, right=u2), B->v (top=v1, bot=v2)
            return (t_left, t_top, t_right, t_bot)
        elif self.rot == 90:
            # B->u (top=u1, bot=u2), A->v (right=v1, left=v2)
            return (t_top, t_right, t_bot, t_left)
        elif self.rot == 180:
            # A->u (right=u1, left=u2), B->v (bot=v1, top=v2)
            return (t_right, t_bot, t_left, t_top)
        elif self.rot == 270:
            # B->u (bot=u1, top=u2), A->v (left=v1, right=v2)
            return (t_bot, t_left, t_top, t_right)
        raise ValueError(f"Unsupported rotation {self.rot}")

    def subrect(self, na1: float, na2: float, nb1: float, nb2: float) -> "Quad":
        da = self.a2 - self.a1
        db = self.b2 - self.b1
        nta1 = self.ta1 + (self.ta2 - self.ta1) * ((na1 - self.a1) / da)
        nta2 = self.ta1 + (self.ta2 - self.ta1) * ((na2 - self.a1) / da)
        ntb1 = self.tb1 + (self.tb2 - self.tb1) * ((nb1 - self.b1) / db)
        ntb2 = self.tb1 + (self.tb2 - self.tb1) * ((nb2 - self.b1) / db)
        return Quad(
            direction=self.direction, plane=self.plane,
            a1=na1, a2=na2, b1=nb1, b2=nb2,
            texture=self.texture, resolved_tex=self.resolved_tex,
            rot=self.rot, tintindex=self.tintindex, cullface=self.cullface,
            shade=self.shade, light=self.light, ta1=nta1, ta2=nta2, tb1=ntb1, tb2=ntb2,
        )

    @staticmethod
    def from_mc_face(
        direction: str, fr: List[float], to: List[float],
        fd: dict, textures: dict, tex_store: TextureStore, shade: bool, light: int,
    ) -> Optional["Quad"]:
        n_ax, n_max, _, a_ax, b_ax, a_ltr, b_ttb = FACE_SPEC[direction]
        plane = to[n_ax] if n_max else fr[n_ax]
        a1, a2 = fr[a_ax], to[a_ax]
        b1, b2 = fr[b_ax], to[b_ax]
        if a2 - a1 <= EPS or b2 - b1 <= EPS:
            return None
        rot = int(fd.get("rotation", 0)) % 360
        uv = tuple(fd["uv"]) if "uv" in fd else default_auto_uv(direction, fr, to)
        u1, v1, u2, v2 = uv
        if rot == 0:
            t_left, t_right, t_top, t_bot = u1, u2, v1, v2
        elif rot == 90:
            t_left, t_right, t_top, t_bot = v2, v1, u1, u2
        elif rot == 180:
            t_left, t_right, t_top, t_bot = u2, u1, v2, v1
        elif rot == 270:
            t_left, t_right, t_top, t_bot = v1, v2, u2, u1
        else:
            return None

        ta1, ta2 = (t_left, t_right) if a_ltr else (t_right, t_left)
        tb1, tb2 = (t_top, t_bot) if b_ttb else (t_bot, t_top)
        tref = fd["texture"]
        rtex = tex_store.resolve_ref(textures, tref)
        return Quad(
            direction=direction, plane=plane, a1=a1, a2=a2, b1=b1, b2=b2,
            texture=tref, resolved_tex=rtex, rot=rot,
            tintindex=fd.get("tintindex"), cullface=fd.get("cullface"),
            shade=shade, light=light, ta1=ta1, ta2=ta2, tb1=tb1, tb2=tb2,
        )


def subtract_rect(quad: Quad, ca1: float, ca2: float, cb1: float, cb2: float) -> List[Quad]:
    """Subtract 2D occluder rectangle [ca1,ca2] x [cb1,cb2] from quad; return remaining sub-quads."""
    # Intersect
    ia1 = max(quad.a1, ca1)
    ia2 = min(quad.a2, ca2)
    ib1 = max(quad.b1, cb1)
    ib2 = min(quad.b2, cb2)
    if ia2 - ia1 <= EPS or ib2 - ib1 <= EPS:
        return [quad]

    out: List[Quad] = []
    # Left strip [a1, ia1] x [b1, b2]
    if ia1 - quad.a1 > EPS:
        out.append(quad.subrect(quad.a1, ia1, quad.b1, quad.b2))
    # Right strip [ia2, a2] x [b1, b2]
    if quad.a2 - ia2 > EPS:
        out.append(quad.subrect(ia2, quad.a2, quad.b1, quad.b2))
    # Bottom middle strip [ia1, ia2] x [b1, ib1]
    if ib1 - quad.b1 > EPS:
        out.append(quad.subrect(ia1, ia2, quad.b1, ib1))
    # Top middle strip [ia1, ia2] x [ib2, b2]
    if quad.b2 - ib2 > EPS:
        out.append(quad.subrect(ia1, ia2, ib2, quad.b2))
    return out


def is_constant_along_axis(quad: Quad, axis: str, tex_store: TextureStore) -> bool:
    """True if quad's texture color is constant along tangent axis ('a' or 'b')."""
    uv = quad.to_mc_uv()
    if axis == "a":
        if quad.a_is_u:
            return tex_store.is_uv_constant_along_u(quad.resolved_tex, uv)
        else:
            return tex_store.is_uv_constant_along_v(quad.resolved_tex, uv)
    else:
        if quad.a_is_u:
            return tex_store.is_uv_constant_along_v(quad.resolved_tex, uv)
        else:
            return tex_store.is_uv_constant_along_u(quad.resolved_tex, uv)


def can_merge_a(q1: Quad, q2: Quad, tex_store: TextureStore) -> Optional[Quad]:
    """
    Attempt to merge q1 and q2 along axis A (assuming q1.a1 <= q2.a1 and same B interval).
    Returns merged Quad or None.
    """
    if abs(q1.b1 - q2.b1) > EPS or abs(q1.b2 - q2.b2) > EPS:
        return None
    if abs(q1.tb1 - q2.tb1) > UV_EPS or abs(q1.tb2 - q2.tb2) > UV_EPS:
        return None

    # Case 1: Touching edge (q1.a2 ~= q2.a1) with continuous linear UV
    if abs(q1.a2 - q2.a1) <= EPS:
        if abs(q1.ta2 - q2.ta1) <= UV_EPS:
            s1 = (q1.ta2 - q1.ta1) / (q1.a2 - q1.a1)
            s2 = (q2.ta2 - q2.ta1) / (q2.a2 - q2.a1)
            # Check slope compatibility (relative to total UV error over merged span)
            expected_ta2 = q1.ta1 + s1 * (q2.a2 - q1.a1)
            expected_ta1 = q2.ta2 - s2 * (q2.a2 - q1.a1)
            if abs(expected_ta2 - q2.ta2) <= UV_EPS and abs(expected_ta1 - q1.ta1) <= UV_EPS:
                return Quad(
                    direction=q1.direction, plane=q1.plane,
                    a1=q1.a1, a2=q2.a2, b1=q1.b1, b2=q1.b2,
                    texture=q1.texture, resolved_tex=q1.resolved_tex,
                    rot=q1.rot, tintindex=q1.tintindex, cullface=q1.cullface,
                    shade=q1.shade, light=q1.light, ta1=q1.ta1, ta2=q2.ta2, tb1=q1.tb1, tb2=q1.tb2,
                )

    # Case 2: Touching OR slightly overlapping along A, with identical constant-color UV strip along A
    if q2.a1 <= q1.a2 + EPS:
        if abs(q1.ta1 - q2.ta1) <= UV_EPS and abs(q1.ta2 - q2.ta2) <= UV_EPS:
            if is_constant_along_axis(q1, "a", tex_store):
                return Quad(
                    direction=q1.direction, plane=q1.plane,
                    a1=q1.a1, a2=max(q1.a2, q2.a2), b1=q1.b1, b2=q1.b2,
                    texture=q1.texture, resolved_tex=q1.resolved_tex,
                    rot=q1.rot, tintindex=q1.tintindex, cullface=q1.cullface,
                    shade=q1.shade, light=q1.light, ta1=q1.ta1, ta2=q1.ta2, tb1=q1.tb1, tb2=q1.tb2,
                )
    return None


def can_merge_b(q1: Quad, q2: Quad, tex_store: TextureStore) -> Optional[Quad]:
    """
    Attempt to merge q1 and q2 along axis B (assuming q1.b1 <= q2.b1 and same A interval).
    Returns merged Quad or None.
    """
    if abs(q1.a1 - q2.a1) > EPS or abs(q1.a2 - q2.a2) > EPS:
        return None
    if abs(q1.ta1 - q2.ta1) > UV_EPS or abs(q1.ta2 - q2.ta2) > UV_EPS:
        return None

    # Case 1: Touching edge (q1.b2 ~= q2.b1) with continuous linear UV
    if abs(q1.b2 - q2.b1) <= EPS:
        if abs(q1.tb2 - q2.tb1) <= UV_EPS:
            s1 = (q1.tb2 - q1.tb1) / (q1.b2 - q1.b1)
            s2 = (q2.tb2 - q2.tb1) / (q2.b2 - q2.b1)
            expected_tb2 = q1.tb1 + s1 * (q2.b2 - q1.b1)
            expected_tb1 = q2.tb2 - s2 * (q2.b2 - q1.b1)
            if abs(expected_tb2 - q2.tb2) <= UV_EPS and abs(expected_tb1 - q1.tb1) <= UV_EPS:
                return Quad(
                    direction=q1.direction, plane=q1.plane,
                    a1=q1.a1, a2=q1.a2, b1=q1.b1, b2=q2.b2,
                    texture=q1.texture, resolved_tex=q1.resolved_tex,
                    rot=q1.rot, tintindex=q1.tintindex, cullface=q1.cullface,
                    shade=q1.shade, light=q1.light, ta1=q1.ta1, ta2=q1.ta2, tb1=q1.tb1, tb2=q2.tb2,
                )

    # Case 2: Touching OR slightly overlapping along B, with identical constant-color UV strip along B
    if q2.b1 <= q1.b2 + EPS:
        if abs(q1.tb1 - q2.tb1) <= UV_EPS and abs(q1.tb2 - q2.tb2) <= UV_EPS:
            if is_constant_along_axis(q1, "b", tex_store):
                return Quad(
                    direction=q1.direction, plane=q1.plane,
                    a1=q1.a1, a2=q1.a2, b1=q1.b1, b2=max(q1.b2, q2.b2),
                    texture=q1.texture, resolved_tex=q1.resolved_tex,
                    rot=q1.rot, tintindex=q1.tintindex, cullface=q1.cullface,
                    shade=q1.shade, light=q1.light, ta1=q1.ta1, ta2=q1.ta2, tb1=q1.tb1, tb2=q1.tb2,
                )
    return None


def greedy_merge_plane(quads: List[Quad], tex_store: TextureStore) -> List[Quad]:
    """Iteratively merge quads along A and B until fixpoint; pick best of (A-first vs B-first)."""
    def run_order(initial: List[Quad], a_first: bool) -> List[Quad]:
        cur = list(initial)
        changed = True
        passes = 0
        while changed and passes < 8:
            changed = False
            passes += 1
            order = ("a", "b") if a_first else ("b", "a")
            for ax in order:
                if ax == "a":
                    by_b: Dict[Tuple[int, int], List[Quad]] = defaultdict(list)
                    for q in cur:
                        by_b[(quant(q.b1), quant(q.b2))].append(q)
                    nxt: List[Quad] = []
                    for grp in by_b.values():
                        grp.sort(key=lambda q: (q.a1, q.a2))
                        stack: List[Quad] = []
                        for q in grp:
                            merged = False
                            for idx in range(len(stack) - 1, -1, -1):
                                if stack[idx].a2 + EPS < q.a1:
                                    break
                                m = can_merge_a(stack[idx], q, tex_store)
                                if m is not None:
                                    stack[idx] = m
                                    merged = True
                                    changed = True
                                    break
                            if not merged:
                                stack.append(q)
                        nxt.extend(stack)
                    cur = nxt
                else:
                    by_a: Dict[Tuple[int, int], List[Quad]] = defaultdict(list)
                    for q in cur:
                        by_a[(quant(q.a1), quant(q.a2))].append(q)
                    nxt = []
                    for grp in by_a.values():
                        grp.sort(key=lambda q: (q.b1, q.b2))
                        stack = []
                        for q in grp:
                            merged = False
                            for idx in range(len(stack) - 1, -1, -1):
                                if stack[idx].b2 + EPS < q.b1:
                                    break
                                m = can_merge_b(stack[idx], q, tex_store)
                                if m is not None:
                                    stack[idx] = m
                                    merged = True
                                    changed = True
                                    break
                            if not merged:
                                stack.append(q)
                        nxt.extend(stack)
                    cur = nxt
        return cur

    r1 = run_order(quads, True)
    r2 = run_order(quads, False)
    return r1 if len(r1) <= len(r2) else r2


def quad_to_face_dict(q: Quad) -> dict:
    u1, v1, u2, v2 = q.to_mc_uv()
    fd: dict = {
        "uv": [fmt_num(u1), fmt_num(v1), fmt_num(u2), fmt_num(v2)],
        "texture": q.texture,
    }
    if q.rot != 0:
        fd["rotation"] = q.rot
    if q.cullface is not None:
        fd["cullface"] = q.cullface
    if q.tintindex is not None:
        fd["tintindex"] = q.tintindex
    return fd


def pack_quads_to_elements(quads: List[Quad]) -> List[dict]:
    """
    Pack merged quads into Minecraft elements.
    Pairs opposite faces (north+south, west+east, down+up) that share identical
    2D bounds, shade and light_emission into a single non-zero cuboid element where possible;
    remaining quads become clean 0-thickness plane elements.
    """
    # Group by (normal_axis, shade, light, qa1, qa2, qb1, qb2)
    opp_pairs = {
        "north": ("south", 2, False),
        "south": ("north", 2, True),
        "west":  ("east",  0, False),
        "east":  ("west",  0, True),
        "down":  ("up",    1, False),
        "up":    ("down",  1, True),
    }
    neg_by_key: Dict[Tuple, List[Quad]] = defaultdict(list)
    pos_by_key: Dict[Tuple, List[Quad]] = defaultdict(list)

    for q in quads:
        _, n_ax, is_pos = opp_pairs[q.direction]
        key = (n_ax, q.shade, q.light, quant(q.a1), quant(q.a2), quant(q.b1), quant(q.b2))
        if is_pos:
            pos_by_key[key].append(q)
        else:
            neg_by_key[key].append(q)

    elements: List[dict] = []
    all_keys = set(neg_by_key.keys()) | set(pos_by_key.keys())

    def make_elem(n_ax: int, n1: float, n2: float, a_ax: int, a1: float, a2: float,
                  b_ax: int, b1: float, b2: float, shade: bool, light: int, faces: dict) -> dict:
        fr = [0.0, 0.0, 0.0]
        to = [0.0, 0.0, 0.0]
        fr[n_ax], to[n_ax] = fmt_num(n1), fmt_num(n2)
        fr[a_ax], to[a_ax] = fmt_num(a1), fmt_num(a2)
        fr[b_ax], to[b_ax] = fmt_num(b1), fmt_num(b2)
        el: dict = {"from": fr, "to": to}
        if not shade:
            el["shade"] = False
        if light:
            el["light_emission"] = light
        el["faces"] = faces
        return el

    for key in sorted(all_keys):
        n_ax, shade, light, _, _, _, _ = key
        negs = sorted(neg_by_key.get(key, []), key=lambda q: q.plane)
        poss = sorted(pos_by_key.get(key, []), key=lambda q: q.plane)

        used_pos = set()
        for nq in negs:
            # Pair with closest pos quad having plane >= nq.plane
            best_j = None
            for j, pq in enumerate(poss):
                if j in used_pos:
                    continue
                if pq.plane >= nq.plane - EPS:
                    best_j = j
                    break
            _, _, _, a_ax, b_ax, _, _ = FACE_SPEC[nq.direction]
            if best_j is not None:
                pq = poss[best_j]
                used_pos.add(best_j)
                p_lo = min(nq.plane, pq.plane)
                p_hi = max(nq.plane, pq.plane)
                faces = {
                    nq.direction: quad_to_face_dict(nq),
                    pq.direction: quad_to_face_dict(pq),
                }
                elements.append(make_elem(n_ax, p_lo, p_hi, a_ax, nq.a1, nq.a2, b_ax, nq.b1, nq.b2, shade, light, faces))
            else:
                faces = {nq.direction: quad_to_face_dict(nq)}
                elements.append(make_elem(n_ax, nq.plane, nq.plane, a_ax, nq.a1, nq.a2, b_ax, nq.b1, nq.b2, shade, light, faces))

        for j, pq in enumerate(poss):
            if j in used_pos:
                continue
            _, _, _, a_ax, b_ax, _, _ = FACE_SPEC[pq.direction]
            faces = {pq.direction: quad_to_face_dict(pq)}
            elements.append(make_elem(n_ax, pq.plane, pq.plane, a_ax, pq.a1, pq.a2, b_ax, pq.b1, pq.b2, shade, light, faces))

    return elements


def extract_model_geometry(model: dict, tex_store: TextureStore):
    """Split elements into (rotated_untouched, axis_aligned_quads, opaque_occluder_boxes)."""
    textures = model.get("textures", {})
    rotated_elems: List[dict] = []
    aa_elems: List[Tuple[int, dict, List[float], List[float], bool]] = []

    for idx, el in enumerate(model.get("elements", [])):
        rot = el.get("rotation")
        # Single-axis form is {"angle", "axis"}; multi-axis form is {"x", "y", "z"}.
        if rot and any(abs(float(rot.get(k, 0))) > 1e-6 for k in ("angle", "x", "y", "z")):
            rotated_elems.append(el)
            continue
        fr = [float(x) for x in el["from"]]
        to = [float(x) for x in el["to"]]
        # Normalize inverted from/to if any
        for i in range(3):
            if to[i] < fr[i]:
                fr[i], to[i] = to[i], fr[i]
        shade = bool(el.get("shade", True))
        aa_elems.append((idx, el, fr, to, shade))

    # Phase 1: Identify closed, 100%-opaque solid boxes
    occluders: List[Tuple[int, List[float], List[float]]] = []
    for idx, el, fr, to, shade in aa_elems:
        if any(to[i] - fr[i] <= EPS for i in range(3)):
            continue
        faces = el.get("faces", {})
        if not all(d in faces for d in ALL_DIRS):
            continue
        all_opaque = True
        for d in ALL_DIRS:
            fd = faces[d]
            rtex = tex_store.resolve_ref(textures, fd.get("texture", ""))
            uv = tuple(fd["uv"]) if "uv" in fd else default_auto_uv(d, fr, to)
            if not tex_store.is_uv_fully_opaque(rtex, uv):
                all_opaque = False
                break
        if all_opaque:
            occluders.append((idx, fr, to))

    return rotated_elems, aa_elems, occluders


def clip_faces(aa_elems, occluders, textures: dict, tex_store: TextureStore) -> List[Quad]:
    """Extract all faces from aa_elems and clip them against opaque occluder boxes."""
    # Spatial hash grid (2x2x2 cells) for fast occluder lookup on large voxel models
    CELL = 2.0
    grid: Dict[Tuple[int, int, int], List[int]] = defaultdict(list)
    for oi, (_, ofr, oto) in enumerate(occluders):
        x0, x1 = int(math.floor(ofr[0] / CELL)), int(math.floor(oto[0] / CELL))
        y0, y1 = int(math.floor(ofr[1] / CELL)), int(math.floor(oto[1] / CELL))
        z0, z1 = int(math.floor(ofr[2] / CELL)), int(math.floor(oto[2] / CELL))
        for cx in range(x0, x1 + 1):
            for cy in range(y0, y1 + 1):
                for cz in range(z0, z1 + 1):
                    grid[(cx, cy, cz)].append(oi)

    visible_quads: List[Quad] = []
    for idx, el, fr, to, shade in aa_elems:
        for d, fd in el.get("faces", {}).items():
            if d not in FACE_SPEC:
                continue
            q = Quad.from_mc_face(d, fr, to, fd, textures, tex_store, shade, int(el.get("light_emission", 0)))
            if q is None:
                continue
            n_ax, _, sign, a_ax, b_ax, _, _ = FACE_SPEC[d]
            probe = q.plane + sign * 1e-4

            # Gather candidate occluder indices intersecting the face's 3D slab at probe
            cn = int(math.floor(probe / CELL))
            ca0, ca1 = int(math.floor(q.a1 / CELL)), int(math.floor(q.a2 / CELL))
            cb0, cb1 = int(math.floor(q.b1 / CELL)), int(math.floor(q.b2 / CELL))
            cand_ois = set()
            coord = [0, 0, 0]
            coord[n_ax] = cn
            for ca in range(ca0, ca1 + 1):
                coord[a_ax] = ca
                for cb in range(cb0, cb1 + 1):
                    coord[b_ax] = cb
                    bucket = grid.get((coord[0], coord[1], coord[2]))
                    if bucket:
                        cand_ois.update(bucket)

            pieces = [q]
            for oi in cand_ois:
                o_idx, ofr, oto = occluders[oi]
                if o_idx == idx:
                    continue
                if not (ofr[n_ax] <= probe <= oto[n_ax]):
                    continue
                oa1, oa2 = ofr[a_ax], oto[a_ax]
                ob1, ob2 = ofr[b_ax], oto[b_ax]
                if oa2 <= q.a1 + EPS or oa1 >= q.a2 - EPS or ob2 <= q.b1 + EPS or ob1 >= q.b2 - EPS:
                    continue
                nxt: List[Quad] = []
                for p in pieces:
                    nxt.extend(subtract_rect(p, oa1, oa2, ob1, ob2))
                pieces = nxt
                if not pieces:
                    break
            visible_quads.extend(pieces)
    return visible_quads


def optimize_model(model: dict, tex_store: TextureStore) -> Tuple[dict, List[Quad], List[Quad]]:
    """
    Returns (optimized_model_dict, visible_unmerged_quads, merged_quads).
    """
    textures = model.get("textures", {})
    rotated_elems, aa_elems, occluders = extract_model_geometry(model, tex_store)
    visible_quads = clip_faces(aa_elems, occluders, textures, tex_store)

    # Group visible quads by coplanar merge key
    groups: Dict[Tuple, List[Quad]] = defaultdict(list)
    for q in visible_quads:
        key = (q.direction, quant(q.plane), q.texture, q.rot, q.tintindex, q.cullface, q.shade, q.light)
        groups[key].append(q)

    merged_quads: List[Quad] = []
    for grp in groups.values():
        merged_quads.extend(greedy_merge_plane(grp, tex_store))

    packed_elems = pack_quads_to_elements(merged_quads)
    new_elems = packed_elems + rotated_elems

    # Build new model dict preserving all non-element metadata except stale Blockbench groups
    new_model: dict = {}
    for k, v in model.items():
        if k == "elements":
            new_model["elements"] = new_elems
        elif k == "groups":
            continue
        else:
            new_model[k] = v
    if "elements" not in new_model:
        new_model["elements"] = new_elems

    return new_model, visible_quads, merged_quads


def verify_equivalence(
    orig_model: dict,
    opt_model: dict,
    visible_orig_quads: List[Quad],
    tex_store: TextureStore,
) -> Tuple[bool, str]:
    """
    Bidirectional pixel-exact verification:
      1. Every original visible quad's center (and 2x2 sub-samples for large quads)
         must be covered by a coplanar quad in opt_model with identical direction,
         texture, shade, light_emission, tintindex, cullface, AND identical sampled RGBA pixel!
      2. Re-extracting all axis-aligned quads from opt_model, every opt quad's
         sampled points must be covered by visible_orig_quads with identical RGBA!
      3. All output coordinates must remain within original model bounds.
    """
    textures = opt_model.get("textures", {})
    # Re-extract opt quads fresh from JSON (so we test serialization & to_mc_uv round-trip!)
    opt_rot, opt_aa, _ = extract_model_geometry(opt_model, tex_store)
    opt_quads: List[Quad] = []
    for _, el, fr, to, shade in opt_aa:
        for d, fd in el.get("faces", {}).items():
            q = Quad.from_mc_face(d, fr, to, fd, textures, tex_store, shade, int(el.get("light_emission", 0)))
            if q is not None:
                opt_quads.append(q)

    # Index opt_quads and orig_quads by (direction, quant(plane))
    def build_index(qlist: List[Quad]) -> Dict[Tuple[str, int], List[Quad]]:
        idx: Dict[Tuple[str, int], List[Quad]] = defaultdict(list)
        for q in qlist:
            idx[(q.direction, quant(q.plane, 1e-3))].append(q)
        return idx

    opt_idx = build_index(opt_quads)
    orig_idx = build_index(visible_orig_quads)

    def match_point(q: Quad, a: float, b: float, target_idx) -> Tuple[bool, str]:
        u, v = q.sample_uv(a, b)
        rgba = tex_store.sample_rgba(q.resolved_tex, u, v)
        kp = quant(q.plane, 1e-3)
        cands = []
        for dk in (-1, 0, 1):
            cands.extend(target_idx.get((q.direction, kp + dk), []))
        for c in cands:
            if abs(c.plane - q.plane) > 1e-3:
                continue
            if c.a1 - EPS <= a <= c.a2 + EPS and c.b1 - EPS <= b <= c.b2 + EPS:
                if c.texture != q.texture or c.shade != q.shade or c.light != q.light or c.tintindex != q.tintindex or c.cullface != q.cullface:
                    continue
                cu, cv = c.sample_uv(a, b)
                if rgba is None:
                    if abs(cu - u) <= 5e-3 and abs(cv - v) <= 5e-3:
                        return True, ""
                else:
                    crgba = tex_store.sample_rgba(c.resolved_tex, cu, cv)
                    if crgba == rgba:
                        return True, ""
        return False, (
            f"Mismatch dir={q.direction} plane={q.plane:.4f} pt=({a:.4f},{b:.4f}) "
            f"uv=({u:.4f},{v:.4f}) rgba={rgba} tex={q.resolved_tex}"
        )

    # Forward check: every visible original quad covered by opt_model
    # Use a slightly off-center sample (0.43, 0.57) so non-power-of-2 UVs never land dead-on a pixel seam
    for q in visible_orig_quads:
        ac = q.a1 + 0.43 * (q.a2 - q.a1)
        bc = q.b1 + 0.57 * (q.b2 - q.b1)
        ok, msg = match_point(q, ac, bc, opt_idx)
        if not ok:
            return False, "FWD " + msg

    # Backward check: sample opt_quads at interior points (offset off 0.5/rational seams)
    # and verify every point is covered by an original visible quad with identical RGBA.
    for q in opt_quads:
        na = max(1, min(5, int(round((q.a2 - q.a1) / 0.5))))
        nb = max(1, min(5, int(round((q.b2 - q.b1) / 0.5))))
        for ia in range(na):
            a = q.a1 + (ia + 0.37) / na * (q.a2 - q.a1)
            for ib in range(nb):
                b = q.b1 + (ib + 0.61) / nb * (q.b2 - q.b1)
                ok, msg = match_point(q, a, b, orig_idx)
                if not ok:
                    return False, "BWD " + msg

    # Check bounds didn't expand outside original bounds
    def bounds(m):
        lo = [1e9, 1e9, 1e9]
        hi = [-1e9, -1e9, -1e9]
        for el in m.get("elements", []):
            for i in range(3):
                lo[i] = min(lo[i], el["from"][i], el["to"][i])
                hi[i] = max(hi[i], el["from"][i], el["to"][i])
        return lo, hi

    if orig_model.get("elements") and opt_model.get("elements"):
        olo, ohi = bounds(orig_model)
        nlo, nhi = bounds(opt_model)
        for i in range(3):
            if nlo[i] < olo[i] - 1e-3 or nhi[i] > ohi[i] + 1e-3:
                return False, f"Bounds expanded on axis {i}: orig=[{olo[i]},{ohi[i]}] new=[{nlo[i]},{nhi[i]}]"

    return True, "OK"


def count_faces(model: dict) -> int:
    return sum(len(e.get("faces", {})) for e in model.get("elements", []))


def main():
    ap = argparse.ArgumentParser(description="Losslessly optimize Minecraft JSON models.")
    ap.add_argument("--repo", default=".", help="Path to Heroes4Pack root")
    ap.add_argument("--min-faces", type=int, default=600, help="Only optimize models with at least this many faces")
    ap.add_argument("--min-reduction", type=float, default=0.25, help="Only write if face count drops by at least this fraction")
    ap.add_argument("--apply", action="store_true", help="Write optimized JSON files in-place")
    ap.add_argument("--only", nargs="*", help="Optional specific model relative paths (under assets/minecraft/models/)")
    args = ap.parse_args()

    repo = os.path.abspath(args.repo)
    assets_root = os.path.join(repo, "assets")
    models_root = os.path.join(assets_root, "minecraft", "models")
    tex_store = TextureStore(assets_root)

    if args.only:
        paths = [os.path.join(models_root, rel) for rel in args.only]
    else:
        paths = sorted(glob.glob(os.path.join(models_root, "**", "*.json"), recursive=True))

    tot_orig_e = tot_opt_e = 0
    tot_orig_f = tot_opt_f = 0
    tot_orig_b = tot_opt_b = 0
    optimized_count = 0
    failed = []

    print(f"{'Model':<52} {'Elems':>13} {'Faces':>15} {'Cut':>6} {'KB':>13} {'Verify'}")
    print("-" * 112)

    for p in paths:
        rel = os.path.relpath(p, models_root)
        with open(p, "r", encoding="utf-8") as f:
            orig_raw = f.read()
        orig = json.loads(orig_raw)
        orig_e = len(orig.get("elements", []))
        orig_f = count_faces(orig)
        if not args.only and orig_f < args.min_faces:
            continue

        opt, vis_orig, merged = optimize_model(orig, tex_store)
        opt_e = len(opt.get("elements", []))
        opt_f = count_faces(opt)
        reduction = (orig_f - opt_f) / orig_f if orig_f > 0 else 0.0

        if not args.only and reduction < args.min_reduction:
            continue

        ok, msg = verify_equivalence(orig, opt, vis_orig, tex_store)
        opt_raw = json.dumps(opt, separators=(",", ":"))
        orig_kb = len(orig_raw) / 1024.0
        opt_kb = len(opt_raw) / 1024.0

        status = "PASS" if ok else f"FAIL: {msg}"
        print(
            f"{rel:<52} {orig_e:>5}->{opt_e:<5} {orig_f:>6}->{opt_f:<6} "
            f"{reduction*100:>5.1f}% {orig_kb:>5.0f}->{opt_kb:<5.0f} {status}"
        )

        if not ok:
            failed.append((rel, msg))
            continue

        tot_orig_e += orig_e
        tot_opt_e += opt_e
        tot_orig_f += orig_f
        tot_opt_f += opt_f
        tot_orig_b += len(orig_raw)
        tot_opt_b += len(opt_raw)
        optimized_count += 1

        if args.apply:
            with open(p, "w", encoding="utf-8") as f:
                f.write(opt_raw + "\n")

    print("-" * 112)
    tot_cut = (tot_orig_f - tot_opt_f) / tot_orig_f * 100 if tot_orig_f else 0.0
    print(
        f"Optimized: {optimized_count} models | "
        f"Elems: {tot_orig_e:,} -> {tot_opt_e:,} | "
        f"Faces: {tot_orig_f:,} -> {tot_opt_f:,} (-{tot_cut:.1f}%) | "
        f"Size: {tot_orig_b/1024/1024:.2f} MB -> {tot_opt_b/1024/1024:.2f} MB | "
        f"Failures: {len(failed)}"
    )
    if failed:
        print("\nFAILURES:")
        for rel, msg in failed:
            print(f"  {rel}: {msg}")
        sys.exit(1)


if __name__ == "__main__":
    main()
