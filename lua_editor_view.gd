extends VBoxContainer

@onready var file_label: Label = get_node_or_null("Toolbar/FileLabel")
@onready var template_button: Button = get_node_or_null("Toolbar/TemplateButton")
@onready var copy_button: Button = get_node_or_null("Toolbar/CopyButton")
@onready var save_button: Button = get_node_or_null("Toolbar/SaveButton")
@onready var code_area: CodeEdit = get_node_or_null("CodeArea")
@onready var cursor_label: Label = get_node_or_null("StatusBar/CursorLabel")
@onready var status_label: Label = get_node_or_null("StatusBar/StatusLabel")

var current_file_path: String = "res://main.lua"

const RGON_TEMPLATE := """local mod = RegisterMod("RGON Mod", 1)

--DO NOT CHANGE
local function OnPlayerUpdate(_, player)
	-- Code REPENTOGON / Lua
end

--DO NOT CHANGE
mod:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, OnPlayerUpdate)
"""

func _ready() -> void:
	if code_area == null:
		push_warning("LuaEditorView: missing CodeArea node.")
		return

	_setup_editor()
	_setup_highlighter()
	_setup_button_labels()

	if template_button != null:
		template_button.pressed.connect(_on_template_pressed)
	if copy_button != null:
		copy_button.pressed.connect(_on_copy_pressed)
	if save_button != null:
		save_button.pressed.connect(_on_save_pressed)

	code_area.caret_changed.connect(_update_cursor_label)

	if code_area.text.strip_edges().is_empty():
		code_area.text = RGON_TEMPLATE

	_update_file_label()
	_update_cursor_label()
	_set_status("Ready")

func _setup_button_labels() -> void:
	if template_button != null and template_button.text.is_empty():
		template_button.text = "Template RGON"
	if copy_button != null and copy_button.text.is_empty():
		copy_button.text = "Copy"
	if save_button != null and save_button.text.is_empty():
		save_button.text = "Save .lua"

func _setup_editor() -> void:
	code_area.gutters_draw_line_numbers = true
	code_area.indent_use_spaces = false
	code_area.auto_brace_completion_enabled = true
	code_area.auto_brace_completion_highlight_matching = true
	code_area.scroll_smooth = true

func _setup_highlighter() -> void:
	var hl := CodeHighlighter.new()
	hl.number_color = Color("#79c0ff")
	hl.symbol_color = Color("#d2a8ff")
	hl.function_color = Color("#ffa657")
	hl.member_variable_color = Color("#e6edf3")

	hl.add_color_region("--", "", Color("#8b949e"), true)
	hl.add_color_region("\"", "\"", Color("#a5d6ff"), false)
	hl.add_color_region("'", "'", Color("#a5d6ff"), false)

	var keywords := [
		"local", "function", "end", "if", "then", "elseif", "else",
		"for", "in", "do", "while", "repeat", "until", "return",
		"and", "or", "not", "true", "false", "nil", "break"
	]
	for kw in keywords:
		hl.add_keyword_color(kw, Color("#ff7b72"))

	code_area.syntax_highlighter = hl

func _on_template_pressed() -> void:
	code_area.text = RGON_TEMPLATE
	_update_cursor_label()
	_set_status("Inserted RGON template")

func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(code_area.text)
	_set_status("Copied to clipboard")

func _on_save_pressed() -> void:
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.lua ; Lua Files"])
	dialog.current_path = current_file_path.get_file()
	dialog.file_selected.connect(_on_file_dialog_selected)
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(700, 450))

func _on_file_dialog_selected(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_set_status("Save error: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(code_area.text)
	file.close()
	current_file_path = path
	_update_file_label()
	_set_status("Saved: " + path.get_file())

func _update_file_label() -> void:
	if file_label != null:
		file_label.text = current_file_path.get_file()

func _update_cursor_label() -> void:
	if cursor_label == null or code_area == null:
		return
	var line := code_area.get_caret_line() + 1
	var col := code_area.get_caret_column() + 1
	cursor_label.text = "Ln %d, Col %d" % [line, col]

func _set_status(msg: String) -> void:
	if status_label != null:
		status_label.text = msg
