extends RefCounted

# State is (perimeter station, heading, arrival time). Stations are 84 px
# apart. A safe corner bounce opens a short dance between segments.
const HALF := Vector2(168, 74)

const STEP := 0.30
const BODY := Vector2(36, 48)
var arena := Vector2(1920,1080)
var station := 2
var heading := 1
var depart := 0.0
var duration := STEP
var sprint := false
var best := INF
var chosen := Vector2i.ZERO
var panic_at := -10.0

# The horizontal and vertical legs average 5.4 and 4.8 seconds.
# Eight horizontal reflections coincide with nine vertical ones.
const X_LEG := 5.4

const DANCE := 2.4
var dance_at := -10.0
var dancing := false

# Vary vertical speed at wall bounces. The two outer legs take a bit
# longer and the middle seven share the remaining time equally.
const CYCLE := 43.2
const SYNC := 13.2
const OUTER := 5.32
const INNER := (CYCLE-2*OUTER)/7
const MISS_LIMIT := 32.0
const SULK := 1.65
var upset := false
var upset_at := -10.0
var temper := 0
var kicking := false
var launch := -10.0
var kick_from := Vector2.ZERO
var target := Vector2.ZERO
var boot_station := 0
var run_steps := 0
var time_shift := 0.0
var mirror := Vector2.ZERO
const WINDUP := 1.05
const FLIGHT := 0.75

func begin_kick() -> void:

	duration = WINDUP+FLIGHT
	launch = depart+WINDUP
	kick_from = center(launch)
	kicking = true
	var bottom := center(upset_at).y > arena.y/2
	var left := center(upset_at).x < arena.x/2
	target = Vector2(HALF.x if left else arena.x-HALF.x, arena.y-HALF.y if bottom else HALF.y)
	boot_station = (6 if bottom else 7) if left else (15 if bottom else 14)
	run_steps = posmod(boot_station-station+8,16)-8

func approach(age: float) -> Vector2:
	var steps := absf(run_steps)*clampf(age/0.68,0,1)
	var i := station+signi(run_steps)*floori(steps)
	return offset(i).lerp(offset(i+signi(run_steps)),fmod(steps,1.0))

# Positions are relative to the logo except while the runner is airborne
# or chasing it. During those phases she moves independently in screen space.
const TUMBLE := 0.45
const CATCH := 1.35
const LAND := 1.98
const READY := 2.10
var recovering := false

func recovery_offset(t: float) -> Vector2:
	var age := t-launch
	var foot := offset(boot_station)
	var sx := signf(foot.x)
	var sy := signf(foot.y)
	var start := kick_from+foot
	var skid := start+Vector2(116*sx,52)
	if age<TUMBLE:
		var f := clampf(age/TUMBLE,0,1)
		var world := start.lerp(skid,f)
		world.y -= 4*96*f*(1-f)
		return world-center(t)
	var edge := Vector2(sx*252,sy*24)
	if age<CATCH:
		# Intercept the rebounding edge, accelerating after the skid.
		var span := arena-2*HALF
		var inward := Vector2(sx*span.x/X_LEG,sy*span.y/OUTER)
		var intercept := target+inward*(CATCH-FLIGHT)+edge
		var f := smoothstep(TUMBLE,CATCH,age)
		return skid.lerp(intercept,f)-center(t)
	# Spring past the outer corner, then land on the safe horizontal edge.
	var landing := Vector2(42*sx,126*sy)
	var u := clampf((age-CATCH)/(LAND-CATCH),0,1)
	var x := lerpf(edge.x,landing.x,smoothstep(0.22,1.0,u))
	var y := lerpf(edge.y,landing.y,u)+sy*4*94*u*(1-u)
	return Vector2(x,y)

func rebound() -> void:
	# Resume normal reflections from the actual corner, moving inward.
	time_shift = depart-SYNC
	mirror = Vector2(1 if target.x==HALF.x else 0,1 if target.y==HALF.y else 0)
	station = {6: 3, 7: 10, 15: 2, 14: 11}[boot_station]
	kicking = false
	temper = 0

func vertical_phase(t: float) -> float:
	var cycle := floorf((t-SYNC)/CYCLE)
	var u := t-SYNC-cycle*CYCLE
	var n := 3.0+9.0*cycle
	if u<OUTER: return n+u/OUTER
	if u<CYCLE-OUTER: return n+1+(u-OUTER)/INNER
	return n+9-(CYCLE-u)/OUTER

func unfolded(t: float) -> Vector2:
	var local := t-time_shift
	return (arena-2*HALF)*(Vector2(3.0+(local-SYNC)/X_LEG,vertical_phase(local))+mirror)

