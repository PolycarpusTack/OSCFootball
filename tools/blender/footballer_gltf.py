"""The footballer of the game's 3D edition: one .glb with an animation for each pose of
footballer.py (ANIMS), on the spot, facing +Y in Blender (-Z in Godot).

    blender -b -P tools/blender/footballer_gltf.py -- <out.glb> [anim ...]   (default: all)

or, without Blender itself, with its Python module (pip install bpy numpy):

    python tools/blender/footballer_gltf.py -- <out.glb> [anim ...]

The sprites are drawn from footballer.py's figure and still frames; here the same joints carry a
rounder body (figure()), and the motion is made for 60 pictures a second:
- run ("sprint"), jog and walk are a stride worked out from the feet (stride()): a foot on the
  ground stays where it is while the body passes over it, and the legs follow from that;
- the other poses go through footballer.py's frames in a smooth curve (glide()), the arms and the
  head a moment behind the body, as they'd swing;
- standing breathes and shifts its weight; the referee and a keeper on his line have their own.

The parts are rigid and hang on empties, so an animation is the empties' own rotations (and the
pelvis's place). They're written as one mesh on a skeleton, a bone for each empty and named as it, so
the game draws a player in one go. The mesh has one material; its UVs aren't a picture but say what
each vertex is, for scripts/kit3d.gdshader: U the kit slot (fb.SLOTS, 0 the striped shirt), V metres
across its part, for the stripes.
"""
import json
import math
import os
import struct
import sys

import bpy
import numpy as np
from mathutils import Euler

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import footballer as fb  # noqa: E402  (its poses, ANIMS and joint(); doesn't render on import)

FPS = 30
SIDES = (("L", -1.0), ("R", 1.0))
THIGH, SHIN = 0.43, 0.42  # metres, hip to knee to ankle
ANKLE = 0.06  # the ankle above the sole
BALL, HEEL = 0.11, -0.06  # the ball of the foot and the heel, ahead of the ankle
PELVIS = 0.95  # its height at rest; the hips are 0.05 under it

# --- the body ---------------------------------------------------------------------------------


class Part:
    """One joint's mesh, put together from rounded tubes; a surface for each colour."""

    def __init__(self):
        self.verts, self.faces, self.slots, self.colours = [], [], [], []

    def tube(self, colour, rings, sides=12, along="z"):
        """Rings (at, half width, half depth, offset) from one end to the other, closed, smooth.
        Along z the offset is forward (y); along y (a boot) it is up (z)."""
        if colour not in self.colours:
            self.colours.append(colour)
        slot = self.colours.index(colour)
        first = len(self.verts)
        for at, w, d, off in rings:
            for i in range(sides):
                a = math.tau * i / sides
                u, v = w * math.cos(a), d * math.sin(a) + off
                self.verts.append((u, v, at) if along == "z" else (u, at, v))
        flip = (rings[-1][0] < rings[0][0]) != (along == "y")
        for r in range(len(rings) - 1):
            for i in range(sides):
                a, b = first + r * sides + i, first + r * sides + (i + 1) % sides
                self._face([a, b, b + sides, a + sides], flip, slot)
        self._face([first + i for i in reversed(range(sides))], flip, slot)
        last = first + (len(rings) - 1) * sides
        self._face([last + i for i in range(sides)], flip, slot)
        return self

    def blob(self, colour, at, size, sides=10, rows=6):
        rings = []
        for r in range(rows + 1):
            a = math.pi * (0.04 + 0.92 * r / rows)
            rings.append((at[2] - size[2] * math.cos(a), size[0] * math.sin(a), size[1] * math.sin(a), at[1]))
        first = len(self.verts)
        self.tube(colour, rings, sides)
        self.verts[first:] = [(x + at[0], y, z) for x, y, z in self.verts[first:]]
        return self

    def _face(self, f, flip, slot):
        self.faces.append(f[::-1] if flip else f)
        self.slots.append(slot)

    def hang(self, name, parent):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        for c in self.colours:
            mesh.materials.append(bpy.data.materials.get(c) or bpy.data.materials.new(c))
        for p, slot in zip(mesh.polygons, self.slots):
            p.material_index = slot
            p.use_smooth = len(p.vertices) == 4  # the ends stay flat
        o = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(o)
        o.parent = parent
        return o


