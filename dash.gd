extends Node2D

const LOGO := preload("res://dvd.svg")
const SHEET := preload("res://runner.png")
const PALETTE := [Color("ceffff"), Color("ff998e"), Color("a6ffb6"), Color("ffce74"),
	Color("aeafff"), Color("ff91d0"), Color("77e6ff"), Color("fff491")]
var ai := preload("res://planner.gd").new()
var frames: Array[Texture2D] = []
var clock := 0.0
var runner := Vector2.ZERO
var stride := 0.0
# Read each pose independently. Only remove the connected paper outside
# the silhouette, retaining the white hair ornaments, eyes and clothing.
func pose(sheet: Image, x: int, y: int) -> Texture2D:
	var tile := sheet.get_region(Rect2i(x-112,y-136,224,272))
	# Mask before resizing so narrow outlines stay closed.
	tile.convert(Image.FORMAT_RGBA8)

	var stack: Array[Vector2i] = [Vector2i.ZERO]
	var bounds := Rect2i(Vector2i.ZERO,tile.get_size())
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if not bounds.has_point(p): continue
		var c := tile.get_pixelv(p)
		if c.a == 0 or minf(c.r,minf(c.g,c.b)) < 0.63: continue
		tile.set_pixelv(p,Color.TRANSPARENT)
		for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			stack.append(p+d)
	tile = tile.get_region(tile.get_used_rect())
	tile.fix_alpha_edges()
	tile.resize(roundi(84.0*tile.get_width()/tile.get_height()),84,Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(tile)

func _ready() -> void:
	var sheet := SHEET.get_image()
	for y: int in [168,467,764,1065]:
		for x: int in [204,480,752]:
			frames.append(pose(sheet,x,y))
	resize_arena()
	get_viewport().size_changed.connect(resize_arena)

func resize_arena() -> void:
	var arena := get_viewport_rect().size
	if ai.arena != arena:
		ai = preload("res://planner.gd").new()
		ai.arena = arena
		clock = 0
	if clock==0: ai.plan()
	runner = ai.advance(clock)

func _process(delta: float) -> void:
	clock += delta
	runner = ai.advance(clock)
	stride += delta*(20 if ai.sprint else 10)
	queue_redraw()

func _draw() -> void:
	var span := ai.arena-2*ai.HALF
	var crossings := (ai.unfolded(clock)/span).floor()
	var tint: Color = PALETTE[int(crossings.x+crossings.y)%PALETTE.size()]
	var origin := ai.center(clock)
	if ai.kicking and clock>=ai.launch:
		var flight := clock-ai.launch
		var velocity := (ai.target-ai.kick_from)/ai.FLIGHT
		for i in [3,2,1]:
			var trail := origin-velocity*minf(flight,0.046*i)
			draw_texture_rect(LOGO,Rect2(trail-ai.HALF,ai.HALF*2),false,Color(tint,0.24/i))
	draw_texture_rect(LOGO,Rect2(origin-ai.HALF,ai.HALF*2),false,tint)
	if ai.recovering or (ai.kicking and clock-ai.launch>=0.35):
		scramble(origin+runner,clock-ai.launch)
		return
	if ai.kicking:
		boot_kick(origin+runner,clock-ai.launch)
		return
	if ai.upset:
		frustration(origin+runner,clampf(clock-ai.upset_at,0,ai.SULK))
		return
	if ai.dancing:
		victory(origin+runner,clampf(clock-ai.dance_at,0,ai.DANCE))
		return
	var dir := (ai.offset(ai.station+ai.heading)-ai.offset(ai.station)).normalized()
	var row := 0
	if dir.x < 0: row = 1
	elif dir.x > 0: row = 2
	elif dir.y < 0: row = 3
	var panic := clock-ai.panic_at
	var startled := panic < 0.14
	if startled:
		row = 0
	var col: int = [0,1,2,1][int(stride)%4]
	var tex := frames[row*3+col]
	var size := tex.get_size()
	var pos := origin+runner+Vector2.UP*absf(sin(stride*PI/2))*3
	if startled:
		pos.x += 2.0*sin(panic*108)
	if ai.sprint and not startled:
		# Pixel speed lines trail the feet in the logo's moving frame.
		var normal := dir.orthogonal()
		for i in 3:
			var phase := fmod(clock*6+i*0.33,1.0)
			var tail := pos-dir*(29+phase*27)+normal*(i-1)*10
			var ink := Color("80faff",0.85*(1.0-phase))
			draw_line(tail.round(),(tail-dir*(10+phase*12)).round(),ink,3)
	draw_texture_rect(tex,Rect2((pos-size/2).round(),size),false)
	if panic < 0.78:
		panic_marks(pos,panic)

func panic_marks(pos: Vector2, age: float) -> void:
	# Keep the reaction visible even when the runner hugs the ceiling.
	var side := 1 if runner.x>=0 else -1
	if pos.x<75: side = 1
	if pos.x>ai.arena.x-75: side = -1
	var lift := 9.0*sin(PI*minf(age/0.28,1.0))
	var at := pos+Vector2(side*44,maxf(-43-lift,7-pos.y))
	if age<0.54:
		var fade := clampf((0.54-age)/0.12,0,1)
		for i in 2:
			var p := (at+Vector2((i-0.5)*13,i*4)).round()
			var h := 19-i*4
			var shade := Color("f44643",fade)
			var gold := Color("ffed71",fade)
			for shift in [Vector2(2,3),Vector2.ZERO]:
				var ink := gold if shift==Vector2.ZERO else shade
				draw_rect(Rect2(p+shift,Vector2(7,h)),ink)
				draw_rect(Rect2(p+shift+Vector2(0,h+5),Vector2(7,6)),ink)
	# Two blue sweat beads flick off the hair as she races away.
	for i in 2:
		var f := (age-0.10-i*0.17)/0.49
		if f<0 or f>1: continue
		var p := (pos+Vector2(-side*(26+21*f),-22+35*f*f-12*sin(PI*f))).round()
		var blue := Color("47ceff",1-f*f)
		draw_rect(Rect2(p,Vector2(7,7)),blue)
		draw_rect(Rect2(p+Vector2(2,-4),Vector2(3,4)),blue)
		draw_rect(Rect2(p+Vector2(1,1),Vector2(3,3)),Color(1,1,1,blue.a))


# Six beats. Two skips, a full spin using all four rows, then a double kick.
func victory(anchor: Vector2, age: float) -> void:
	var beat := age/0.4
	var phase := fmod(beat,1.0)
	var hop := 4*phase*(1-phase)
	var spin := beat>=2 and beat<4
	var sway := sin(beat*PI)
	var outward := Vector2(0,signf(runner.y))
	if absf(runner.x)>204: outward = Vector2(signf(runner.x),0)
	var tangent := outward.orthogonal()
	var lift := (32.0 if spin else 22.0)*hop
	var pos := anchor + tangent*26*sway + outward*lift
	# Keep the whole pose inside the display, including on wide monitors.
	pos = pos.clamp(Vector2(43,52),ai.arena-Vector2(43,52))
	var row := 0
	if spin: row = [0,2,3,1,0][mini(4,int((beat-2)*2.5))]
	var col := 1 if hop<0.26 else (0 if sway>0 else 2)
	var tex := frames[row*3+col]
	var fade := clampf((ai.DANCE-age)*4,0,1)
	# Arcing confetti follows the moving logo.
	for i in 22:
		var f := (age-float(i%4)*0.055)/1.42
		if f<0 or f>1: continue
		var v := Vector2(sin(i*13.7)*163,-100-(i*37)%135)
		var p := anchor+v*f+Vector2.DOWN*217*f*f
		var ink: Color = PALETTE[i%PALETTE.size()]
		ink.a = 1-f*f
		draw_set_transform(p.round(),i+f*8)
		draw_rect(Rect2(-3,-5,6,10),ink)
	draw_set_transform(pos.round(),sway*0.24)
	draw_texture_rect(tex,Rect2(-tex.get_size()/2,tex.get_size()),false)
	draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		var a := fposmod(beat*0.5+side*0.25,1.0)
		var star := pos+Vector2(side*(52+12*a),-10-46*a)
		var r := roundf(12*sin(PI*a))
		if r>2:
			var ink := Color("ffe969",fade)
			draw_rect(Rect2(star.round()-Vector2(2,r),Vector2(4,2*r)),ink)
			draw_rect(Rect2(star.round()-Vector2(r,2),Vector2(2*r,4)),ink)
			draw_rect(Rect2(star.round()-Vector2(3,3),Vector2(6,6)),Color(1,1,1,fade))
	# A bouncing pixel heart above her head.
	var pixel := 4.0 if hop>0.5 else 3.0
	var heart := ["0110110","1111111","1111111","0111110","0011100","0001000"]
	var base := (pos-Vector2(3.5*pixel,58+6*pixel)).round()
	if outward.y>0: base += Vector2(54,48)
	for y in 6:
		for x in 7:
			if heart[y][x]=="1":
				var ink := Color("ff557e",fade)
				if y==1 and x==1: ink = Color("fff2ee",fade)
				draw_rect(Rect2(base+Vector2(x,y)*pixel,Vector2.ONE*pixel),ink)



func frustration(anchor: Vector2, age: float) -> void:
	var level := ai.temper
	var fade := clampf((ai.SULK-age)/0.23,0,1)
	var beat := age/(0.48-0.074*level)
	var phase := fmod(beat,1.0)
	var kick := sin(PI*phase) if beat<level else 0.0
	var shake := sin((17+8*level)*age)*minf(1,age*12)*clampf((1.2-age)*3,0,1)
	var lean := smoothstep(0.92,1.23,age)*fade
	var col := (0 if int(beat)%2==0 else 2) if kick>0.35 else 1
	var tex := frames[col]
	var pos := anchor+Vector2(shake*2*level,-kick*(4+5*level))
	if runner.y>120: pos.y = anchor.y+kick*4
	draw_set_transform(pos.round(),0.09*shake-0.13*lean,Vector2(1+0.06*lean,1-0.13*lean))
	var sz := tex.get_size()
	draw_texture_rect(tex,Rect2(-sz/2,sz),false,Color(1,1-0.12*(level-1)*fade,1-0.14*(level-1)*fade))
	var brow := Color("341d43")
	for side in [-1,1]:
		draw_line(Vector2(11*side,-13),Vector2(4*side,-10),brow,2.6)
	draw_rect(Rect2(-2,-2,4,2),Color("a54155"))
	draw_set_transform(Vector2.ZERO)

	# Four bent red strokes form a pulsing comic anger symbol.
	var sign_pos := pos+Vector2(47,-36-6*kick)
	var pulse := (0.32+0.31*level+0.14*sin(age*17))*minf(1,age*10)*fade
	if level==3:
		for j in 9:
			var f := fposmod(age*2.3+j*0.37,1.0)
			var p := pos+Vector2((-1 if j%2==0 else 1)*(34+9*sin(j*4.0)),30-88*f)
			draw_rect(Rect2(p.round(),Vector2(4,9)),Color(1,0.25+f*0.55,0.08,sin(f*PI)*fade))
	if pulse>0.01:
		for i in 4:
			draw_set_transform(sign_pos.round(),i*PI/2+0.18,Vector2.ONE*pulse)
			var stroke := PackedVector2Array([Vector2(4,-16),Vector2(5,-8),Vector2(8,-5),Vector2(16,-4)])
			draw_polyline(stroke,Color("ff423e"),6)
			draw_polyline(stroke,Color("ffaca1"),2)
		draw_set_transform(Vector2.ZERO)
	if level<2: return
	# Short puffs of steam drift from either side.
	for side in [-1,1]:
		var f := (age-(0.35 if side<0 else 0.72))/0.76
		if f<=0 or f>=1: continue
		var p := pos+Vector2(side*(27+34*f),-5-25*f*f)
		var ink := Color("ddf6ff",sin(PI*f))
		var unit := roundf(2*level+4*f)
		for cell in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]:
			draw_rect(Rect2(p.round()+cell*unit,Vector2.ONE*unit),ink)
		draw_rect(Rect2((p-Vector2(side*unit*2, -unit)).round(),Vector2(3,3)),ink)


