class_name Inventory
extends Node
## A band member's item slots (as many as their profile's `slots`: Geoff and
## Joep 2, Nikki 3, Jay 4, the Germ 5) plus the selected slot. Actions on "the
## current item" use the selected slot, or the first filled one when it's
## empty.

signal changed

const DEFAULT_SIZE := 3

var size := DEFAULT_SIZE
var slots: Array[ItemData] = [null, null, null]
var selected := 0


## Change the number of slots (a profile change, the stage hand's extra
## slot). Items in slots that go away are lost, so it only ever grows in play.
func resize(n: int) -> void:
	n = maxi(n, 1)
	if n == size and slots.size() == n:
		return
	size = n
	slots.resize(n)
	selected = mini(selected, n - 1)
	changed.emit()


func add(item: ItemData) -> bool:
	for i in size:
		if slots[i] == null:
			slots[i] = item
			changed.emit()
			return true
	return false


func is_full() -> bool:
	return not slots.has(null)


func has(id: StringName) -> bool:
	return index_of(id) >= 0


func count(id: StringName) -> int:
	return slots.filter(func(it: ItemData) -> bool: return it != null and it.id == id).size()


func index_of(id: StringName) -> int:
	for i in size:
		if slots[i] and slots[i].id == id:
			return i
	return -1


func remove_at(i: int) -> ItemData:
	var item := slots[i]
	slots[i] = null
	if item:
		changed.emit()
	return item


func take(id: StringName) -> ItemData:
	var i := index_of(id)
	return remove_at(i) if i >= 0 else null


func items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for it in slots:
		if it:
			out.append(it)
	return out


## The slot actions apply to: the selected one, or the first filled one.
func current_index() -> int:
	if slots[selected]:
		return selected
	for i in size:
		if slots[i]:
			return i
	return -1


func select_next() -> void:
	selected = (selected + 1) % size
	changed.emit()


func clear() -> void:
	slots.clear()
	slots.resize(size)
	selected = 0
	changed.emit()
