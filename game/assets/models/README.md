# 3D models

`footballer.glb`: the 3D edition's footballer (`scripts/puppet.gd`). Ours, made by
`tools/blender/footballer_gltf.py` from the low-poly figure and poses in
`tools/blender/footballer.py` (the same figure the Rendered sprites are rendered from). No
third-party models or animation data are in it.

    blender -b -P tools/blender/footballer_gltf.py -- game/assets/models/footballer.glb

Needs Blender 4.4 or later. One mesh on a skeleton of 15 bones; one animation for each pose, plus
`sprint`, the 3D run. They're sampled at 60 frames a second, since some poses start between two of the
game's 30 ticks; import it at 60 (`animation/fps`). There's one material: the UVs say which kit slot
each vertex is, and the game colours them (`scripts/kit3d.gdshader`). Import it with
`animation/remove_immutable_tracks` off, or a joint that stays still in an animation keeps the pose
of the one before.
