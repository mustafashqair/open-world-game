class_name ArabicPanelsTab
extends RefCounted
## Arabic RTL Bag, Shop (General / Pharmacy / Food / Blacksmith / Horse Stables),
## and Village NPC Dialog panels wired directly to main.gd's live state.
## Active only when `main.gd` has `enable_tab_kit == true`; legacy panels stay untouched otherwise.

const ARABIC_THEME_PATH := "res://godot_ui_audio_kit/ui/arabic_theme.tres"

# Exact Arabic item names from tab/v50g3 (v50g3/code/part-001 ITEMS).
const ITEM_NAMES_AR := {
	"potion": "جرعة شفاء",
	"bread": "خبز",
	"fruit": "فاكهة طازجة",
	"meat": "لحم مشوي",
	"water": "ماء نظيف",
	"stew": "طبق حساء",
	"cake": "كعك",
}

# Exact Arabic shop titles from tab/v50g3 (v50g3/code/part-001 SHOPS).
const SHOP_NAMES_AR := {
	"SupplyShop_SourceSpot": "المتجر العام",
	"PotionShop_SourceSpot": "الصيدلية",
	"FoodShop_SourceSpot": "محل الطعام",
	"Blacksmith_SourceSpot": "محل الحداد",
	"StableHorseMerchant": "الإسطبل — تاجر الخيل",
}

const SLOT_NAMES_AR := {
	"weapon": "سلاح",
	"armor": "درع",
	"helmet": "خوذة",
	"shield": "ترس",
	"set": "طقم كامل",
	"ranged": "رماية",
	"quiver": "جعبة",
}


static func item_name_ar(item_id: String) -> String:
	return String(ITEM_NAMES_AR.get(item_id, item_id))


static func shop_name_ar(shop_id: String) -> String:
	return String(SHOP_NAMES_AR.get(shop_id, shop_id))


static func slot_name_ar(slot_id: String) -> String:
	return String(SLOT_NAMES_AR.get(slot_id, slot_id))


static func _load_theme() -> Theme:
	if ResourceLoader.exists(ARABIC_THEME_PATH):
		return ResourceLoader.load(ARABIC_THEME_PATH) as Theme
	return null


static func configure_panels(
	shop_panel: PanelContainer,
	dialog_panel: PanelContainer,
	dialog_name_label: Label,
	dialog_job_label: Label,
	dialog_text_label: Label,
	help_button: Button,
	close_dialog_button: Button
) -> void:
	var theme := _load_theme()

	if shop_panel != null:
		if theme != null:
			shop_panel.theme = theme
		shop_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
		# Responsive anchored rectangle safe on portrait/landscape Android (Galaxy A14).
		shop_panel.anchor_left = 0.08
		shop_panel.anchor_right = 0.92
		shop_panel.anchor_top = 0.10
		shop_panel.anchor_bottom = 0.86
		shop_panel.offset_left = 0.0
		shop_panel.offset_right = 0.0
		shop_panel.offset_top = 0.0
		shop_panel.offset_bottom = 0.0
		shop_panel.custom_minimum_size = Vector2(360.0, 280.0)

	if dialog_panel != null:
		if theme != null:
			dialog_panel.theme = theme
		dialog_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
		dialog_panel.anchor_left = 0.08
		dialog_panel.anchor_right = 0.92
		dialog_panel.anchor_top = 0.56
		dialog_panel.anchor_bottom = 0.90
		dialog_panel.offset_left = 0.0
		dialog_panel.offset_right = 0.0
		dialog_panel.offset_top = 0.0
		dialog_panel.offset_bottom = 0.0
		dialog_panel.custom_minimum_size = Vector2(340.0, 210.0)

	if dialog_name_label != null:
		dialog_name_label.layout_direction = Control.LAYOUT_DIRECTION_RTL
		dialog_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dialog_name_label.add_theme_font_size_override("font_size", 22)
		dialog_name_label.add_theme_color_override("font_color", Color(0.96, 0.85, 0.55, 1.0))

	if dialog_job_label != null:
		dialog_job_label.layout_direction = Control.LAYOUT_DIRECTION_RTL
		dialog_job_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dialog_job_label.add_theme_font_size_override("font_size", 16)
		dialog_job_label.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66, 1.0))

	if dialog_text_label != null:
		dialog_text_label.layout_direction = Control.LAYOUT_DIRECTION_RTL
		dialog_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dialog_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialog_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dialog_text_label.custom_minimum_size = Vector2(0.0, 72.0)
		dialog_text_label.add_theme_font_size_override("font_size", 18)

	if help_button != null:
		help_button.text = "ساعد"
		help_button.custom_minimum_size = Vector2(132.0, 52.0)
		help_button.add_theme_font_size_override("font_size", 18)

	if close_dialog_button != null:
		close_dialog_button.text = "إغلاق"
		close_dialog_button.custom_minimum_size = Vector2(132.0, 52.0)
		close_dialog_button.add_theme_font_size_override("font_size", 18)