def figure():
    """The body on footballer.py's joints. Faces +Y; its left is -X. Returns the joints."""
    root = fb.joint("root", None, (0.0, 0.0, 0.0))
    pelvis = fb.joint("pelvis", root, (0.0, 0.0, PELVIS))
    Part().tube("shorts", [(0.03, 0.13, 0.09, 0.0), (-0.01, 0.165, 0.115, -0.005), (-0.05, 0.178, 0.125, -0.01),
                           (-0.11, 0.15, 0.105, -0.005)], 14).hang("hips", pelvis)
    torso = fb.joint("torso", pelvis, (0.0, 0.0, 0.0))
    Part().tube("striped", [(-0.06, 0.206, 0.15, -0.006), (0.02, 0.19, 0.136, -0.003), (0.1, 0.158, 0.112, 0.0), (0.22, 0.172, 0.12, 0.004),
                            (0.33, 0.196, 0.13, 0.008), (0.42, 0.21, 0.126, 0.002), (0.475, 0.19, 0.108, -0.006),
                            (0.51, 0.13, 0.085, -0.01), (0.535, 0.068, 0.064, -0.008)], 16) \
        .tube("skin", [(0.5, 0.054, 0.056, -0.004), (0.62, 0.05, 0.053, 0.006)], 10).hang("body", torso)
    head = fb.joint("head", torso, (0.0, 0.0, 0.62))
    Part().tube("skin", [(-0.05, 0.034, 0.04, 0.04), (-0.03, 0.058, 0.066, 0.026), (0.02, 0.078, 0.092, 0.012),
                         (0.08, 0.086, 0.105, 0.004), (0.13, 0.085, 0.105, 0.0), (0.18, 0.066, 0.084, -0.004),
                         (0.205, 0.03, 0.04, -0.004)], 14) \
        .tube("skin", [(0.04, 0.016, 0.02, 0.108), (0.085, 0.009, 0.012, 0.104)], 6) \
        .blob("skin", (-0.087, -0.004, 0.065), (0.012, 0.02, 0.03), 6, 4) \
        .blob("skin", (0.087, -0.004, 0.065), (0.012, 0.02, 0.03), 6, 4) \
        .blob("hair", (-0.034, 0.099, 0.098), (0.018, 0.01, 0.007), 6, 4) \
        .blob("hair", (0.034, 0.099, 0.098), (0.018, 0.01, 0.007), 6, 4) \
        .tube("hair", [(0.0, 0.05, 0.04, -0.052), (0.04, 0.08, 0.075, -0.034), (0.1, 0.091, 0.094, -0.022),
                       (0.14, 0.092, 0.104, -0.012), (0.185, 0.077, 0.094, -0.008), (0.216, 0.044, 0.056, -0.008),
                       (0.222, 0.012, 0.016, -0.008)], 14).hang("skull", head)
    j = {"root": root, "pelvis": pelvis, "torso": torso, "head": head}
    for side, x in SIDES:
        hip = fb.joint("hip" + side, pelvis, (0.095 * x, 0.0, -0.05))
        Part().tube("shorts", [(0.035, 0.06, 0.08, 0.0), (-0.01, 0.09, 0.11, 0.0), (-0.12, 0.096, 0.11, 0.0),
                               (-0.25, 0.1, 0.112, 0.0)]) \
            .tube("skin", [(-0.2, 0.082, 0.09, 0.0), (-0.3, 0.07, 0.076, 0.0), (-0.4, 0.056, 0.06, 0.002),
                           (-0.45, 0.05, 0.054, 0.004), (-0.48, 0.03, 0.034, 0.004)]).hang("thigh" + side, hip)
        knee = fb.joint("knee" + side, hip, (0.0, 0.0, -THIGH))
        Part().tube("skin", [(0.03, 0.036, 0.04, 0.002), (0.0, 0.052, 0.056, 0.004), (-0.08, 0.052, 0.056, -0.002)], 10) \
            .tube("socks", [(-0.055, 0.056, 0.06, -0.002), (-0.13, 0.062, 0.07, -0.012), (-0.2, 0.057, 0.064, -0.012),
                            (-0.32, 0.041, 0.045, -0.004), (-0.4, 0.038, 0.043, 0.0), (-0.44, 0.03, 0.036, 0.0)]) \
            .hang("shin" + side, knee)
        ankle = fb.joint("ankle" + side, knee, (0.0, 0.0, -SHIN))
        Part().tube("boots", [(-0.07, 0.022, 0.026, -0.026), (-0.05, 0.036, 0.046, -0.014), (0.0, 0.042, 0.052, -0.008),
                              (0.06, 0.045, 0.036, -0.024), (0.12, 0.047, 0.028, -0.032), (0.165, 0.036, 0.021, -0.036),
                              (0.185, 0.016, 0.01, -0.04)], 12, along="y").hang("boot" + side, ankle)
        shoulder = fb.joint("shoulder" + side, torso, (0.215 * x, 0.0, 0.45))
        Part().tube("shirt", [(0.055, 0.035, 0.04, 0.0), (0.03, 0.062, 0.068, 0.0), (-0.03, 0.068, 0.074, 0.0),
                              (-0.11, 0.066, 0.072, 0.0), (-0.18, 0.07, 0.076, 0.0)]) \
            .tube("skin", [(-0.14, 0.046, 0.05, 0.0), (-0.24, 0.041, 0.044, 0.0), (-0.29, 0.038, 0.04, 0.0),
                           (-0.31, 0.022, 0.024, 0.0)], 10).hang("arm" + side, shoulder)
        elbow = fb.joint("elbow" + side, shoulder, (0.0, 0.0, -0.28))
        Part().tube("skin", [(0.03, 0.022, 0.024, 0.0), (0.0, 0.039, 0.042, 0.0), (-0.07, 0.042, 0.045, 0.0),
                             (-0.16, 0.034, 0.036, 0.0), (-0.235, 0.025, 0.029, 0.0)], 10) \
            .blob("skin", (0.0, 0.006, -0.275), (0.024, 0.042, 0.06), 8, 5) \
            .blob("skin", (-0.008 * x, 0.042, -0.262), (0.014, 0.016, 0.032), 6, 4).hang("forearm" + side, elbow)
        j.update({"hip" + side: hip, "knee" + side: knee, "ankle" + side: ankle,
                  "shoulder" + side: shoulder, "elbow" + side: elbow})
    return j