func boot_kick(anchor: Vector2, age: float) -> void:
	# A short approach along the perimeter, followed by a planted side kick.
	if age < -0.37:
		var travel := ai.approach(clock-ai.depart+0.02)-runner
		var row := 0 if travel.y>0 else 3
		if absf(travel.x)>absf(travel.y): row = 2 if travel.x>0 else 1
		var pose_index: int = [0,1,2,1][int(stride*1.7)%4]
		var step := frames[row*3+pose_index]
		draw_texture_rect(step,Rect2(anchor.round()-step.get_size()/2,step.get_size()),false)
		return
	var side := signf(runner.x)
	var wind := smoothstep(-0.37,-0.12,age)*(1-smoothstep(-0.12,0,age))
	var hit := smoothstep(-0.12,0.0,age)*(1-smoothstep(0.10,0.30,age))
	var recoil := smoothstep(0.02,0.32,age)
	var pos := anchor+Vector2(side*(27*wind-8*hit),6*wind-14*hit)
	var tex := frames[4]
	draw_set_transform(pos.round(),side*(0.34*wind-0.54*hit+0.68*recoil),Vector2(side,1))
	draw_texture_rect(tex,Rect2(-tex.get_size()/2,tex.get_size()),false)
	draw_set_transform(Vector2.ZERO)
	if hit>0.04:
		# White stocking, striped ankle cuff and a navy outlined boot.
		var hip := pos+Vector2(side*6,17)
		var toe := hip+Vector2(-side*54*hit,16-7*hit)
		draw_line(hip,toe,Color("101933"),16)
		draw_line(hip,toe,Color("fff1df"),10)
		draw_line(hip.lerp(toe,0.52),toe,Color("5d87ef"),11)
		draw_line(hip.lerp(toe,0.68),toe,Color.WHITE,11)
		draw_set_transform(toe.round(),0,Vector2(side,1))
		draw_rect(Rect2(-11,-11,18,24),Color("101933"))
		draw_rect(Rect2(-8,-8,12,17),Color("5a8cff"))
		draw_rect(Rect2(-5,-7,8,12),Color.WHITE)
		draw_set_transform(Vector2.ZERO)
	if age>=0 and age<0.35:
		var f := age/0.35
		var point := ai.kick_from+ai.offset(ai.boot_station)+Vector2(-side*80,13)
		for i in 12:
			var ray := Vector2.RIGHT.rotated(i*TAU/12)
			var ink := Color("ffbc35" if i%2 else "fff8ba",1-f*f)
			draw_line(point+ray*(6+51*f),point+ray*(34+60*f-i%2*14),ink,6*(1-f)+1)
		draw_circle(point,15*(1-f),Color("fff596",1-f))


