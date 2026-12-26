# 3D models

`footballer.glb`: the 3D edition's footballer (`scripts/puppet.gd`). Ours, made by
`tools/blender/footballer_gltf.py`: its own rounder body on the joints of
`tools/blender/footballer.py` (the figure the Rendered sprites are rendered from), whose poses it
plays in a smooth curve, and a run, jog and walk worked out from the feet. No third-party models
or animation data are in it.

    blender -b -P tools/blender/footballer_gltf.py -- game/assets/models/footballer.glb

or without Blender, with its Python module (`pip install bpy numpy`):

    python tools/blender/footballer_gltf.py -- game/assets/models/footballer.glb

One mesh on a skeleton, a bone for each joint; one animation for each pose, a key 30 times a second.
There's one material: the UVs say which kit slot each vertex is and how far across the shirt, and
the game colours them (`scripts/kit3d.gdshader`). Import it with `animation/remove_immutable_tracks`
off, or a joint that stays still in an animation keeps the pose of the one before.
