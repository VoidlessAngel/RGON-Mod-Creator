extends Control

const TAB_BUTTON_NAMES := [
	"SettingsTabButton",
	"FileTabButton",
	"GraphTabButton",
	"CodeTabButton",
	"XMLTabButton",
	"ViewTabButton",
]

const TAB_VIEW_NAMES := {
	"SettingsTabButton": "SettingsView",
	"FileTabButton": "FilesView",
	"GraphTabButton": "GraphicsView",
	"CodeTabButton": "LuaEditorView",
	"XMLTabButton": "XmlEditorView",
	"ViewTabButton": "PreviewView",
}

@onready var workspace_container: Control = get_node_or_null("MainVBox/WorkspaceContainer")
@onready var top_bar_hbox: Control = get_node_or_null("MainVBox/TopBar/TopBarHBox")

var tab_buttons: Dictionary = {}
var tab_views: Dictionary = {}
var active_tab: String = "CodeTabButton"
var mod_directory: String = ""

func _ready() -> void:
	_cache_nodes()
	_connect_tabs()
	_connect_view_signals()
	show_tab(active_tab)

func _cache_nodes() -> void:
	tab_buttons.clear()
	tab_views.clear()

	for btn_name in TAB_BUTTON_NAMES:
		var btn := _find_tab_button(btn_name)
		if btn != null:
			tab_buttons[btn_name] = btn
		else:
			push_warning("main.gd: missing button '%s'." % btn_name)

		var view_name: String = TAB_VIEW_NAMES.get(btn_name, "")
		var view := _find_tab_view(view_name)
		if view != null:
			tab_views[btn_name] = view

func _find_tab_button(btn_name: String) -> BaseButton:
	if top_bar_hbox != null:
		var direct := top_bar_hbox.get_node_or_null(btn_name) as BaseButton
		if direct != null:
			return direct
	return get_node_or_null("MainVBox/TopBar/TopBarHBox/%s" % btn_name) as BaseButton

func _find_tab_view(view_name: String) -> CanvasItem:
	if view_name.is_empty():
		return null
	if workspace_container != null:
		var direct := workspace_container.get_node_or_null(view_name) as CanvasItem
		if direct != null:
			return direct
	return get_node_or_null("MainVBox/WorkspaceContainer/%s" % view_name) as CanvasItem

func _connect_tabs() -> void:
	for btn_name in tab_buttons.keys():
		var btn: BaseButton = tab_buttons[btn_name]
		btn.toggle_mode = true
		var cb := Callable(self, "_on_tab_button_pressed").bind(btn_name)
		if not btn.pressed.is_connected(cb):
			btn.pressed.connect(cb)

func _connect_view_signals() -> void:
	var settings_view: Node = tab_views.get("SettingsTabButton")
	if settings_view != null and settings_view.has_signal("mod_directory_changed"):
		var cb_dir := Callable(self, "set_mod_directory")
		if not settings_view.mod_directory_changed.is_connected(cb_dir):
			settings_view.mod_directory_changed.connect(cb_dir)

	var files_view: Node = tab_views.get("FileTabButton")
	if files_view != null and files_view.has_signal("open_lua_requested"):
		var cb_open := Callable(self, "open_lua_in_editor")
		if not files_view.open_lua_requested.is_connected(cb_open):
			files_view.open_lua_requested.connect(cb_open)

func _on_tab_button_pressed(btn_name: String) -> void:
	show_tab(btn_name)

func show_tab(btn_name: String) -> void:
	if not TAB_VIEW_NAMES.has(btn_name):
		return

	active_tab = btn_name

	for key in TAB_BUTTON_NAMES:
		var btn: BaseButton = tab_buttons.get(key)
		if btn != null:
			btn.button_pressed = (key == active_tab)

		var view: CanvasItem = tab_views.get(key)
		if view != null:
			view.visible = (key == active_tab)

	var current_view: Node = tab_views.get(active_tab)
	if current_view != null and current_view.has_method("on_tab_shown"):
		current_view.on_tab_shown()

func set_mod_directory(path: String) -> void:
	mod_directory = path.strip_edges()
	for view_node in tab_views.values():
		var view: Node = view_node
		if view != null and view.has_method("set_mod_directory"):
			view.set_mod_directory(mod_directory)

func open_lua_in_editor(file_path: String) -> void:
	show_tab("CodeTabButton")
	var lua_view: Node = tab_views.get("CodeTabButton")
	if lua_view != null and lua_view.has_method("load_lua_file"):
		lua_view.load_lua_file(file_path)
