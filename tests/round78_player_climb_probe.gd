extends SceneTree
const Player := preload("res://game/player.gd")
func _box(at,size,climb=false):
	var b=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0
	if climb:b.add_to_group("climbable")
	var s=CollisionShape3D.new();var bx=BoxShape3D.new();bx.size=size;s.shape=bx;b.add_child(s);b.position=at;root.add_child(b);return b
func _run(speed,mult,label):
	var p=Player.new();root.add_child(p);p.global_position=Vector3(0,0.2,2)
	p.allow_climb=true;p.climb_speed=speed;p.speed_mult=mult;p.move_yaw=0;p.facing_yaw=0
	var maxy=0.0;var climb=0
	for f in 600:
		p.move_input=Vector2(0,1)
		await physics_frame
		maxy=maxf(maxy,p.global_position.y);climb+=1 if p.climbing else 0
	print(label," maxy",maxy," end",p.global_position," climbframes",climb)
	p.free();await physics_frame
func _init():
	_box(Vector3(0,-0.5,0),Vector3(40,1,40))
	_box(Vector3(0,1.5,-1),Vector3(6,3,2),true)
	await _run(1.8,0.69,"lilith stealth")
	await _run(1.8,1.15,"lilith")
	await _run(3.6,1.25,"zephyr")
	quit(0)
