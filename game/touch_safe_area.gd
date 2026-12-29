extends RefCounted
## Android reports the safe region in physical display pixels. Convert via
## the actual viewport-to-screen transform (including stretch/letterbox)
## rather than scaling a device-model-specific notch by guesswork.
static func from_physical(canvas:Rect2, screen_transform:Transform2D, physical:Rect2)->Rect2:
	if not physical.has_area() or not screen_transform.is_finite() or absf(screen_transform.determinant())<.00001:return canvas
	var clipped:Rect2=canvas.intersection(screen_transform.affine_inverse()*physical)
	# Android can briefly return a stale portrait rectangle while rotating.
	# Avoid constructing an unusably narrow UI until the next report.
	if clipped.size.x<canvas.size.x*.55 or clipped.size.y<canvas.size.y*.55:return canvas
	var a:=clipped.position.ceil()
	var b:=clipped.end.floor()
	return Rect2(a,b-a)

static func current(viewport:Viewport)->Rect2:
	var canvas:=viewport.get_visible_rect()
	if "--touch-test" in OS.get_cmdline_user_args() and viewport.has_meta("deep_shift_test_safe_rect"):
		var injected:Rect2=viewport.get_meta("deep_shift_test_safe_rect")
		return canvas.intersection(injected) if injected.has_area() else canvas
	if not OS.has_feature("android"):return canvas
	return from_physical(canvas,viewport.get_screen_transform(),Rect2(DisplayServer.get_display_safe_area()))

static func inset(control:Control, safe:Rect2, canvas:Rect2)->void:
	control.offset_left=safe.position.x-canvas.position.x
	control.offset_top=safe.position.y-canvas.position.y
	control.offset_right=safe.end.x-canvas.end.x
	control.offset_bottom=safe.end.y-canvas.end.y

# Godot's embedded PopupMenu/Window defaults are clamped to the viewport,
# not the Android insets. Keep dialog bounds inside the usable region.
static func clamp_window(window:Window,safe:Rect2)->void:
	if not window.visible or not safe.has_area():return
	var room:=safe.grow(-6.0)
	if room.size.x<window.size.x or room.size.y<window.size.y:return
	window.position=Vector2i(Vector2(window.position).clamp(room.position,room.end-Vector2(window.size)).round())