# --- the stride -------------------------------------------------------------------------------


def smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3.0 - 2.0 * x)


def leg(y, z, pitch, tilt):
    """Hip, knee and ankle angles that put the ankle at (y, z) from the hip, the sole at `pitch`
    (+: toes up), on a pelvis tilted `tilt`."""
    reach = THIGH + SHIN - 0.004
    d = math.hypot(y, z)
    if d > reach:
        y, z, d = y * reach / d, z * reach / d, reach
    bend = math.pi - math.acos((THIGH ** 2 + SHIN ** 2 - d * d) / (2.0 * THIGH * SHIN))
    hip = math.atan2(y, -z) + math.acos(min(1.0, (THIGH ** 2 + d * d - SHIN ** 2) / (2.0 * THIGH * d)))
    return hip - tilt, -bend, pitch - hip + bend


def stride(far, duty, ahead, high, bob, kick, strike, push, lean, twist, arms, elbow, trail=0.35, arm_bias=0.0):
    """A cycle of two steps over `far` metres. Each foot is down for `duty` of it, set down
    `strike` (toes up, rad) `ahead` of the middle and pushing off to `push`; the hips are `high`
    up and bob by `bob` (+: lowest over the standing leg, a run; -: highest, a walk); the foot
    comes through `kick` high. `twist`: the hips' turn with the legs, the shoulders against it."""
    span = far * duty

    def on_ground(u):  # ankle from the point under the hips, u in 0..duty
        y = ahead + span / 2.0 - far * u
        s = u / duty
        pitch = strike * (1.0 - smooth(s / 0.25)) + push * smooth((s - 0.45) / 0.55) ** 1.3
        pivot = BALL if pitch < 0.0 else HEEL  # rolls over the heel, then the ball of the foot
        c, n = math.cos(pitch), math.sin(pitch)
        return y + pivot - (pivot * c + ANKLE * n), -(pivot * n - ANKLE * c), pitch

    off, land = on_ground(duty), on_ground(0.0)

    def foot(u):
        u %= 1.0
        if u <= duty:
            return on_ground(u)
        s = (u - duty) / (1.0 - duty)
        back = -far * (1.0 - duty)  # it leaves going back with the ground, partly, and lands so, nearly
        h00, h10, h01, h11 = 2 * s ** 3 - 3 * s * s + 1, s ** 3 - 2 * s * s + s, 3 * s * s - 2 * s ** 3, s ** 3 - s * s
        y = h00 * off[0] + h10 * trail * back + h01 * land[0] + h11 * 0.75 * back
        z = off[1] + (land[1] - off[1]) * smooth(s) + kick * math.sin(math.pi * s ** 0.95) ** 1.1
        pitch = push + (strike - push) * smooth((s - 0.15) / 0.75) + 0.6 * push * math.sin(math.pi * min(1.0, s / 0.5)) * 0.5
        return y, z, pitch

    def pose(j, u):
        a = math.tau * u
        tilt = -0.25 * lean
        height = high - bob * math.cos(2.0 * (a - math.pi * duty))
        yaw = -twist * math.cos(a)  # the left hip is forward as the left foot lands
        roll = 0.35 * twist * math.sin(a - math.pi * duty + math.pi / 2.0)
        j["pelvis"].location = (0.02 * bob / abs(bob) * -math.cos(a - math.pi * duty), 0.0, height + 0.05)
        j["pelvis"].rotation_euler = (tilt, roll, yaw)
        for side, half in (("L", 0.0), ("R", 0.5)):
            y, z, pitch = foot(u + half)
            hip, knee, ankle = leg(y, z - height, pitch, tilt)
            j["hip" + side].rotation_euler = (hip, 0.0, -yaw)
            j["knee" + side].rotation_euler.x = knee
            j["ankle" + side].rotation_euler.x = ankle
            swing = -math.cos(a + math.tau * half - 0.15)  # against the leg of its side, a touch late
            j["shoulder" + side].rotation_euler.x = arms * swing + arm_bias
            j["shoulder" + side].rotation_euler.z = (0.25 if side == "L" else -0.25) * -max(0.0, swing) * arms
            j["elbow" + side].rotation_euler.x = elbow * (1.0 + 0.22 * -math.cos(a + math.tau * half - 0.5))
            fb._out(j, side, 0.13)
        j["torso"].rotation_euler = (-0.75 * lean, -0.8 * roll, -2.1 * yaw)
        j["head"].rotation_euler = (0.75 * lean + 0.03 * math.cos(2.0 * a), 0.0, 1.1 * yaw)

    return pose