func scramble(anchor: Vector2, age: float) -> void:
	var side := signf(ai.offset(ai.boot_station).x)
	var run := age-ai.TUMBLE
	var pos := anchor
	var angle := 0.0
	var squash := 0.0
	var col := 1
	if run<0:
		angle = 0.68*(1-smoothstep(0.35,ai.TUMBLE,age))
	elif age<ai.CATCH:
		var cycle := run*19
		col = [0,1,2,1][int(cycle)%4]
		squash = 0.22*(1-smoothstep(0,0.11,run))
		pos.y += 42*squash-absf(sin(cycle*PI/2))*4
		angle = -0.28*smoothstep(0,0.13,run)
		# The little skid turns into a flurry of footsteps.
		for i in 5:
			var f := fposmod(run*3.5+i*0.2,1.0)
			var p := pos+Vector2(side*(26+57*f),30-17*f+i*3)
			var ink := Color("b3efff",0.8*(1-f))
			draw_rect(Rect2(p.round(),Vector2(8,5)*(1-f)),ink)
		for i in 3:
			var f := fposmod(run*4+i*0.31,1.0)
			var p := pos+Vector2(side*(35+40*f),-19+i*12)
			draw_line(p,p+Vector2(side*(30-12*f),0),Color("79eaff",1-f),3)
		if run<0.35:
			var p := pos+Vector2(side*32,-54)
			var ink := Color("ffda63",clampf((0.35-run)*10,0,1))
			draw_rect(Rect2(p.round(),Vector2(6,15)),ink)
			draw_rect(Rect2(p.round()+Vector2(0,18),Vector2(6,6)),ink)
	elif age<ai.LAND:
		var u := (age-ai.CATCH)/(ai.LAND-ai.CATCH)
		col = 0 if u<0.55 else 2
		angle = -0.28*cos(PI*u)
	else:
		var f := (age-ai.LAND)/(ai.READY-ai.LAND)
		squash = 0.18*sin(PI*f)
		pos.y += 42*squash
		angle = 0.28*(1-f)
		for s in [-1,1]:
			var p := anchor+Vector2(s*(22+20*f),38-10*f)
			draw_line(p,p+Vector2(s*10,-4),Color(1,1,1,1-f),3)
	var tex := frames[3+col]
	draw_set_transform(pos.round(),side*angle,Vector2(side*(1+squash*0.5),1-squash))
	draw_texture_rect(tex,Rect2(-tex.get_size()/2,tex.get_size()),false)
	draw_set_transform(Vector2.ZERO)