# Compare the nearest pair of physical contact times. Only react once,
# at the second reflection, with the logo already moving away.
func contact_between(start: float, finish: float) -> int:
	start -= time_shift
	finish -= time_shift
	var tx := SYNC+roundf((finish-SYNC)/X_LEG)*X_LEG
	var n := roundi(vertical_phase(finish))-3
	var k := posmod(n,9)
	var ty := SYNC+floorf(n/9.0)*CYCLE
	if k>0: ty += OUTER+(k-1)*INNER
	var contact := maxf(tx,ty)
	if contact<=start+0.00001 or contact>finish+0.00001: return 0
	if absf(tx-ty)<0.00001: return 2
	var p := center(tx+time_shift)
	var gap := minf(p.y,arena.y-p.y)-HALF.y
	return 1 if gap<=MISS_LIMIT else 0

func center(t: float) -> Vector2:
	if kicking and t>=launch:
		return kick_from.lerp(target,clampf((t-launch)/FLIGHT,0,1))
	var p := unfolded(t)
	var span := arena - 2*HALF
	return HALF + Vector2(pingpong(p.x,span.x),pingpong(p.y,span.y))

func offset(i: int) -> Vector2:
	i = posmod(i,16)
	if i < 5: return Vector2(-210+84*i,-126)
	if i < 8: return Vector2(210,-126+84*(i-5))
	if i < 13: return Vector2(210-84*(i-8),126)
	return Vector2(-210,126-84*(i-13))

func clearance(p: Vector2) -> float:
	var gap := p.min(arena-p)-BODY
	return minf(gap.x,gap.y)

# Forward GOAP search. Goal: stay clear through the horizon and finish
# with room to maneuver. Prefer a steady walk, then a sprint, then a turn.
func search(i: int, facing: int, t: float, cost: float, first: Vector2i) -> void:
	if cost >= best: return
	if t-depart >= 1.19:
		if clearance(center(t)+offset(i)) >= 48:
			best = cost
			chosen = first
		return
	for direction: int in [facing,-facing]:
		for pace: int in ([2,1] if t-panic_at < 0.74 else [1,2]):
			var escaping := t-panic_at < 0.74
			var price := cost + (1.0 if pace==1 else 1.34)
			if escaping and pace==1: price += 5.0
			if facing!=direction: price += 2.0 if t==panic_at else 5.0
			if price >= best: continue
			var dt := STEP/pace
			var next := i+direction
			var margin := INF
			for k in range(1,11):
				var f := k*0.1
				var p := center(t+f*dt)+offset(i).lerp(offset(next),f)
				margin = minf(margin,clearance(p))
			if margin < 13: continue
			var action := Vector2i(direction,pace) if first==Vector2i.ZERO else first
			search(next,direction,t+dt,price+maxf(0,45-margin)*0.022,action)

# Predict where a normal walk would pinch the runner against a wall.
func danger_ahead() -> bool:
	for k in range(1,21):
		var steps := k*0.1
		var i := station+heading*floori(steps)
		var rel := offset(i).lerp(offset(i+heading),fmod(steps,1.0))
		if clearance(center(depart+steps*STEP)+rel) < 24:
			return true
	return false

func plan() -> void:
	if depart-panic_at >= 1.05 and danger_ahead():
		panic_at = depart
	best = INF
	chosen = Vector2i.ZERO
	search(station,heading,depart,0,Vector2i.ZERO)
	if chosen.x == 0: chosen = Vector2i(-heading,2)
	heading = chosen.x
	sprint = chosen.y == 2
	duration = STEP/chosen.y

func advance(t: float) -> Vector2:
	while t+0.000001 >= depart+duration:
		var last := depart
		depart += duration
		if upset and temper==3:
			upset = false
			begin_kick()
			continue
		if kicking:
			rebound()
			recovering = true
			duration = READY-FLIGHT
			continue
		if not dancing and not upset and not recovering:
			station = posmod(station+heading,16)
		var event := 2 if recovering else contact_between(last,depart)
		recovering = false
		dancing = event==2
		upset = event==1
		if dancing:
			dance_at = depart
			sprint = false
			duration = DANCE
		elif upset:
			upset_at = depart
			temper += 1
			sprint = false
			duration = SULK
		else:
			plan()
	if recovering or (kicking and t>=launch): return recovery_offset(t)
	if kicking: return approach(t-depart)
	if dancing or upset: return offset(station)
	return offset(station).lerp(offset(station+heading),(t-depart)/duration)
