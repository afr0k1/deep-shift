extends "res://tests/m16_meal_screen.gd"
# Reuse the unchanged player route and the F2 camera reached during a genuine meal.
func shot(title:String):
	await super.shot(title)
	if title!="m16-meal-shoulder":return
	var node:MeshInstance3D=g.world._ice_backs
	assert(node!=null and node.visible and node.mesh!=null)
	var survey:Dictionary=g.sim.revealed.duplicate()
	var cap=g.world._unknown_cap.mesh
	print("SEAM_PROOF triangles=",node.mesh.get_faces().size()/3," cam=",g.world.cam.global_transform)
	node.hide();await super.shot("no-backing");node.show();await super.shot("with-backing")
	key(KEY_F1);g.world.render(g.sim,0.);assert(not node.visible and cap==g.world._unknown_cap.mesh and survey==g.sim.revealed)
	key(KEY_F2);g.world.render(g.sim,0.);assert(node.visible and survey==g.sim.revealed)
