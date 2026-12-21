extends SceneTree
const Rival := preload("res://game/rival.gd")
func _box(at,size,rot=0.0):
	var b=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0
	var s=CollisionShape3D.new();var bx=BoxShape3D.new();bx.size=size;s.shape=bx;b.add_child(s);b.position=at;b.rotation.x=rot;root.add_child(b);return b
func _init():
	# Steep slope rising toward +z (behind a foe facing -z).
	_box(Vector3(0,-0.5,0),Vector3(40,1,40))
	_box(Vector3(0,1.0,3.0),Vector3(10,0.5,6),deg_to_rad(-60))
	var r=Rival.new();r.setup("Nyx",Color.WHITE,"phantom",0);root.add_child(r)
	r.brain.enabled=false;r.brain.set_physics_process(false);r.brain.set_process(false)
	# Shadow-step destination formula: foe at origin facing -z, land z=+1.5,y=0.5.
	r.global_position=Vector3(0,0.5,1.5)
	r.move_input=Vector2(0,-1)
	for f in 240:
		r.move_input=Vector2(0,-1)
		await physics_frame
		if f%30==0: print(f," pos",r.global_position," vel",r.velocity," floor",r.is_on_floor()," move",r.move_input," wishspeed",r.feel.run_speed)
	print("END ",r.global_position," floor",r.is_on_floor()," move",r.move_input," wishspeed",r.feel.run_speed)
	quit(0)
