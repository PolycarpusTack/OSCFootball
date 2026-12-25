# 3D models

`footballer.glb`: the 3D edition's footballer (`scripts/puppet.gd`). Ours, made by
`tools/blender/footballer_gltf.py`: its own rounder body on the joints of
`tools/blender/footballer.py` (the figure the Rendered sprites are rendered from), whose poses it
plays in a smooth curve, and a run, jog and walk worked out from the feet. No third-party models
or animation data are in it.

    blender -b -P tools/blender/footballer_gltf.py -- game/assets/models/footballer.glb

or without Blender, with its Python module (`pip install bpy numpy`):

    python tools/blender/footballer_gltf.py -- game/assets/models/footballer.glb

Rigid parts on empties, no armature. Each surface's material is named after its kit slot; the game
colours them (`scripts/kit3d.gdshader`).
