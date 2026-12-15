extends PanelContainer
## An item icon: a rounded tile with the drawn art for the item
## (icon_art.gd). setup(item) paints it; size it with
## custom_minimum_size.

const IconArt := preload("res://addons/ui/icon_art.gd")

var _item_id := ""

## The item id this icon is for, so a drag from it carries the id.
func item_id() -> String:
	return _item_id

func setup(item: Resource) -> void:
	_item_id = str(item.get("id")) if item.get("id") else ""
	var color: Color = item.get("color") if item.get("color") else Color(0.8, 0.8, 0.8)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	style.border_color = color.darkened(0.4)
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)
	var art := IconArt.new()
	art.setup(_item_id, color)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	# Draggable: a drag from this icon carries the item id, so it can
	# be dropped onto a hotbar slot. The drag preview is a plain
	# label showing the item id, not the icon.
	mouse_filter = Control.MOUSE_FILTER_STOP

func _get_drag_data(_at_position: Vector2) -> Variant:
	if _item_id == "":
		return null
	var preview := Label.new()
	preview.text = _item_id
	set_drag_preview(preview)
	return {"item_id": _item_id}