static func _clear_rows(rows: VBoxContainer) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	rows.layout_direction = Control.LAYOUT_DIRECTION_RTL
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)


static func _make_header(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.layout_direction = Control.LAYOUT_DIRECTION_RTL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.85, 0.55, 1.0))
	return lbl


static func _make_section_title(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.layout_direction = Control.LAYOUT_DIRECTION_RTL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.80, 0.62, 1.0))
	return lbl


static func _make_info_label(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.layout_direction = Control.LAYOUT_DIRECTION_RTL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	return lbl


static func _make_touch_button(label_text: String, min_width: float = 120.0) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn.custom_minimum_size = Vector2(min_width, 50.0)
	btn.add_theme_font_size_override("font_size", 17)
	return btn


static func _is_gear_equipped(game: Node, gear_key: String) -> bool:
	return (
		String(game.equipped_weapon) == gear_key
		or String(game.equipped_armor) == gear_key
		or String(game.equipped_helmet) == gear_key
		or String(game.equipped_shield) == gear_key
		or String(game.equipped_set) == gear_key
		or String(game.equipped_ranged) == gear_key
		or String(game.equipped_quiver) == gear_key
	)


static func _format_gear_stats_ar(gear: Dictionary) -> String:
	var slot := String(gear.get("slot", ""))
	var slot_ar := slot_name_ar(slot)
	if slot == "weapon" or slot == "ranged":
		return "%s  •  ضرر %d" % [slot_ar, int(gear.get("damage", 0))]
	if slot == "quiver":
		return "%s  •  +%d ضرر" % [slot_ar, int(gear.get("bonus", 0))]
	return "%s  •  تخفيف %d٪" % [slot_ar, int(round(float(gear.get("reduction", 0.0)) * 100.0))]


static func render_bag(game: Node, shop_rows: VBoxContainer, save_path: String) -> void:
	_clear_rows(shop_rows)

	shop_rows.add_child(_make_header(
		"الحقيبة  •  الذهب: %d  •  الصحة: %d / %d" % [
			int(game.gold), int(round(float(game.player_hp))), int(round(float(game.PLAYER_MAX_HP)))
		]
	))
	shop_rows.add_child(HSeparator.new())

	# 1. Consumables (real bag counts only)
	shop_rows.add_child(_make_section_title("المستهلكات"))
	var any_consumable := false
	for item_val in game.ITEM_ORDER:
		var item_id := String(item_val)
		var count := int(game.bag.get(item_id, 0))
		if count <= 0:
			continue
		any_consumable = true
		var heal := int(game.ITEM_HEAL.get(item_id, 0))
		var row := HBoxContainer.new()
		row.layout_direction = Control.LAYOUT_DIRECTION_RTL
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 10)
		shop_rows.add_child(row)

		var lbl := _make_info_label("%s  ×%d  •  يشفي +%d صحة" % [item_name_ar(item_id), count, heal])
		row.add_child(lbl)

		var use_btn := _make_touch_button("استخدام", 118.0)
		use_btn.disabled = float(game.player_hp) >= float(game.PLAYER_MAX_HP) or float(game.player_hp) <= 0.0
		var captured_id := item_id
		use_btn.pressed.connect(func(): game._use_item(captured_id, save_path))
		row.add_child(use_btn)

	if not any_consumable:
		shop_rows.add_child(_make_info_label("لا توجد مستهلكات في الحقيبة حالياً"))

	# 2. Owned equipment (only real owned items)
	var owned_gear_ids: Array[String] = []
	for gid_val in game.EQUIPMENT_ORDER:
		var gid := String(gid_val)
		if bool(game.owned_equipment.get(gid, false)):
			owned_gear_ids.append(gid)
	if not owned_gear_ids.is_empty():
		shop_rows.add_child(HSeparator.new())
		shop_rows.add_child(_make_section_title("المعدات المملوكة (%d)" % owned_gear_ids.size()))
		for gid in owned_gear_ids:
			var gear: Dictionary = game.EQUIPMENT[gid]
			var row := HBoxContainer.new()
			row.layout_direction = Control.LAYOUT_DIRECTION_RTL
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 10)
			shop_rows.add_child(row)

			var is_eq := _is_gear_equipped(game, gid)
			var detail := _make_info_label("%s  (%s)" % [String(gear.get("name", gid)), _format_gear_stats_ar(gear)])
			row.add_child(detail)

			var eq_btn := _make_touch_button("مجهّز" if is_eq else "تجهيز", 110.0)
			eq_btn.disabled = is_eq
			var captured_gid := gid
			eq_btn.pressed.connect(func():
				game._equip_gear(captured_gid, save_path)
				game._render_bag(save_path)
			)
			row.add_child(eq_btn)

	# 3. Owned mounts (only real owned horses)
	var owned_mount_names: Array[String] = []
	for kind_val in game.MOUNT_ORDER:
		var kind := String(kind_val)
		if bool(game.owned_mounts.get(kind, false)) and game.MOUNTS.has(kind):
			owned_mount_names.append(String(game.MOUNTS[kind].get("name", kind)))
	if not owned_mount_names.is_empty():
		shop_rows.add_child(HSeparator.new())
		shop_rows.add_child(_make_section_title("الخيول المملوكة (%d)" % owned_mount_names.size()))
		shop_rows.add_child(_make_info_label("، ".join(owned_mount_names)))

	shop_rows.add_child(HSeparator.new())
	var close_btn := _make_touch_button("إغلاق", 140.0)
	close_btn.pressed.connect(func(): game.shop_panel.visible = false)
	shop_rows.add_child(close_btn)


