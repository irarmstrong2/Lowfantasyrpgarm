extends UiScreen
## The smith's forge in the Old Baths: reforge a worn weapon or armour for coin, one tier at
## a time (Campaign.SMITH_COSTS); he won't touch Named pieces. When the smith has quest business you talk instead.

var _list: VBoxContainer


func open() -> void:
	var root := make_root()
	var frame := UiTheme.panel(34)
	frame.custom_minimum_size.x = 760
	root.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	frame.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	head.add_child(UiTheme.portrait("smith", 96, true))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 6)
	words.add_child(UiTheme.text("The smith", 40, UiTheme.PARCHMENT, "sc", false))
	var quote := UiTheme.text("\"Bring me coin and I'll bring you an edge. The Varn left good steel lying about.\"", 21, UiTheme.DIM, "italic")
	quote.custom_minimum_size.x = 560
	words.add_child(quote)
	head.add_child(words)
	column.add_child(head)
	column.add_child(UiTheme.rule())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	column.add_child(_list)
	_fill()
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_child(UiTheme.key_button("Esc", "Leave the forge", close))
	column.add_child(buttons)
	UiTheme.center_later(frame)


## Tempering (Campaign.temper): a Masterwork weapon, once. Says what it's been, or offers the three.
func _temper_row(crew_id: String, piece: Dictionary) -> void:
	if piece.has("temper"):
		return  # its summary says how it was tempered
	if not Campaign.can_temper(crew_id):
		return
	Story.show_tip(&"temper")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var valuable := Campaign.temper_valuable()
	var says := "Temper it, once: %d coin and %s" % [Campaign.TEMPER_COST, ItemData.display_name(valuable).to_lower() if valuable != &"" else "a valuable (you have none)"]
	row.add_child(UiTheme.text(says, 18, UiTheme.DIM, "italic", false))
	for kind: StringName in ItemData.TEMPERS:
		var data: Dictionary = ItemData.TEMPERS[kind]
		var button := UiTheme.key_button("", "%s: %s" % [data.name, data.says], func() -> void:
			if Campaign.temper(crew_id, kind):
				Sfx.play("coins", Vector3.ZERO)
			_fill(), true)
		button.disabled = Campaign.coin < Campaign.TEMPER_COST or valuable == &""
		row.add_child(button)
	_list.add_child(row)


func _fill() -> void:
	for child in _list.get_children():
		child.queue_free()
	_list.add_child(UiTheme.text("Coin  %d" % Campaign.coin, 24, UiTheme.OCHRE, "body", false))
	for id: String in Campaign.crew:
		var member: Dictionary = Campaign.crew[id]
		_list.add_child(UiTheme.text(member.name, 24, UiTheme.PARCHMENT, "sc", false))
		for slot: String in ["weapon", "armour"]:
			var piece: Dictionary = Items.wearing(id).get(slot, {})
			if piece.is_empty():
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 18)
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(UiTheme.text(ItemData.display_name(piece), 21, ItemData.tier_color(piece), "body", false))
			info.add_child(UiTheme.text(ItemData.summary(piece), 18, UiTheme.DIM, "body", false))
			row.add_child(info)
			var cost := Campaign.smith_cost(id, slot)
			if cost < 0:
				row.add_child(UiTheme.text("Named: he won't touch it" if ItemData.is_named(piece.id) else "Nothing left to improve", 19, UiTheme.DIM, "italic", false))
			else:
				var better := {"id": piece.id, "tier": piece.tier + 1}
				var reforge := UiTheme.key_button("", "Reforge to %s: %d coin" % [ItemData.display_name(better), cost], func() -> void:
					if Campaign.smith_upgrade(id, slot):
						Sfx.play("coins", Vector3.ZERO)
					_fill(), true)
				reforge.disabled = Campaign.coin < cost
				row.add_child(reforge)
			_list.add_child(row)
			if slot == "weapon":
				_temper_row(id, piece)
