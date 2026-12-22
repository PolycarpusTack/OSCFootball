"""The footballer of footballer.py as a 3D model for the game's 3D edition: one .glb with an
animation for each of its poses (ANIMS), on the spot, facing +Y in Blender (-Z in Godot).

    blender -b -P tools/blender/footballer_gltf.py -- <out.glb> [anim ...]   (default: all of ANIMS)

footballer.py's rigid parts, joined into one mesh on an armature with a bone per joint, so the
game draws a player in one go. The poses are still made on footballer.py's empties and copied to
the bones: the pelvis's height and every joint's rotation. The mesh has one material; its UVs
aren't a picture but say what each vertex is, for scripts/kit3d.gdshader: U the kit slot
(fb.SLOTS, 0 the striped shirt), V metres across its part, for the stripes. A pose's frame i is
keyed at its start tick (frame 0 at 0), 30 ticks a second, and one more key ends it one step
after the last: the first pose again for a loop (LOOPS), else the last held.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import footballer as fb  # noqa: E402  (the figure, its poses and ANIMS; doesn't render on import)

LOOPS = {"run", "jog", "walk", "sprint", "xstandd"}
FPS = 60  # the export's samples: two a tick, as the line moves start poses between ticks
PER_TICK = FPS / 30  # frames in one of the game's ticks
FLIGHT = 0.06  # metres: how high the sprint carries him between steps


def sprint(j, i, n):
    """The 3D edition's run (Puppet plays it for "run"): a longer stride than the sprites' run,
    and off the ground between steps, as a sprinter at the game's 9 m/s. Each leg lands at the
    top of its swing (phase pi/2 for the left, 3pi/2 for the right), so the flight is just before."""
    phase = i / n * math.tau
    fb._stride(j, phase, swing=1.2, fold=2.3, lean=0.4, arms=1.15, elbow=1.6)
    return FLIGHT * max(0.0, math.cos(2.0 * (phase - math.pi / 2.0) + 0.6)) ** 3


# only in the model: the sprites keep footballer.py's
EXTRA = {"sprint": (sprint, 12, [1, 4, 6, 8, 11, 14, 16, 19, 21, 23, 26, 29])}
POSES = {**fb.ANIMS, **EXTRA}


def make_armature(j):
    """A bone for each joint, at rest where the empty is and along +Y: its axes are then the
    world's, as an empty's are, so an empty's rotation is its bone's."""
    arm = bpy.data.objects.new("body", bpy.data.armatures.new("body"))
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.context.view_layer.update()
    bpy.ops.object.mode_set(mode="EDIT")
    bones = {}
    for name in joints(j):  # parents come before their children
        o = joints(j)[name]
        bone = arm.data.edit_bones.new(name)
        bone.head = o.matrix_world.translation
        bone.tail = bone.head + Vector((0.0, 0.05, 0.0))
        bone.parent = bones.get(o.parent.name if o.parent else "")
        bones[name] = bone
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in arm.pose.bones:
        bone.rotation_mode = "XYZ"
    return arm


def joints(j):
    """The empties: build()'s joints without the boots (parts it hands back for the kicks), and the
    neck, which no pose moves."""
    out = {name: o for name, o in j.items() if o.type == "EMPTY"}
    neck = j["head"].parent
    return {"root": out.pop("root"), "pelvis": out.pop("pelvis"), "torso": out.pop("torso"), "neck": neck, **out}


def join_parts(arm):
    """The parts (at rest) as one mesh on `arm`, each all its own joint's, its slot and stripe in the UVs."""
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        name = o.data.materials[0].name
        slot = 0 if name == "striped" else fb.SLOTS[name]
        uv = (o.data.uv_layers.active or o.data.uv_layers.new()).data
        for loop in o.data.loops:
            uv[loop.index].uv = (slot, 1.0 - o.data.vertices[loop.vertex_index].co.x)  # glTF's V is 1 - Blender's
        o.data.uv_layers.active.name = "UVMap"
        o.vertex_groups.new(name=o.parent.name).add(range(len(o.data.vertices)), 1.0, "REPLACE")
        at = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = at
        o.data.materials.clear()
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    body = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    body.name = body.data.name = "footballer"
    body.data.materials.append(bpy.data.materials.new("kit"))
    body.parent = arm
    body.modifiers.new("body", "ARMATURE").object = arm
    return body


def key_pose(j, arm, frame):
    for name, o in joints(j).items():
        bone = arm.pose.bones[name]
        bone.rotation_euler = o.rotation_euler
        bone.keyframe_insert("rotation_euler", frame=frame)
        if name == "pelvis":
            bone.location = (0.0, 0.0, o.location.z - arm.data.bones[name].head_local.z)
            bone.keyframe_insert("location", frame=frame)


def bake(j, arm, anim):
    """`anim` as an NLA track of that name, which the exporter makes a glTF animation."""
    pose, frames, ticks = POSES[anim]
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions.new(anim)
    starts = [0] + list(ticks[1:frames])
    end = ticks[frames - 1] + (ticks[frames - 1] - ticks[frames - 2] if frames > 1 else 4)
    for f in range(frames):
        fb._rest(j)
        fb._ground(j, pose(j, f, frames) or 0.0)
        key_pose(j, arm, starts[f] * PER_TICK)
    fb._rest(j)
    fb._ground(j, pose(j, 0 if anim in LOOPS else frames - 1, frames) or 0.0)
    key_pose(j, arm, end * PER_TICK)
    for bag in arm.animation_data.action.layers[0].strips[0].channelbags:  # Blender 4.4's actions and on
        for fc in bag.fcurves:
            for k in fc.keyframe_points:
                k.interpolation = "LINEAR"
    track = arm.animation_data.nla_tracks.new()
    track.name = anim
    track.strips.new(anim, 0, arm.animation_data.action)
    arm.animation_data.action = None


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = args[0] if args else "/tmp/footballer.glb"
    wanted = args[1:] or list(POSES)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    j = fb.build()
    fb._rest(j)
    arm = make_armature(j)
    for anim in wanted:
        bake(j, arm, anim)
    fb._rest(j)
    bpy.context.view_layer.update()
    body = join_parts(arm)
    for o in list(bpy.context.scene.objects):
        if o not in (arm, body):
            bpy.data.objects.remove(o)
    for bone in arm.pose.bones:  # at rest
        bone.rotation_euler = bone.location = (0.0, 0.0, 0.0)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True,
                              export_optimize_animation_size=False)  # every joint in every animation


if __name__ == "__main__":  # tools can import the poses
    main()