static func render_shop(game: Node, shop_rows: VBoxContainer, save_path: String) -> void:
	_clear_rows(shop_rows)
	var shop_id := String(game.current_shop)

	shop_rows.add_child(_make_header("%s  •  الذهب: %d" % [shop_name_ar(shop_id), int(game.gold)]))
	shop_rows.add_child(HSeparator.new())

	if shop_id == "StableHorseMerchant":
		shop_rows.add_child(_make_info_label(
			"الشراء يضيف حصاناً محفوظاً خارج الإسطبل؛ سعر البيع نصف السعر كتقدير تجريبي."
		))
		for kind_val in game.MOUNT_ORDER:
			var mount_key := String(kind_val)
			var offer: Dictionary = game.MOUNTS[mount_key]
			var price := int(offer.get("price", 0))
			var is_owned := bool(game.owned_mounts.get(mount_key, false))

			var row := HBoxContainer.new()
			row.layout_direction = Control.LAYOUT_DIRECTION_RTL
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 10)
			shop_rows.add_child(row)

			var detail := _make_info_label(
				"%s  •  %d ذهب%s" % [String(offer.get("name", mount_key)), price, "  (تملكه)" if is_owned else ""]
			)
			row.add_child(detail)

			var btn := _make_touch_button("", 130.0)
			var captured_mount := mount_key
			if is_owned:
				btn.text = "بيع (%d)" % maxi(1, int(price / 2))
				btn.pressed.connect(func():
					game._trade_mount(captured_mount, false, save_path)
					game._render_shop()
				)
			else:
				btn.text = "شراء (%d)" % price
				btn.disabled = int(game.gold) < price
				btn.pressed.connect(func():
					game._trade_mount(captured_mount, true, save_path)
					game._render_shop()
				)
			row.add_child(btn)
	else:
		# Consumables offered by this shop
		var stock: Dictionary = game.MARKET.get(shop_id, {})
		for item_key_val in stock.keys():
			var item_id := String(item_key_val)
			var price := int(stock[item_key_val])
			var sell_price := maxi(1, int(price / 2))
			var owned_count := int(game.bag.get(item_id, 0))
			var heal := int(game.ITEM_HEAL.get(item_id, 0))

			var row := HBoxContainer.new()
			row.layout_direction = Control.LAYOUT_DIRECTION_RTL
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 8)
			shop_rows.add_child(row)

			var lbl := _make_info_label(
				"%s (+%d صحة)  •  لديك: %d" % [item_name_ar(item_id), heal, owned_count]
			)
			row.add_child(lbl)

			var captured_item := item_id
			var buy_btn := _make_touch_button("شراء (%d)" % price, 118.0)
			buy_btn.disabled = int(game.gold) < price
			buy_btn.pressed.connect(func():
				game._trade(shop_id, captured_item, true, save_path)
				game._render_shop()
			)
			row.add_child(buy_btn)

			var sell_btn := _make_touch_button("بيع (%d)" % sell_price, 102.0)
			sell_btn.disabled = owned_count <= 0
			sell_btn.pressed.connect(func():
				game._trade(shop_id, captured_item, false, save_path)
				game._render_shop()
			)
			row.add_child(sell_btn)

		# Blacksmith 37-item equipment catalog
		if shop_id == "Blacksmith_SourceSpot":
			shop_rows.add_child(_make_section_title("معدات الحداد — شراء وتجهيز"))
			for gid_val in game.EQUIPMENT_ORDER:
				var gear_key := String(gid_val)
				var gear: Dictionary = game.EQUIPMENT[gear_key]
				var price := int(gear.get("price", 0))
				var is_owned := bool(game.owned_equipment.get(gear_key, false))
				var is_eq := _is_gear_equipped(game, gear_key)

				var row := HBoxContainer.new()
				row.layout_direction = Control.LAYOUT_DIRECTION_RTL
				row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_theme_constant_override("separation", 8)
				shop_rows.add_child(row)

				var detail := _make_info_label(
					"%s  •  %s" % [String(gear.get("name", gear_key)), _format_gear_stats_ar(gear)]
				)
				row.add_child(detail)

				var action := _make_touch_button("", 126.0)
				var captured_gear := gear_key
				if is_owned:
					action.text = "مجهّز" if is_eq else "تجهيز"
					action.disabled = is_eq
					action.pressed.connect(func():
						game._equip_gear(captured_gear, save_path)
						game._render_shop()
					)
				else:
					action.text = "شراء (%d)" % price
					action.disabled = int(game.gold) < price
					action.pressed.connect(func():
						game._trade_equipment(shop_id, captured_gear, save_path)
						game._render_shop()
					)
				row.add_child(action)

	shop_rows.add_child(HSeparator.new())
	var close_btn := _make_touch_button("إغلاق", 140.0)
	close_btn.pressed.connect(func(): game.shop_panel.visible = false)
	shop_rows.add_child(close_btn)
