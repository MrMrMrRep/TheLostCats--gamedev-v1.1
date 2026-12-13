@tool
class_name BuildPlot
extends Interactable
## A place in the camp to build on (Chapter D, Basecamp): the Satellite Desk
## itself, or a staked-out plot for a Signal Cot, an Antenna Mast, a Scavenger
## Bench, a Signal Lance or the Van Bay. E builds or upgrades it when there's
## the scrap (BasecampConfig) and the plot is inside the shield's reach; some
## tiers need the Desk upgraded first. In a breach (the shield down at night)
## raiders chew on it: at 0 HP a building drops a tier, the Desk loses the night.
## Lances shoot raiders in range at night. Art: assets/static/camp/.
## Origin = on the road, the middle of it.

signal built(plot: BuildPlot, tier: int)

const ART := "res://assets/static/camp/"
const NAMES := {&"cot": "Signal Cot", &"antenna": "Antenna Mast", &"bench": "Scavenger Bench",
	&"lance": "Signal Lance", &"vanbay": "Van Bay"}
const TIERS := {&"desk": 3, &"cot": 1, &"antenna": 3, &"bench": 2, &"lance": 2, &"vanbay": 1}
const WHAT := {&"desk": "the shield grows", &"cot": "a bed: someone can stay",
	&"antenna": "more shield, wider reach", &"bench": "more scrap from every pile",
	&"lance": "shoots raiders at night", &"vanbay": "the van radio joins the shield"}

@export var kind: StringName = &"cot":
	set(value):
		kind = value
		queue_redraw()
@export var tier := 0:
	set(value):
		tier = value
		queue_redraw()

var camp: Basecamp
var hp := 0.0
var _flash := 0.0
var _beam := 0.0
var _beam_to := Vector2.ZERO
var _cool := 0.0
var _t := 0.0
static var _tex := {}


func _ready() -> void:
	area_size = Vector2(maxf(_art_size().x * 0.6, 24.0), 40)
	super()
	if not Engine.is_editor_hint():
		hp = max_hp()


func display_name() -> String:
	if kind == &"desk":
		return BasecampConfig.current().desk_names[tier] if camp == null else camp.cfg.desk_names[tier]
	return NAMES.get(kind, String(kind))


func max_tier() -> int:
	return TIERS.get(kind, 1)


func max_hp() -> float:
	return (camp.cfg if camp else BasecampConfig.current()).building_hp


func standing() -> bool:
	return tier > 0 or kind == &"desk"


func half_width() -> float:
	return maxf(_art_size().x * 0.35, 8.0)


## What building tier `next` costs.
func cost(next: int) -> Dictionary:
	var c := camp.cfg if camp else BasecampConfig.current()
	match kind:
		&"desk":
			return c.desk_cost[next]
		&"cot":
			return c.cot_cost
		&"antenna":
			return c.antenna_cost[next - 1]
		&"bench":
			return c.bench_cost[next - 1]
		&"lance":
			return c.lance_cost[next - 1]
		&"vanbay":
			return c.van_bay_cost
	return {}


## The Desk tier building tier `next` needs.
func needs_desk(next: int) -> int:
	var c := camp.cfg if camp else BasecampConfig.current()
	match kind:
		&"antenna":
			return c.antenna_needs_desk[next - 1]
		&"lance":
			return c.lance_needs_desk
	return 0


## Why it can't be built right now ("" = it can).
func blocked() -> String:
	if camp == null or camp.phase == Basecamp.Phase.NONE:
		return "..."
	if tier >= max_tier():
		return "done"
	var next := tier + 1
	if kind != &"desk" and not camp.in_signal(global_position.x):
		return "outside the shield"
	if camp.desk_tier() < needs_desk(next):
		return "needs the " + camp.cfg.desk_names[needs_desk(next)]
	var short := camp.short_text(cost(next))
	if short != "":
		return "short " + short
	return ""


func can_interact(_member: BandMember) -> bool:
	return camp != null and camp.phase != Basecamp.Phase.NONE and tier < max_tier()


func set_highlighted(on: bool) -> void:
	super(on)
	if on and not Engine.is_editor_hint():
		_update_prompt()


func _update_prompt() -> void:
	if camp == null:
		return
	var next := tier + 1
	var verb := "build" if tier == 0 else "upgrade"
	if kind == &"desk":
		verb = "upgrade to"
	var what := camp.cfg.desk_names[next] if kind == &"desk" else display_name()
	var why := blocked()
	if why == "":
		set_prompt_text("E  %s %s · %s" % [verb, what, Basecamp.cost_text(cost(next))])
	else:
		set_prompt_text("%s%s: %s" % [what, ("" if tier == 0 or kind == &"desk" else " T%d" % next), why])


func interact(member: BandMember, _level: Node) -> void:
	var why := blocked()
	if why != "":
		say(why, 1.8)
		if why.begins_with("outside"):
			member.show_text("Grow the shield first", MemberAbility.HINT)
		return
	if not camp.pay(cost(tier + 1)):
		return
	tier += 1
	hp = max_hp()
	Audio.sfx(&"hack_success" if kind == &"desk" else &"gate_open")
	SignalBurst.spawn(get_parent(), global_position + Vector2(0, -20), 56.0, StaticPalette.GREEN)
	FloatText.spawn(get_parent(), global_position + Vector2(0, -_art_size().y - 8.0), "%s!" % display_name(), StaticPalette.GREEN)
	say(WHAT.get(kind, ""), 2.0)
	built.emit(self, tier)
	camp.on_built(self)
	_update_prompt()


