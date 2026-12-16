extends RefCounted
## Biome texture assignment truth: strict resolver over
## biome_surfaces tables. No silent fallback: unknown biome or
## missing table key returns ok=false with the missing keys
## named, instead of ground/brick/meadow quietly substituting.
##
## Call site: build_act texture warm list and ground material,
##   var resolved = BiomeTextureTruth.resolve(_biome)
##   if not resolved.ok: push_error(resolved.missing)

const BiomeSurfaces := preload("res://game/biome_surfaces.gd")
const ActBiomes := preload("res://game/act_biomes.gd")
const Textures := preload("res://addons/skins/textures.gd")

const TABLES := ["GROUND_KIND", "ZONE_GROUND_KIND",
	"STRUCTURE_MIX", "STRUCTURE_SURFACE", "SCATTER"]

static func resolve(biome: String) -> Dictionary:
	var missing: Array = []
	if not BiomeSurfaces.GROUND_KIND.has(biome):
		missing.append("GROUND_KIND." + biome)
	if not BiomeSurfaces.ZONE_GROUND_KIND.has(biome):
		missing.append("ZONE_GROUND_KIND." + biome)
	if not BiomeSurfaces.STRUCTURE_MIX.has(biome):
		missing.append("STRUCTURE_MIX." + biome)
	if not BiomeSurfaces.STRUCTURE_SURFACE.has(biome):
		missing.append("STRUCTURE_SURFACE." + biome)
	if not BiomeSurfaces.SCATTER.has(biome):
		missing.append("SCATTER." + biome)
	if not missing.is_empty():
		return {"ok": false, "biome": biome, "missing": missing,
			"kinds": []}
	var kinds := BiomeSurfaces.kinds_for(biome)
	for kind in kinds:
		if kind not in Textures.KINDS:
			missing.append("texture_kind." + kind)
	return {"ok": missing.is_empty(), "biome": biome,
		"missing": missing, "kinds": kinds,
		"ground": BiomeSurfaces.ground_kind(biome),
		"zone_ground": BiomeSurfaces.zone_ground_kind(biome),
		"structure_primary": BiomeSurfaces.STRUCTURE_MIX[biome]["primary"],
		"structure_third": BiomeSurfaces.STRUCTURE_MIX[biome]["third"]}

## Resolve an act's biome (design + scaffold both must resolve).
static func resolve_act(act: int, endless: bool = false) -> Dictionary:
	var info := ActBiomes.act_info(0, act, endless)
	return {"design": resolve(str(info["biome"])),
		"scaffold": resolve(str(info["scaffold_biome"]))}

## Resolve from an explicit row, for swap controls in tests.
static func resolve_row(biome: String, ground: String,
		primary: String, third: String) -> Dictionary:
	return {"ok": ground in Textures.KINDS
		and primary in Textures.KINDS and third in Textures.KINDS,
		"biome": biome, "ground": ground,
		"kinds": [ground, primary, third]}
