extends RefCounted
## Neutralise the average colour of a scan so a material can be specified by
## the paint, timber or concrete tone it should show in the picture.
const MEAN := {
	"brushed_concrete_03":Color(.424,.361,.310), "wood_table_001":Color(.251,.094,.035),
	"weathered_plank_siding":Color(.302,.235,.188), "romantic_veneer":Color(.816,.749,.647)}


static func aged(id: String, size: float, target: Color, o := {}) -> ShaderMaterial:
	var want := target.srgb_to_linear()
	var mean: Color = (MEAN[id] as Color).srgb_to_linear()
	var ratio := Color(want.r/mean.r,want.g/mean.g,want.b/mean.b).linear_to_srgb()
	return Mats.aged(id,size,ratio,o)
