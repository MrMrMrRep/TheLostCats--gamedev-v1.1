class_name QuestNpc
extends Interactable
## A Soundcheck NPC with a side quest (§7). `quest` picks the behaviour:
##   stagehand  "find 5 of my 6 flight cases"  -> +1 slot for Geoff
##   engineer   "calibrate my 3 amps"          -> a boost token
##   promoter   "get my clipboard"              -> the VIP balcony (flag vip)
##   merch      shop (beer 3, wine 6, pizza 6) + "bring 30 coins" -> a shirt
##   driver     "find my lucky pick"            -> bus warp to the Hub + a heal
##   none       just says `lines` in turn
## NPCs never open a gate on the critical path.

const BEER := preload("res://resources/items/beer.tres")
const WINE := preload("res://resources/items/wine.tres")
const PIZZA := preload("res://resources/items/pizza.tres")
const BOOST := preload("res://resources/items/boost_token.tres")

@export var speaker := "Stage hand"
@export var quest := "none"
@export var tint := Color("d9a441")
@export_multiline var lines: PackedStringArray = ["Hey."]
@export var warp_to: NodePath                ## driver: where the bus warp goes (the Hub)

var done := false
var _line := 0
var _shop := 0


func _ready() -> void:
	area_size = Vector2(28, 40)
	prompt = "E  talk"
	super()


func interact(member: BandMember, level: Node) -> void:
	var lv := level as Level
	match quest:
		"stagehand":
			var n: int = int(lv.flags.get(&"cases", 0)) if lv else 0
			if done:
				say("Cheers again. Geoff's got the extra pocket.")
			elif n >= 5:
				done = true
				var g := lv.band.member_by_id(&"geoff") if lv else null
				if lv:
					lv.set_flag(&"quest_stagehand")
				if g:
					g.inventory.resize(g.inventory.size + 1)
				say("%d cases! Your singer gets my spare bum bag: +1 slot." % n)
			else:
				say("I've lost six flight cases in this dump. Find five? (%d/6)" % n)
		"engineer":
			var a: int = int(lv.flags.get(&"amps", 0)) if lv else 0
			if done:
				say("Sounds lovely now.")
			elif a >= 3:
				if member.add_item(BOOST):
					done = true
					if lv:
						lv.set_flag(&"quest_engineer")
					say("All three! Here's a boost token, works for anyone.")
			else:
				say("Calibrate my three amps? Joep or Nikki, you've got ears. (%d/3)" % a)
		"promoter":
			var i := member.inventory.index_of(&"clipboard")
			if done:
				say("VIP balcony's open for you, loves.")
			elif i >= 0:
				member.inventory.remove_at(i)
				done = true
				if lv:
					lv.set_flag(&"vip")
				say("My guest list! Use the VIP balcony on the stage, it drops right onto the truss.")
			else:
				say("Someone nicked my clipboard. Green rooms, I bet. Dressing room A.")
		"merch":
			_merch(member, lv)
		"driver":
			if done:
				say("Need a lift to the Hub? Hop in!")
				_warp(member, lv)
			elif member.inventory.index_of(&"lucky_pick") >= 0:
				member.inventory.remove_at(member.inventory.index_of(&"lucky_pick"))
				done = true
				if lv:
					lv.set_flag(&"quest_driver")
					for m in lv.band.members:
						m.health.heal(m.health.max_hp)
				say("My lucky pick! Everyone gets a heal, and I'll run you to the Hub any time.")
			else:
				say(lines[_line % lines.size()])
				_line += 1
		_:
			say(lines[_line % lines.size()])
			_line += 1


func _merch(member: BandMember, lv: Level) -> void:
	if not done and Game.coins >= 30 and _shop == 3:
		Game.add_coins(-30)
		done = true
		if lv:
			lv.set_flag(&"tour_shirt")
		say("Thirty coins: a tour shirt for you!")
		_shop = 0
		return
	var stock := [[BEER, 3], [WINE, 6], [PIZZA, 6]]
	if _shop >= 3:
		say("Bring me 30 coins for a tour shirt. (%d)" % Game.coins)
		_shop = 0
		return
	var pick: Array = stock[_shop]
	_shop += 1
	var price := Game.price(pick[1], member.profile.id)
	if Game.coins < price:
		say("%s: %d coins. Talk again for the next thing." % [pick[0].display_name, price])
		return
	if member.add_item(pick[0]):
		Game.add_coins(-price)
		Audio.sfx(&"coin")
		say("%s, %d coins." % [pick[0].display_name, price])


func _warp(member: BandMember, lv: Level) -> void:
	var to := get_node_or_null(warp_to) as Node2D
	if lv == null or to == null:
		return
	var room := lv.room_at(to.global_position)
	if room:
		lv.move_member(member, room, to.global_position)
		lv._enter_room(room)
		lv.band.camera.snap()


func _draw() -> void:
	draw_rect(Rect2(-6, -28, 12, 20), tint)
	draw_circle(Vector2(0, -32), 5.0, Color("e0b090"))
	draw_rect(Rect2(-6, -8, 4, 8), Color("2b2b33"))
	draw_rect(Rect2(2, -8, 4, 8), Color("2b2b33"))