# What the game plays at a sprinter's 9 m/s, a jogger's 4.5 and a walker's 1.5; Puppet.STRIDE has
# their first numbers, the metres in a cycle.
SPRINT = stride(4.4, 0.21, 0.02, 0.83, 0.028, 0.36, 0.05, -1.05, 0.34, 0.2, 0.95, 1.55)
JOG = stride(2.8, 0.3, 0.02, 0.848, 0.026, 0.2, 0.12, -0.8, 0.16, 0.13, 0.5, 1.4)
WALK = stride(1.45, 0.6, 0.0, 0.872, -0.014, 0.07, 0.3, -0.6, 0.04, 0.1, 0.38, 0.35, trail=0.6)


def wings(j, u):
    """Running, arms out like wings, banking from side to side."""
    JOG(j, u)
    for side in ("L", "R"):
        j["shoulder" + side].rotation_euler = (0.0, 0.0, 0.0)
        fb._out(j, side, 1.4)
        j["elbow" + side].rotation_euler.x = 0.05
    j["torso"].rotation_euler.y = 0.24 * math.sin(math.tau * u)


def fists(j, u):
    """Running with both fists up."""
    JOG(j, u)
    for side, x in SIDES:
        j["shoulder" + side].rotation_euler = (2.75 + 0.2 * math.sin(math.tau * u + x), 0.0, 0.0)
        fb._out(j, side, -0.3)  # up there, that's apart
        j["elbow" + side].rotation_euler.x = 0.5 + 0.2 * math.sin(math.tau * u + x - 0.6)


# --- standing ---------------------------------------------------------------------------------


def plant(j, x, height, wide=0.13, split=0.0, tilt=0.0):
    """Both feet flat on the ground, `wide` out either way and `split` apart front to back, the
    pelvis at `x`, its hips `height` up."""
    j["pelvis"].location = (x, 0.0, height + 0.05)
    j["pelvis"].rotation_euler.x = tilt
    for side, s in SIDES:
        out = (wide * s - (0.095 * s + x))
        roll = math.atan2(out, height - ANKLE)
        hip, knee, ankle = leg(-split * s, -math.hypot(out, height - ANKLE), 0.0, tilt)
        j["hip" + side].rotation_euler = (hip, -roll, 0.0)
        j["knee" + side].rotation_euler.x = knee
        j["ankle" + side].rotation_euler = (ankle, roll, 0.0)


def stand(j, u):
    """At ease: breathing twice while the weight goes to one leg and back."""
    a = math.tau * u
    breath, sway = math.sin(2.0 * a), math.sin(a)
    plant(j, 0.028 * sway, 0.893 + 0.003 * breath, split=0.03)
    j["pelvis"].rotation_euler.y = 0.035 * sway
    j["torso"].rotation_euler = (0.01 + 0.014 * breath, -0.05 * sway, 0.05 * math.sin(a + 0.8))
    j["head"].rotation_euler = (-0.012 * breath, 0.02 * sway, 0.1 * math.sin(a - 0.6))
    for side, s in SIDES:
        j["shoulder" + side].rotation_euler.x = 0.06 + 0.05 * math.sin(a + 0.5 * s)
        j["elbow" + side].rotation_euler.x = 0.3 + 0.04 * math.sin(2.0 * a - 0.7)
        fb._out(j, side, 0.13 + 0.012 * breath)


