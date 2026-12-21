extends SceneTree
const Rival := preload("res://game/rival.gd")
func _box(at,size,climb=false,rot=0.0):
	var b=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0
	if climb:b.add_to_group("climbable")
	var s=CollisionShape3D.new();var bx=BoxShape3D.new();bx.size=size;s.shape=bx;b.add_child(s);b.position=at;b.rotation.x=rot;root.add_child(b);return b
func _run(arch,move,label):
	var r=Rival.new();r.setup(arch,Color.WHITE,arch,0);root.add_child(r)
	r.global_position=Vector3(0,0.2,2);r.abilities.can_climb=true
	r.brain.enabled=true;r.brain.set_physics_process(false);r.brain.set_process(false)
	r.move_input=move;r.view_yaw=0
	var maxy=0.0;var climb=0;var flips=0;var prev=0.0;var air=0
	for f in 600:
		await physics_frame
		maxy=maxf(maxy,r.global_position.y);climb+=1 if r.climbing else 0;air+=0 if r.is_on_floor() else 1
		if signf(r.velocity.y)!=signf(prev) and absf(r.velocity.y)>0.5 and absf(prev)>0.5:flips+=1
		prev=r.velocity.y
	print(label," ",arch," maxy",maxy," end",r.global_position," climbframes",climb," air",air," flips",flips," climbing",r.climbing)
	r.free();await physics_frame
func _init():
	_box(Vector3(0,-0.5,0),Vector3(40,1,40))
	for h in [1.5,2.5,3.5,5.0]:
		var w=_box(Vector3(0,h/2,-1),Vector3(6,h,2),true)
		await _run("phantom",Vector2(0,-1),"wall"+str(h)+" straight")
		await _run("phantom",Vector2(0.7,-0.7),"wall"+str(h)+" diag")
		await _run("climber",Vector2(0.7,-0.7),"wall"+str(h)+" diag")
		w.free();await physics_frame
	quit(0)
