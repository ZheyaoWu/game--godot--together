extends RefCounted

# The first gameplay handoff or an explicit Tab can arm mouse look.
# A temporary menu may suspend it, but focus loss revokes the request.
static var player_id=0
static var sensitivity:=1.
static var damping:=1
static var head_motion:=.35
static var generation:=0

var epoch:=-1
var pending:=Vector2.ZERO
var tail:=Vector2.ZERO

func clear():
	epoch=generation
	pending=Vector2.ZERO
	tail=Vector2.ZERO

func sample(angle:Vector2):
	if epoch!=generation: clear()
	pending+=angle*sensitivity

# Integrate a constant angular velocity over this frame, including the
# unfinished part of earlier frames. Mouse deltas already measure distance.
func consume(dt:float)->Vector2:
	if epoch!=generation: clear()
	var total:=pending+tail
	if dt<=0. or (pending==Vector2.ZERO and tail==Vector2.ZERO): return Vector2.ZERO
	if damping==0:
		clear()
		return total
	for axis in 2:
		var tau:float=(.013 if damping==1 else .032)*(1.21 if axis else 1.)
		var decay:=exp(-dt/tau)
		tail[axis]=tail[axis]*decay+pending[axis]*(1.-decay)*tau/dt
		if absf(tail[axis])<.000004: tail[axis]=0.
	pending=Vector2.ZERO
	return total-tail

func turn_camera(cam:Camera3D,dt:float,limit:float):
	var angle:=consume(dt)
	if angle==Vector2.ZERO: return
	var rot:=cam.rotation
	rot.y-=angle.x
	rot.x=clampf(rot.x-angle.y,-limit,limit)
	cam.rotation=rot

static func preview():
	var args=OS.get_cmdline_args()
	return OS.get_environment("AQUARIUM_PREVIEW")=="1" or DisplayServer.get_name()=="headless" or "--script" in args or "-s" in args or "--no-mouse-capture" in OS.get_cmdline_user_args()

static func toggle_key(e):
	return e is InputEventKey and e.keycode==KEY_TAB and e.pressed and not e.echo and not (e.alt_pressed or e.ctrl_pressed or e.meta_pressed or e.shift_pressed)

static func release():
	generation+=1
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

static func reset():
	player_id=0
	release()

static func set_look(player,on,arm=false):
	if not on:
		if arm:reset()
		else:release()
		return false
	if preview() or not player.is_inside_tree() or not player.is_visible_in_tree() or not player.can_process():
		reset()
		return false
	var window=player.get_window()
	if not window or not window.visible or not window.has_focus() or window.mode==Window.MODE_MINIMIZED:
		reset()
		return false
	if arm:player_id=player.get_instance_id()
	if player_id!=player.get_instance_id():return false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	return Input.mouse_mode==Input.MOUSE_MODE_CAPTURED

static func resume():
	if player_id and is_instance_id_valid(player_id):
		set_look(instance_from_id(player_id),true)
