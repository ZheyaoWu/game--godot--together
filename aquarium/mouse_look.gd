extends RefCounted

# Only an unmodified Tab in a focused gameplay window can arm mouse look.
# A temporary menu may suspend it, but focus loss revokes the request.
static var player_id=0

static func preview():
	var args=OS.get_cmdline_args()
	return OS.get_environment("AQUARIUM_PREVIEW")=="1" or DisplayServer.get_name()=="headless" or "--script" in args or "-s" in args or "--no-mouse-capture" in OS.get_cmdline_user_args()

static func toggle_key(e):
	return e is InputEventKey and e.keycode==KEY_TAB and e.pressed and not e.echo and not (e.alt_pressed or e.ctrl_pressed or e.meta_pressed or e.shift_pressed)

static func release():
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

static func reset():
	player_id=0
	release()

static func set_look(player,on,by_tab=false):
	if not on:
		if by_tab:reset()
		else:release()
		return false
	if preview() or not player.is_inside_tree() or not player.is_visible_in_tree() or not player.can_process():
		reset()
		return false
	var window=player.get_window()
	if not window or not window.visible or not window.has_focus() or window.mode==Window.MODE_MINIMIZED:
		reset()
		return false
	if by_tab:player_id=player.get_instance_id()
	if player_id!=player.get_instance_id():return false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	return Input.mouse_mode==Input.MOUSE_MODE_CAPTURED

static func resume():
	if player_id and is_instance_id_valid(player_id):
		set_look(instance_from_id(player_id),true)