def keeper(j, u):
    """A keeper with the ball about: low, on his toes, gloves ready."""
    a = math.tau * u
    dip = math.sin(2.0 * a)
    plant(j, 0.03 * math.sin(a), 0.785 + 0.014 * dip, wide=0.22, tilt=-0.12)
    j["torso"].rotation_euler = (-0.3 - 0.03 * dip, 0.0, 0.04 * math.sin(a))
    j["head"].rotation_euler.x = 0.34
    for side, s in SIDES:
        j["shoulder" + side].rotation_euler.x = 0.3 + 0.06 * math.sin(2.0 * a - 0.6)
        j["elbow" + side].rotation_euler.x = 1.25 + 0.08 * math.sin(2.0 * a - 1.0)
        fb._out(j, side, 0.5)


# name: pose at u (0..1) of a cycle, its length in ticks. The run, jog and walk last a second, so
# the seconds into them are the part of the cycle.
CYCLES = {"sprint": (SPRINT, 30), "jog": (JOG, 30), "walk": (WALK, 30), "xstandd": (stand, 120), "gready": (keeper, 48)}

# --- the poses with frames --------------------------------------------------------------------

# The referee: at ease between, the right arm does it.
_REF = {"hipL": (0.02, 0.05, None), "hipR": (0.02, -0.05, None), "kneeL": -0.06, "kneeR": -0.06, "elbowL": 0.3, "elbowR": 0.3}
REF_POINT = fb.keyed([
    _REF,
    {**_REF, "shoulderR": 0.9, "elbowR": 1.3, "torso": (0.0, 0.0, 0.15)},
    {**_REF, "shoulderR": 1.62, "elbowR": 0.02, "outR": 0.1, "torso": (-0.06, 0.0, 0.22), "hipL": (0.2, 0.05, None), "kneeL": -0.2},
    {**_REF, "shoulderR": 1.55, "elbowR": 0.05, "outR": 0.1, "torso": (-0.05, 0.0, 0.2), "hipL": (0.2, 0.05, None), "kneeL": -0.2},
])
REF_WHISTLE = fb.keyed([
    _REF,
    {**_REF, "shoulderR": 0.75, "elbowR": 1.7, "outR": 0.2, "torso": -0.03},
    {**_REF, "shoulderR": (1.15, None, 0.45), "elbowR": 2.25, "outR": 0.2, "torso": 0.07, "head": 0.05},
    {**_REF, "shoulderR": (1.12, None, 0.45), "elbowR": 2.25, "outR": 0.2, "torso": -0.03, "head": -0.05},
])
REF_CARD = fb.keyed([
    _REF,
    {**_REF, "shoulderR": -0.1, "elbowR": 1.5, "outR": 0.1, "head": -0.3},
    {**_REF, "shoulderR": 1.7, "elbowR": 1.3, "outR": 0.15},
    {**_REF, "shoulderR": 3.05, "elbowR": 0.03, "outR": 0.1, "torso": 0.08},
    {**_REF, "shoulderR": 2.98, "elbowR": 0.08, "outR": 0.1, "torso": 0.05},
])

# Up off the ground, each from how the falls and dives leave him: pushed up with the hands, a foot
# drawn in under him, and away. The first pose is the one he lies in.
_AWAY = {"hipL": 0.5, "kneeL": -0.75, "hipR": -0.25, "kneeR": -0.55, "torso": -0.28, "shoulderL": -0.4, "shoulderR": 0.4,
         "elbowL": 1.0, "elbowR": 1.0}
