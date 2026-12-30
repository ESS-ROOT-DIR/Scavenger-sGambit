extends RefCounted
## Farm status panel adapter (round177
## alignment slice17): catalog panel is an
## instance kit with shipped defaults and
## generic node names; this named adapter
## holds the one live kit outside the synced
## files, keeps the shipped static API,
## restores shipped node names, and keeps
## message ownership with farm _say: catalog
## update writes data.message, shipped data
## has no message key, so update restores the
## message line verbatim or every spoken farm
## message wipes on the next refresh.

const Kit := preload(
	"res://addons/farm_status_panel/farm_status_panel.gd")

static var _kit: RefCounted

static func _instance() -> RefCounted:
	if _kit == null:
		_kit = Kit.new()
	return _kit

static func _rename(refs: Dictionary,
		panel_name: String) -> Dictionary:
	if refs.is_empty():
		return refs
	refs["panel"].name = panel_name
	refs["title"].name = "FarmPanelTitle"
	refs["button"].name = "FarmPanelButton"
	refs["calendar"].name = "FarmCalendarLabel"
	refs["buffs"].name = "FarmBuffsLabel"
	if refs.get("message") != null:
		refs["message"].name = "FarmMessageLabel"
	if refs.get("edit_button") != null:
		refs["edit_button"].name = "FarmNameEditButton"
		refs["edit_row"].name = "FarmNameEditRow"
		refs["name_edit"].name = "FarmNameEdit"
		var save_b: Node = refs["edit_row"].find_child(
			"StatusNameSaveButton", false, false)
		if save_b != null:
			save_b.name = "FarmNameSaveButton"
	return refs

static func build_farm(parent: Variant,
		on_home: Variant) -> Dictionary:
	return _rename(_instance().build_farm(
		parent, on_home), "FarmStatusPanel")

static func build_hub(parent: Variant,
		on_farm: Variant,
		on_rename: Variant = Callable()) -> Dictionary:
	return _rename(_instance().build_hub(
		parent, on_farm, on_rename), "HubFarmPanel")

static func update(refs: Variant,
		data: Variant) -> void:
	var message: Label = null
	var saved := ""
	if refs is Dictionary:
		message = refs.get("message")
		if message != null and is_instance_valid(message):
			saved = message.text
	_instance().update(refs, data)
	if message != null and is_instance_valid(message):
		message.text = saved
