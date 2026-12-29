extends AudioStreamPlayer
## 按脚下材质合成的脚步声。每一步由脚跟和前掌两次触地组成，每种地面预先生成四个变体。

const RATE := 22050
const VARIANTS := 4
## 时长、鞋底共振频率与强度、噪声低通系数、噪声强度、衰减、碎响（落叶、砂粒）、音量补偿 dB
const VOICES := {
	&"wood": {"len": 0.24, "hz": 104.0, "body": 0.62, "lp": 0.16, "noise": 0.62, "decay": 27.0, "grit": 0.0, "db": 0.0},
	&"tile": {"len": 0.17, "hz": 168.0, "body": 0.26, "lp": 0.52, "noise": 0.60, "decay": 52.0, "grit": 0.05, "db": -1.5},
	&"carpet": {"len": 0.20, "hz": 68.0, "body": 0.40, "lp": 0.06, "noise": 0.95, "decay": 30.0, "grit": 0.0, "db": -6.0},
	&"concrete": {"len": 0.19, "hz": 126.0, "body": 0.20, "lp": 0.34, "noise": 0.66, "decay": 40.0, "grit": 0.16, "db": -2.0},
	&"grass": {"len": 0.32, "hz": 58.0, "body": 0.20, "lp": 0.20, "noise": 0.42, "decay": 17.0, "grit": 0.42, "db": -4.0},
}

var _voices := {}
var _last := -1


func _ready() -> void:
	for id: StringName in VOICES:
		var takes := []
		for i in VARIANTS:
			takes.append(_render(VOICES[id], hash(id) + i))
		_voices[id] = takes


## 与 HeroHouse._floors_ceiling()、Suburb 的步道和车道使用同一组边界。
static func surface_at(p: Vector3) -> StringName:
	if p.y < -1.98: return &"wood" if p.z<7.30 else &"tile"
	if p.y > 2.9:
		if p.z>4.12 and p.z<8.14 and (p.x>2.35 if Game.reconstruction else p.x< -2.36): return &"tile"
		if (p.z>8.14 and p.x<1.02) or (p.x>1.02 and p.z<4.12): return &"carpet"
		return &"wood"
	if Game.reconstruction:
		if p.x> -1.566 and p.x<.59 and p.z>8. and p.z<12.085:
			return &"wood" if p.z>9.53 and p.z<10.28 else &"tile"
		if p.x> -8.66 and p.x< -7. and p.z> -2.32 and p.z<14.45: return &"concrete"
		if absf(p.x)<6.72 and p.z< -1.9 and p.z> -8.64:
			return &"tile" if p.z> -2.96 and p.x> -2.44 and p.x<.3 else &"concrete"
	if p.z>7.90 and p.z<13.90 and p.x<.74 and p.x> -6.90: return &"concrete"
	if p.z>=7.9 and p.z<13.90 and p.x>.74 and p.x<6.87:
		if Game.reconstruction: return &"wood"
		return &"wood" if p.x>=3.55 and p.z<12.49 else &"tile"
	if absf(p.x) < 6.9 and p.z > -1.9 and p.z < 7.9:
		if p.x < 1.0 and p.z < 3.0:
			return &"tile"
		if p.x > 2.52:
			if p.z > 3.54:
				if Game.reconstruction: return &"carpet" if Rect2(4.02,5.29,2.07,1.38).has_point(Vector2(p.x,p.z)) else &"wood"
				return &"carpet"
			if p.z > 1.54: return &"tile"
		if Rect2(-5.8, 4.4, 2.6, 2.0).has_point(Vector2(p.x, p.z)):
			return &"carpet"
		return &"wood"
	if p.y > 0.08:
		return &"concrete"    # 门廊和台阶
	var walkway := absf(p.x - 1.95) < .73 and p.z < 21.6 and p.z > 13.9
	var driveway := p.x > -6.9 and p.x < .65 and p.z > 14.0
	if walkway or driveway or absf(p.z - 22.25) < 0.78 or absf(p.z - 28.0) < 3.7:
		return &"concrete"
	return &"grass"


func step(at: Vector3, level_db: float) -> void:
	var id := surface_at(at)
	var pick := randi() % VARIANTS
	if pick == _last: pick = (pick + 1) % VARIANTS
	_last = pick
	stream = _voices[id][pick]
	pitch_scale = randf_range(0.93, 1.07)
	volume_db = level_db + VOICES[id].db + randf_range(-1.2, 0.8)
	play()


func _render(v: Dictionary, seed_: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var n := int(RATE * float(v.len))
	var mix := PackedFloat32Array()
	mix.resize(n)
	var hz: float = v.hz * rng.randf_range(0.92, 1.09)
	var toe := rng.randf_range(0.050, 0.072)
	var toe_gain := rng.randf_range(0.42, 0.62)
	var low := 0.0
	var crackle := 0.0
	var peak := 0.001
	for i in n:
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), v.lp)
		# 干叶和砂粒是稀疏的短脉冲，不是连续的嘶声。
		if rng.randf() < 0.012: crackle = rng.randf_range(0.4, 1.0)
		crackle *= 0.94
		var s := 0.0
		for hit in [[0.0, 1.0, 1.0], [toe, toe_gain, 1.22]]:
			var dt: float = t - hit[0]
			if dt < 0.0: continue
			var env: float = hit[1] * exp(-dt * v.decay) * (1.0 - exp(-dt * 900.0))
			s += env * (v.body * sin(TAU * hz * hit[2] * dt) + v.noise * low / sqrt(v.lp))
		s += v.grit * crackle * rng.randf_range(-1.0, 1.0) * sin(PI * t / v.len)
		s *= smoothstep(0.0, 0.02, v.len - t)
		mix[i] = s
		peak = maxf(peak, absf(s))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(mix[i] / peak * 23000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