UP_FRONT = fb.keyed([
    {"pelvis": -1.55, "hipL": 0.0, "kneeL": -0.8, "hipR": 0.0, "kneeR": -0.3, "head": 0.7, "shoulderL": 2.5, "shoulderR": 2.7,
     "elbowL": 1.5, "elbowR": 1.2, "outL": 0.5, "outR": 0.5},
    {"pelvis": -1.35, "hipL": 0.2, "kneeL": -0.5, "hipR": 0.05, "kneeR": -0.3, "torso": 0.15, "head": 0.6, "shoulderL": 1.0,
     "shoulderR": 1.0, "elbowL": 1.3, "elbowR": 1.3, "outL": 0.3, "outR": 0.3},
    {"pelvis": -1.1, "hipL": 1.2, "kneeL": -1.8, "hipR": 0.1, "kneeR": -0.7, "torso": 0.05, "head": 0.6, "shoulderL": 1.35,
     "shoulderR": 1.35, "elbowL": 0.15, "elbowR": 0.15},
    {"pelvis": -0.75, "hipL": 1.75, "kneeL": -2.0, "hipR": 0.25, "kneeR": -1.25, "torso": -0.35, "head": 0.6, "shoulderL": 1.2,
     "shoulderR": 1.3, "elbowL": 0.2, "elbowR": 0.1},
    {"pelvis": -0.3, "hipL": 1.35, "kneeL": -1.55, "hipR": -0.05, "kneeR": -1.0, "torso": -0.5, "head": 0.4, "shoulderL": 0.3,
     "shoulderR": 0.7, "elbowL": 0.7, "elbowR": 0.6},
    _AWAY,
])
UP_BACK = fb.keyed([
    {"pelvis": 1.5, "hipL": 0.6, "kneeL": -0.9, "hipR": 0.3, "kneeR": -0.5, "shoulderL": -0.4, "shoulderR": -0.4, "elbowL": 1.0,
     "elbowR": 1.0, "outL": 0.7, "outR": 0.7},
    {"pelvis": 1.25, "hipL": 1.2, "kneeL": -1.5, "hipR": 0.9, "kneeR": -1.2, "torso": -0.7, "head": -0.3, "shoulderL": -0.7,
     "shoulderR": -0.7, "elbowL": 0.3, "elbowR": 0.3, "outL": 0.4, "outR": 0.4},
    {"pelvis": 0.75, "hipL": 1.9, "kneeL": -2.2, "hipR": 1.6, "kneeR": -2.2, "torso": -0.8, "head": 0.1, "shoulderL": -0.6,
     "shoulderR": -0.8, "elbowL": 0.1, "elbowR": 0.1, "outL": 0.3, "outR": 0.3},
    {"pelvis": -0.05, "hipL": 1.75, "kneeL": -2.2, "hipR": 1.5, "kneeR": -2.2, "torso": -0.65, "head": 0.4, "shoulderL": 0.9,
     "shoulderR": 0.7, "elbowL": 0.4, "elbowR": 0.4, "outL": 0.3, "outR": 0.3},
    {"pelvis": -0.15, "hipL": 1.1, "kneeL": -1.35, "hipR": 0.6, "kneeR": -1.2, "torso": -0.45, "head": 0.4, "shoulderL": 0.4,
     "shoulderR": 0.4, "elbowL": 0.7, "elbowR": 0.7},
    _AWAY,
])


def up_side(s):
    """From a keeper's dive to his left (-1) or right (+1): over his knees onto his feet."""
    under, over = ("L", "R") if s < 0 else ("R", "L")  # the leg he lies on, and the other
    arms = {"shoulderL": 1.1, "shoulderR": 1.1, "elbowL": 1.5, "elbowR": 1.5, "outL": 0.05, "outR": 0.05}
    turn = 0.6 * s
    return fb.keyed([
        {**arms, "pelvis": (None, 1.55 * s, turn), "kneeL": -1.2, "kneeR": -0.8, "hipL": 0.7, "hipR": 0.5, "shoulderL": 1.3,
         "shoulderR": 1.3, "elbowL": 1.8, "elbowR": 1.8},
        {**arms, "pelvis": (-0.25, 1.2 * s, turn * 0.9), "hipL": 1.1, "hipR": 1.1, "kneeL": -1.7, "kneeR": -1.7, "torso": (-0.2, -0.35 * s, None)},
        {**arms, "pelvis": (-0.35, 0.45 * s, turn * 0.6), "hip" + under: 0.45, "knee" + under: -2.0, "hip" + over: 1.5, "knee" + over: -1.9,
         "torso": (-0.3, -0.25 * s, None), "head": 0.3},
        {**arms, "pelvis": (-0.2, 0.05 * s, turn * 0.3), "hip" + under: 0.1, "knee" + under: -1.45, "hip" + over: 1.45, "knee" + over: -1.6,
         "torso": -0.4, "head": 0.35},
        {**arms, "hip" + under: 0.1, "knee" + under: -0.8, "hip" + over: 0.75, "knee" + over: -1.0, "torso": -0.35, "head": 0.3},
        {**arms, "hipL": 0.2, "kneeL": -0.35, "hipR": 0.2, "kneeR": -0.35, "torso": -0.12},
    ])


_UP = [0, 4, 9, 14, 19, 24]
# name: pose, frames, start tick of each, as ANIMS
EXTRA = {
    "up_front": (UP_FRONT, 6, _UP),
    "up_back": (UP_BACK, 6, _UP),
    "up_left": (up_side(-1), 6, _UP),
    "up_right": (up_side(1), 6, _UP),
    "ref_point": (REF_POINT, 4, [0, 5, 10, 16]),
    "ref_whistle": (REF_WHISTLE, 4, [0, 4, 9, 16]),
    "ref_card": (REF_CARD, 5, [0, 7, 13, 19, 26]),
}
RUNS = {"aeropla": wings, "victrun": fists}  # a cycle to their ANIMS length
SCRIPTED = {n: v for n, v in {**fb.ANIMS, **EXTRA}.items() if n not in CYCLES and n != "run" and n not in RUNS}
# ticks a joint is behind the hips and legs: the arms are thrown by the body, not with it
BEHIND = {"torso": 0.4, "head": 1.0, "shoulderL": 0.8, "shoulderR": 0.8, "elbowL": 1.7, "elbowR": 1.7}