## A raider's teeth (shield down).
func damage(amount: float) -> void:
	if not standing():
		return
	hp -= amount
	_flash = 0.12
	if hp > 0.0:
		return
	if kind == &"desk":
		hp = max_hp()
		camp.desk_fell()
		return
	tier -= 1
	hp = max_hp()
	Audio.sfx(&"break")
	FloatText.spawn(get_parent(), global_position + Vector2(0, -30), "wrecked!", StaticPalette.RED)
	camp.on_built(self)


## Dawn: patched up.
func repair() -> void:
	hp = max_hp()


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_beam = maxf(_beam - delta, 0.0)
	if _prompt.visible:
		_update_prompt()
	if kind == &"lance" and tier > 0 and camp and camp.phase == Basecamp.Phase.NIGHT:
		_shoot(delta)
	queue_redraw()


func _shoot(delta: float) -> void:
	_cool -= delta
	if _cool > 0.0:
		return
	var reach: float = camp.cfg.lance_range[tier - 1]
	var best: NightRaider = null
	var best_d := reach
	for r: NightRaider in camp.raiders:
		if is_instance_valid(r) and r.alive:
			var d := absf(r.global_position.x - global_position.x)
			if d < best_d:
				best = r
				best_d = d
	if best == null:
		return
	_cool = camp.cfg.lance_every[tier - 1]
	_beam = 0.1
	_beam_to = best.global_position + Vector2(0, -8)
	best.take_hit(camp.cfg.lance_damage, global_position, camp.cfg.lance_stun, &"lance")
	Audio.sfx(&"freq_zap")


func _texture() -> Texture2D:
	var n := ""
	match kind:
		&"desk":
			n = "desk%d" % tier
		&"antenna":
			n = "antenna%d" % maxi(tier, 1)
		_:
			n = String(kind)
	var path := ART + n + ".png"
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]


func _art_size() -> Vector2:
	var t := _texture()
	return t.get_size() if t else Vector2(24, 24)


func _draw() -> void:
	var tex := _texture()
	if tex == null:
		return
	var s := tex.get_size()
	var rect := Rect2(Vector2(-s.x / 2.0, -s.y + 2.0), s)
	if not standing():                      # staked out: posts, a line, a ghost of what goes here
		var ok := camp == null or camp.in_signal(global_position.x)
		var c := StaticPalette.CYAN if ok else StaticPalette.MAGENTA_DIM
		draw_texture_rect(tex, rect, false, Color(c, 0.16 + 0.05 * sin(_t * 2.0)))
		for x in [-s.x * 0.4, s.x * 0.4]:
			draw_rect(Rect2(x - 1, -7, 2, 7), StaticPalette.RUST)
			draw_rect(Rect2(x - 1, -7, 2, 1), StaticPalette.SALMON)
		var y := -1.0
		var x0 := -s.x * 0.4
		while x0 < s.x * 0.4:
			draw_line(Vector2(x0, y), Vector2(minf(x0 + 3, s.x * 0.4), y), Color(c, 0.6), 1.0)
			x0 += 6.0
		return
	var col := Color.WHITE
	if _flash > 0.0:
		col = Color(1.8, 1.4, 1.4)
	elif kind == &"lance" and tier >= 2 or kind == &"bench" and tier >= 2:
		col = Color(1.0, 1.08, 1.12)        # the upgraded one, brighter
	draw_texture_rect(tex, rect, false, col)
	if kind == &"antenna":                  # a beacon on top, like the pylons'
		var b := 0.5 + 0.5 * sin(_t * TAU / 2.2 + position.x)
		var top := Vector2(0, -s.y + 3.0)
		draw_rect(Rect2(top - Vector2(3, 3), Vector2(6, 6)), Color(StaticPalette.RED, 0.2 * b))
		draw_rect(Rect2(top - Vector2(1.5, 1.5), Vector2(3, 3)), Color(StaticPalette.RED, 0.4 + 0.6 * b))
	if kind == &"desk":                     # the Desk's beacon
		var k := 0.5 + 0.5 * sin(_t * TAU / 1.8)
		var p := Vector2(0, -s.y * 0.55)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(StaticPalette.CYAN, 0.25 + 0.6 * k))
	if hp < max_hp() and camp and camp.phase in [Basecamp.Phase.NIGHT, Basecamp.Phase.DAWN]:
		var w := 24.0
		draw_rect(Rect2(-w / 2.0, -s.y - 4.0, w, 2), StaticPalette.NIGHT)
		draw_rect(Rect2(-w / 2.0, -s.y - 4.0, w * hp / max_hp(), 2), StaticPalette.CORAL)
	if _beam > 0.0:
		var from := Vector2(s.x * 0.38 * signf(to_local(_beam_to).x), -s.y * 0.55)
		draw_line(from, to_local(_beam_to), StaticPalette.CYAN, 2.0)
		draw_line(from, to_local(_beam_to), StaticPalette.HOT, 1.0)
