# Slope plant

One-line install: preload `slope_plant.gd`.
Motors call `stick_vy(flat_velocity, floor_normal)`
for grounded vertical velocity so downhill faces
cannot porpoise a body airborne. Visuals call
`plant(floor_normal, yaw, grounded)` and apply the
returned basis/offset so feet read planted on steep
faces instead of half floating through the ground.
Terrain is never adjusted. Remove the preloads and
calls to uninstall.