def glide(times, values, t):
    """The value at `t` on a smooth curve through `values` at `times` that never overshoots them
    (a monotone cubic): it eases in and out where the motion turns and flows on where it doesn't."""
    if t <= times[0] or len(times) == 1:
        return values[0]
    if t >= times[-1]:
        return values[-1]
    h = np.diff(times)
    d = np.diff(values) / h
    k = int(np.searchsorted(times, t, side="right")) - 1

    def slope(i):
        if i == 0 or i == len(d) or d[i - 1] * d[i] <= 0.0:
            return 0.0
        w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
        return (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    s = (t - times[k]) / h[k]
    return ((2 * s ** 3 - 3 * s * s + 1) * values[k] + (s ** 3 - 2 * s * s + s) * h[k] * slope(k)
            + (3 * s * s - 2 * s ** 3) * values[k + 1] + (s ** 3 - s * s) * h[k] * slope(k + 1))


def rest(j):
    for name, o in j.items():
        if name != "root":
            o.rotation_euler = (0.0, 0.0, 0.0)
    j["pelvis"].location = (0.0, 0.0, PELVIS)


def lowest():
    bpy.context.view_layer.update()
    low = math.inf
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            if o.name not in _VERTS:
                _VERTS[o.name] = np.array([v.co[:] for v in o.data.vertices])
            m = o.matrix_world
            low = min(low, float((_VERTS[o.name] @ np.array(m[2][:3])).min()) + m[2][3])
    return low


_VERTS = {}


def scripted(j, name):
    """[pose at each tick]: a pose is joint -> rotation, "pelvis at" -> place."""
    pose, frames, ticks = SCRIPTED[name]
    times = np.array([0.0] + [float(t) for t in ticks[1:frames]])
    keys, lifts = [], []
    for f in range(frames):
        rest(j)
        lifts.append(pose(j, f, frames) or 0.0)
        keys.append({n: tuple(o.rotation_euler) for n, o in j.items()})
    for f in range(1, frames):  # a turn right round goes on to where it began, not all the way back
        was, now = keys[f - 1]["pelvis"], keys[f]["pelvis"]
        keys[f]["pelvis"] = tuple(b + math.tau * round((a - b) / math.tau) for a, b in zip(was, now))
    end = math.ceil(times[-1] + (times[-1] - times[-2] if frames > 1 else 4))
    out = []
    for tick in range(end + 1):
        rest(j)
        for n, o in j.items():
            t = max(0.0, tick - BEHIND.get(n, 0.0))
            o.rotation_euler = [glide(times, np.array([k[n][a] for k in keys]), t) for a in range(3)]
        # down (or up) until the lowest point touches the ground, then up for a jump
        j["pelvis"].location.z += glide(times, np.array(lifts), tick) - lowest()
        out.append(snapshot(j))
    return out


def snapshot(j):
    return {**{n: tuple(o.rotation_euler) for n, o in j.items()}, "pelvis at": tuple(j["pelvis"].location)}


def poses(j, name):
    if name in SCRIPTED:
        return scripted(j, name)
    if name in RUNS:
        _, frames, ticks = fb.ANIMS[name]
        cycle, length = RUNS[name], ticks[frames - 1] + ticks[frames - 1] - ticks[frames - 2]
    else:
        cycle, length = CYCLES[name]
    out = []
    for tick in range(length + 1):
        rest(j)
        cycle(j, tick / length)
        out.append(snapshot(j))
    return out


def parts(path):
    """The .glb Blender wrote at `path`, taken apart: its asset, the joints (their nodes, parents
    first), where each is at rest, and each part's surfaces: (joint, slot, vertices, normals, faces)."""
    with open(path, "rb") as f:
        raw = f.read()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + size])
    data = raw[20 + size + 8:]
    nodes = doc["nodes"]

    def rows(i):
        a = doc["accessors"][i]
        kind = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC3": 3}[a["type"]]
        at = doc["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(data, kind, a["count"] * wide, at).reshape(-1, wide)

    joints, places, surfaces = [], {}, []

    def walk(i, parent, at):
        n = nodes[i]
        assert "rotation" not in n and "scale" not in n and "matrix" not in n, "%s isn't at rest" % n["name"]
        at = at + np.array(n.get("translation", (0.0, 0.0, 0.0)))
        if "mesh" not in n:
            joints.append({"name": n["name"], "parent": parent, "translation": n.get("translation", [0.0, 0.0, 0.0])})
            parent = n["name"]
            places[parent] = at
        else:
            for p in doc["meshes"][n["mesh"]]["primitives"]:
                name = doc["materials"][p["material"]]["name"]
                surfaces.append((parent, 0 if name == "striped" else fb.SLOTS[name], rows(p["attributes"]["POSITION"]) + at - places[parent],
                                 rows(p["attributes"]["NORMAL"]), rows(p["indices"])[:, 0]))
        for c in n.get("children", []):
            walk(c, parent, at)

    for i in doc["scenes"][0]["nodes"]:
        walk(i, None, np.zeros(3))
    return doc["asset"], joints, places, surfaces


def write(path, moves):
    """Writes the .glb at `path` again: its parts as one mesh on a skeleton, each all its own joint's, and
    `moves` (name -> poses(), a tick apart) as its animations. Not with Blender's exporter: it gives
    an animation the last pose of the one before as its first, and it's slow."""
    asset, joints, places, surfaces = parts(path)
    nodes = {n["name"]: i for i, n in enumerate(joints)}
    data = bytearray()
    doc = {"asset": asset, "scene": 0, "bufferViews": [], "accessors": [], "buffers": [{}],
           "materials": [{"name": "kit"}], "nodes": [{"name": n["name"], "translation": n["translation"]} for n in joints]}
    for n in joints:
        if n["parent"]:
            doc["nodes"][nodes[n["parent"]]].setdefault("children", []).append(nodes[n["name"]])

    def accessor(rows, kind, dtype="<f4", **more):
        a = np.array(rows, dtype=dtype)
        data.extend(b"\0" * (-len(data) % 4))
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes})
        data.extend(a.tobytes())
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1,
                                 "componentType": {"<f4": 5126, "<u2": 5123, "<u4": 5125}[dtype],
                                 "count": len(rows), "type": kind, **more})
        return len(doc["accessors"]) - 1

    verts = np.concatenate([v + places[joint] for joint, _, v, _, _ in surfaces]).astype("<f4")
    firsts = np.cumsum([0] + [len(s[2]) for s in surfaces])
    doc["meshes"] = [{"name": "footballer", "primitives": [{"material": 0,
        "attributes": {
            "POSITION": accessor(verts, "VEC3", min=verts.min(axis=0).tolist(), max=verts.max(axis=0).tolist()),
            "NORMAL": accessor(np.concatenate([s[3] for s in surfaces]), "VEC3"),
            "TEXCOORD_0": accessor(np.concatenate([[(slot, x) for x in v[:, 0]] for _, slot, v, _, _ in surfaces]), "VEC2"),
            "JOINTS_0": accessor(np.concatenate([[(nodes[joint], 0, 0, 0)] * len(v) for joint, _, v, _, _ in surfaces]), "VEC4", "<u2"),
            "WEIGHTS_0": accessor([(1.0, 0.0, 0.0, 0.0)] * len(verts), "VEC4")},
        "indices": accessor(np.concatenate([s[4] + first for s, first in zip(surfaces, firsts)]), "SCALAR", "<u4")}]}]
    binds = [[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, *(-places[n["name"]]), 1] for n in joints]  # column by column
    doc["skins"] = [{"name": "body", "joints": list(range(len(joints))), "inverseBindMatrices": accessor(binds, "MAT4")}]
    doc["nodes"].append({"name": "footballer", "mesh": 0, "skin": 0})
    doc["scenes"] = [{"nodes": [nodes[n["name"]] for n in joints if not n["parent"]] + [len(joints)]}]

    doc["animations"] = []
    for name, poses_ in moves.items():
        end = (len(poses_) - 1) / FPS
        times = accessor([i / FPS for i in range(len(poses_))], "SCALAR", min=[0.0], max=[end])
        samplers, channels = [], []

        def track(joint, path_, rows, kind):
            samplers.append({"input": times, "output": accessor(rows, kind), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": nodes[joint], "path": path_}})

        for n in poses_[0]:
            if n == "pelvis at":  # Blender's z up to glTF's y up, as the exporter has the body
                track("pelvis", "translation", [(p[n][0], p[n][2], -p[n][1]) for p in poses_], "VEC3")
            elif n != "root":
                rows, last = [], None
                for p in poses_:
                    q = Euler(p[n]).to_quaternion()
                    if last and q.dot(last) < 0.0:
                        q.negate()
                    last = q
                    rows.append((q.x, q.z, -q.y, q.w))
                track(n, "rotation", rows, "VEC4")
        doc["animations"].append({"name": name, "samplers": samplers, "channels": channels})
    doc["buffers"][0]["byteLength"] = len(data)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    data += b"\0" * (-len(data) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(data), b"BIN\0") + data)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = args[0] if args else "/tmp/footballer.glb"
    wanted = args[1:] or list(CYCLES) + list(RUNS) + list(SCRIPTED)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    j = figure()
    moves = {name: poses(j, name) for name in wanted}
    rest(j)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=False, export_apply=True)
    write(out, moves)


if __name__ == "__main__":  # tools can import the poses
    main()
