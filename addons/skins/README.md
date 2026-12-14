# Skins: procedural textures

`textures.gd` is the Hero3D procedural texture generator, vendored
whole: 17 greyscale kinds (grass, sand, snow, dirt, bark, leaf,
stone, cobble, plank, brick, block, cloth, fur, metal, ground,
thatch, scale), deterministic tileable value noise, normal maps for
structural kinds, and four quality tiers from 128px normal to 1024px
maximum.

```gdscript
const Textures := preload("res://addons/skins/textures.gd")

Textures.set_quality("maximum")   # hot-loads, never blocks demand
Textures.warm_async()             # generate behind the game
# each frame: Textures.poll_async()
var mat := Textures.material("grass", Color(0.42, 0.62, 0.34), 0.35)
```

Maximum demand returns the ultra stand-in until the maximum texture
is generated and disk-cached; the next world build picks maximum up.
Boot must never wait on texture generation.

Local change from the toolbox copy: disk cache lives under
`user://scavengers_gambit_textures/v1`. See `VENDORED.md`.
