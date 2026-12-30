extends RefCounted
## Baked bilinear height for per-frame shadow, failsafe,
## and orb reads (round 148, relocated game-side round
## 169 when heightmap synced byte-identical to the
## catalog, which carries no fast grid). Analytic
## height_at stays the gameplay truth; this 121x121 grid
## is rebuilt only when pads or shaping change, keyed
## exactly as the round 148 in-addon cache was.

static var _grid := PackedFloat32Array()
static var _grid_n := 0
static var _grid_key := ""

static func height_at_fast(terrain: RefCounted,
		x: float, z: float) -> float:
	var key: String = str(terrain.get_instance_id()) + ":" \
		+ str(terrain.seed_value) + ":" + terrain.biome \
		+ ":" + str(terrain.size) + ":" \
		+ str(terrain._pads.size()) + ":" \
		+ str(hash(terrain._pads)) + ":" \
		+ str(terrain.amp) + ":" + str(terrain.ridge) \
		+ ":" + str(terrain.valley) + ":" \
		+ str(terrain.warp) + ":" \
		+ str(terrain.steepness)
	if _grid_n == 0 or key != _grid_key:
		_grid_key = key
		_grid_n = 121
		_grid.resize(_grid_n * _grid_n)
		for iz in _grid_n:
			for ix in _grid_n:
				var gx: float = -terrain.size * 0.5 \
					+ terrain.size * float(ix) \
					/ float(_grid_n - 1)
				var gz: float = -terrain.size * 0.5 \
					+ terrain.size * float(iz) \
					/ float(_grid_n - 1)
				_grid[iz * _grid_n + ix] = \
					terrain.height_at(gx, gz)
	var fx: float = clampf((x + terrain.size * 0.5) \
		/ terrain.size, 0.0, 1.0) * float(_grid_n - 1)
	var fz: float = clampf((z + terrain.size * 0.5) \
		/ terrain.size, 0.0, 1.0) * float(_grid_n - 1)
	var ix0 := mini(int(floor(fx)), _grid_n - 2)
	var iz0 := mini(int(floor(fz)), _grid_n - 2)
	var tx := fx - float(ix0)
	var tz := fz - float(iz0)
	var a := _grid[iz0 * _grid_n + ix0]
	var b := _grid[iz0 * _grid_n + ix0 + 1]
	var c := _grid[(iz0 + 1) * _grid_n + ix0]
	var d := _grid[(iz0 + 1) * _grid_n + ix0 + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)
