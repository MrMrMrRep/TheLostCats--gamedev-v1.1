extends CanvasLayer
## In-game HUD: one MemberCard per band member, active one highlighted, in
## hotkey order (1 Geoff ... 5 the Germ). A level that `shows_missing` adds a
## dim MISSING card for who isn't there yet (Geoff in the Soundcheck). Tap
## a card: that member (the active one's: the next); hold it: the inventory.

var _cards: Array[MemberCard] = []

@onready var cards_box: HBoxContainer = %Cards


func bind_band(band: Band) -> void:
	for card in _cards:
		card.queue_free()
	_cards.clear()
	var show_missing: bool = get_parent().get(&"shows_missing") == true
	for k in Game.MEMBERS.size():
		var m := band.member_by_id(Game.MEMBERS[k])
		if m and show_missing and band.asleep.has(m):
			m = null                        # in the level, but not found yet
		if m == null and not show_missing:
			continue
		var card := MemberCard.new()
		cards_box.add_child(card)
		if m:
			card.bind(m, k)
			card.tapped.connect(_on_card_tapped.bind(band, card))
			card.held.connect(_on_card_held.bind(band, card))
		else:
			card.bind_missing(Game.MEMBERS[k], k)
		_cards.append(card)
	if not band.active_changed.is_connected(_on_active_changed):
		band.active_changed.connect(_on_active_changed)
	_on_active_changed(band.active, band.active_index)


## Rebuild (someone joined: Geoff found).
func rebind(band: Band) -> void:
	bind_band(band)


func _on_active_changed(member: BandMember, _index: int) -> void:
	for card in _cards:
		card.set_active(card.member != null and card.member == member)


func _on_card_tapped(band: Band, card: MemberCard) -> void:
	var i := band.members.find(card.member)
	var key := Game.MEMBERS.find(card.member.profile.id)
	get_node(^"/root/TouchPad").tap(&"switch_next" if i == band.active_index else StringName("select_%d" % (key + 1)))


func _on_card_held(band: Band, card: MemberCard) -> void:
	var i := band.members.find(card.member)
	if i != band.active_index:
		band.switch_to(i)
	InventoryPopup.open(band.active, self)
