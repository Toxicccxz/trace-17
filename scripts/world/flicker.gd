extends Light3D
## 灯光闪烁：tv = 电视雪花的不规则明暗；fluorescent = 老旧日光灯偶尔闪一下

var mode := "tv"
var lens: StandardMaterial3D    # 灯罩自发光，随灯光一起明暗
var _t := 0.0
var _base := -1.0
var _next := 3.0
var _burst := 0.0
var _lens_base := 0.0


func _process(delta: float) -> void:
	if _base < 0.0:
		_base = light_energy
		if lens: _lens_base = lens.emission_energy_multiplier
	_t += delta
	if mode == "tv":
		light_energy = _base * (0.7 + 0.3 * sin(_t * 23.0) * sin(_t * 7.3) + randf_range(-0.12, 0.12))
	else:
		if _t > _next:
			_burst = randf_range(0.15, 0.45)
			_next = _t + randf_range(4.0, 11.0)
		if _burst > 0.0:
			_burst -= delta
			light_energy = _base * (0.15 if randf() < 0.5 else 1.0)
		else:
			light_energy = _base
		if lens: lens.emission_energy_multiplier = _lens_base * light_energy / _base
