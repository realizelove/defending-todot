extends Node2D

const TYPES = ["机枪塔","佣兵营","电磁塔","迫击炮"]
const COST = [60,80,100,120]
const REACH = [161,145,153,213]
const COLORS = ["ffbb52","98d684","65e9ed","ff8557"]
const FOES = ["拾荒者","疾行犬","铁甲兵","再生虫","狂徒","巨蜥","辐射巨兽"]
const HUES = ["8c3530","f9d36d","536076","ade83a","ec5432","8d5aad","c5ff45"]
const HP = [54,39,138,87,104,245,3600]
const SPEED = [54,104,38,58,82,35,27]
const PADS = [Vector2(165,280),Vector2(325,163),Vector2(425,364),Vector2(255,535),Vector2(620,447),Vector2(630,200),Vector2(815,300),Vector2(930,525),Vector2(1040,230),Vector2(1145,400)]
var road = Curve2D.new()
var towers = {}
var enemies = []
var effects = []
var hero = Vector2(575,325)
var goal = hero
var hero_cd = 0.0
var scrap = 260
var life = 20
var wave = 0
var queue = []
var timer = 0.0
var active = false
var selected = -1
var mode = 0
var cooldown = [0.0,0.0]
var allies = []
var paused = false
var speed = 1
var result = ""
var hint = "点选空地建塔 · 点击道路移动英雄"
var font = preload("res://SC.otf")
var terrain = Node2D.new()

func _ready():
	for p in [Vector2(-32,172),Vector2(191,172),Vector2(318,300),Vector2(123,456),Vector2(180,535),Vector2(459,535),Vector2(552,418),Vector2(552,222),Vector2(666,130),Vector2(820,130),Vector2(940,289),Vector2(787,458),Vector2(853,536),Vector2(1111,536),Vector2(1210,411),Vector2(1210,173)]:
		road.add_point(p)
	add_child(terrain)
	terrain.show_behind_parent = true
	terrain.draw.connect(paint_map)

func start():
	if active or wave >= 15:
		return
	wave += 1
	active = true
	timer = 0
	for i in range(6+wave):
		queue.append((i+wave)%mini(6,1+wave/2) if i%3 else mini(5,wave/3))
	if wave == 15:
		queue.insert(5,6)
	hint = "敌袭  /  " + FOES[queue[0]]

func tap(p):
	queue_redraw()
	if result:
		if Rect2(510,380,260,80).has_point(p):
			get_tree().reload_current_scene()
		return
	if p.y < 79:
		if p.x > 1170:
			paused = !paused
		elif p.x > 1050:
			speed = 3 if speed == 1 else 1
		return
	if paused:
		return
	if p.y >= 610:
		if p.x >= 1070:
			start()
		elif p.x >= 740:
			var choice = 1 if p.x < 905 else 2
			if mode == choice:
				mode = 0
				hint = "已取消"
				return
			mode = choice
			if cooldown[mode-1] > 0:
				mode = 0
			else:
				selected = -1
				hint = "点击目标区域 · 再点技能取消"
		elif selected >= 0:
			var k = int(p.x/185)
			if towers.has(selected):
				var t = towers[selected]
				if k == 0 and t.lv < 3 and pay(COST[t.k]*t.lv):
					t.spent += COST[t.k]*t.lv
					t.lv += 1
				elif k == 1:
					scrap += int(t.spent*0.7)
					towers.erase(selected)
					selected = -1
					hint = "已回收七成废料"
			elif pay(COST[k]):
				towers[selected] = {k=k,lv=1,cd=0.0,spent=COST[k],angle=0.0}
		return
	if mode:
		var at = road.get_closest_point(p)
		if mode == 1:
			blast(p,144,285)
			cooldown[0] = 32
		else:
			allies.append({p=at,time=16.0,cd=0.0})
			cooldown[1] = 25
		mode = 0
		hint = "技能已部署"
		return
	for i in PADS.size():
		if PADS[i].distance_to(p)<46:
			selected = i
			hint = "升级提高火力 · 点选地面移动英雄"
			return
	selected = -1
	goal = p
	hint = "英雄移动中"

func pay(n):
	if scrap < n:
		hint = "废料不足"
		return false
	scrap -= n
	return true

func _unhandled_input(e):
	if e is InputEventScreenTouch and e.pressed:
		tap(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index == 1:
		tap(e.position)

func target(p,r):
	var best = null
	for e in enemies:
		if e.hp>0 and p.distance_to(e.p)<=r and (best==null or e.d>best.d):
			best = e
	return best

func blast(p,r,damage):
	effects.append([p,p,"ffab39",0.32,r])
	for e in enemies:
		if e.p.distance_to(p)<=r:
			e.hp -= damage

func hit(p,e,dmg,col):
	e.hp -= dmg
	effects.append([p,e.p,col,0.12,0])

func guard(p,n,unit,dt):
	unit.cd -= dt
	var left = n
	for e in enemies:
		if left>0 and e.hp>0 and e.p.distance_to(p)<35 and not e.stop and e.k!=6:
			e.stop = true
			left -= 1
	if unit.cd<=0:
		var e = target(p,67)
		if e:
			hit(p,e,10*n,"aaffaa")
			unit.cd = 0.55

func tick(dt):
	for f in effects.duplicate():
		f[3] -= dt
		if f[3]<=0:
			effects.erase(f)
	for i in 2:
		cooldown[i] = maxf(0,cooldown[i]-dt)
	hero = hero.move_toward(goal,dt*240)
	if queue.size():
		timer -= dt
		if timer<=0:
			var k = queue.pop_front()
			var health = HP[k]*(1+wave*0.22)
			enemies.append({k=k,hp=health,cap=health,p=road.get_point_position(0),d=0.0,slow=0.0,stop=false})
			timer = 1.18-wave*0.044
	for e in enemies:
		e.stop = false
		e.slow -= dt
		if e.k==3:
			e.hp = minf(e.cap,e.hp+6*dt)
	hero_cd -= dt
	if hero_cd<=0:
		var mark = target(hero,144)
		if mark:
			hit(hero,mark,28,"ffffff")
			hero_cd = 0.48
	for a in allies.duplicate():
		guard(a.p,3,a,dt)
		a.time -= dt
		if a.time<=0:
			allies.erase(a)
	for i in towers:
		var t = towers[i]
		var p = PADS[i]
		if t.k==1:
			guard(road.get_closest_point(p),t.lv+1,t,dt)
			continue
		t.cd -= dt
		if t.cd>0:
			continue
		var mark = target(p,REACH[t.k]+12*t.lv)
		if mark==null:
			continue
		t.angle = (mark.p-p).angle()
		t.cd = [0.18,0,0.88,1.92][t.k]
		match t.k:
			0: hit(p,mark,(6+4*t.lv)*(0.55 if mark.k==2 else 1.0),COLORS[0])
			2:
				for other in enemies:
					if other.p.distance_to(mark.p)<84:
						hit(p,other,19*t.lv,COLORS[2])
						other.slow = 1.45
			3:
				hit(p,mark,0,COLORS[3])
				blast(mark.p,75+7*t.lv,52*t.lv)
	for e in enemies.duplicate():
		if e.hp<=0:
			scrap += 7+e.k
			enemies.erase(e)
			continue
		if not e.stop:
			e.d += SPEED[e.k]*dt*(0.5 if e.slow>0 else 1.0)
		e.p = road.sample_baked(e.d)
		if e.d>=road.get_baked_length():
			life = maxi(0,life-(20 if e.k==6 else 1))
			enemies.erase(e)
	if life<=0:
		result = "前哨站失守"
	elif active and queue.is_empty() and enemies.is_empty():
		active = false
		scrap += 30
		hint = "本波肃清  +30 · 准备下一波"
		if wave==15:
			result = "荒漠前哨站守住了"

func _process(dt):
	if not paused and not result:
		for i in speed:
			tick(minf(dt,0.05))
			if result:
				break
		queue_redraw()

const INK = "19232a"
const GOLD = "ffc05a"
func paint_map():
	var m = terrain
	m.draw_rect(Rect2(0,0,1280,720),Color("d69959"))
	var rng = RandomNumberGenerator.new()
	rng.seed = 71
	for i in 1550:
		var p = Vector2(rng.randf_range(0,1280),rng.randf_range(78,610))
		var size = rng.randf_range(2,16)
		m.draw_line(p,p+Vector2(size,-2),Color("b97442") if i%3 else Color("edb574"),2)
		if i%12==0:
			m.draw_circle(p,size,Color("995532"))
			m.draw_circle(p-Vector2(2,4),size*0.9,Color("b56c43"))
			m.draw_line(p-Vector2(size/2,6),p-Vector2(0,size),Color("f7bc75"),3)
	for pair in [[89,"f1b96c"],[79,"89553d"],[69,"ab7550"]]:
		m.draw_polyline(road.get_baked_points(),Color(pair[1]),pair[0],true)
		for p in road.get_point_count():
			m.draw_circle(road.get_point_position(p),pair[0]*0.5,Color(pair[1]))
	for i in range(0,int(road.get_baked_length()),17):
		var a = road.sample_baked(i)
		var b = road.sample_baked(i+9)
		var v = (b-a).normalized().orthogonal()*18
		for side in [-1,1]:
			m.draw_line(a+v*side,b+v*side,Color("875738"),4)
	for p in [Vector2(70,335),Vector2(728,360),Vector2(1045,420),Vector2(395,105)]:
		m.draw_rect(Rect2(p,Vector2(68,34)),Color("643e31"))
		m.draw_rect(Rect2(p-Vector2(4,7),Vector2(68,34)),Color("a34328"))
		for i in 7:
			m.draw_line(p+Vector2(4+i*9,-6),p+Vector2(4+i*9,26),Color("d46937"),4)

func label(x,y,s,size=21,col="fff2d7"):
	draw_string(font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(col))

func disk(p,r,c):
	draw_circle(p,r,Color(c),true,-1,true)

func button(x,w,title,sub,accent):
	draw_rect(Rect2(x+4,620,w-8,90),Color("31414a"))
	draw_rect(Rect2(x+4,620,w-8,4),Color(accent))
	label(x+17,659,title,24,accent)
	label(x+17,692,sub,18)

func squad(p,n):
	for j in n:
		var a = p+Vector2(13,0).rotated(TAU*j/n)
		disk(a,10,INK)
		disk(a-Vector2(0,3),7,COLORS[1])

func _draw():
	var base = Vector2(1210,173)
	disk(base,53,INK)
	disk(base,42,"50636a")
	label(1186,181,"基地",24)
	label(8,145,"入口 »",20,INK)
	for i in PADS.size():
		var p = PADS[i]
		if selected==i:
			var radius = 46
			if towers.has(i):
				var t = towers[i]
				radius = REACH[t.k]+12*t.lv if t.k!=1 else 46
			disk(p,radius,"fffbd733")
			draw_arc(p,radius,0,TAU,80,Color.WHITE,2,true)
		disk(p+Vector2(2,6),39,"693e2b")
		disk(p,38,GOLD if selected==i else "eed096")
		disk(p,33,INK)
		if not towers.has(i):
			label(p.x-14,p.y+11,"+",35,GOLD)
			continue
		var t = towers[i]
		var c = COLORS[t.k]
		disk(p,24,c)
		if t.k==1:
			squad(road.get_closest_point(p),t.lv+1)
			draw_rect(Rect2(p-Vector2(15,13),Vector2(30,25)),Color(INK))
			label(p.x-10,p.y+7,"营",20,c)
		elif t.k==2:
			disk(p,17,INK)
			draw_polyline([p+Vector2(6,-16),p+Vector2(-8,1),p+Vector2(8,1),p+Vector2(-6,16)],Color(c),5)
		else:
			var end = p+Vector2(39,0).rotated(t.angle)
			draw_line(p,end,Color(INK),11 if t.k==0 else 21)
			disk(p,14,INK)
			disk(end,5,c)
		label(p.x-10,p.y+35,"I".repeat(t.lv),16)
	for a in allies:
		squad(a.p,3)
		label(a.p.x,a.p.y-20,ceil(a.time),17)
	for e in enemies:
		var p = e.p
		var r = [14,11,18,14,16,21,37][e.k]
		if e.k==6:
			label(p.x-56,p.y-53,FOES[6],22,INK)
		for side in [-1,1]:
			disk(p+Vector2(side*r,cos(e.d/6)*4*side),r*0.42,INK)
		disk(p,r+2,INK)
		disk(p,r,HUES[e.k])
		disk(p,r*0.69,INK)
		draw_line(p-Vector2(r*0.45,0),p+Vector2(r*0.45,0),Color.CYAN if e.slow>0 else Color.RED,4)
		draw_rect(Rect2(p.x-r,p.y-r-10,r*2,5),Color(INK))
		draw_rect(Rect2(p.x-r,p.y-r-10,r*2*e.hp/e.cap,5),Color.GREEN_YELLOW)
	if hero!=goal:
		draw_dashed_line(hero,goal,Color.WHITE,2)
	disk(hero,21,"ffffff")
	disk(hero,18,"186085")
	label(hero.x-11,hero.y+8,"★",22)
	for f in effects:
		if f[4]:
			draw_arc(f[0],f[4]*(1-f[3]*2),0,TAU,48,Color(f[2]),6)
		else:
			draw_line(f[0],f[1],Color(f[2]),4)
	draw_rect(Rect2(0,0,1280,79),Color(INK))
	draw_rect(Rect2(0,610,1280,110),Color(INK))
	label(23,36,"废土防线",27,GOLD)
	label(24,63,"01   荒漠前哨站",17)
	label(213,48,"防线 %02d"%life,23,"ff9570")
	label(340,48,"废料 %d"%scrap,23,GOLD)
	label(498,48,"波次 %02d/15"%wave,22)
	label(664,47,hint,18)
	label(1082,49,"×%d"%speed,26)
	label(1188,49,"继续" if paused else "暂停",23)
	if towers.has(selected):
		var t = towers[selected]
		button(0,185,TYPES[t.k]+" "+str(t.lv),"升级  %d"%(COST[t.k]*t.lv) if t.lv<3 else "已满级",GOLD)
		button(185,185,"拆除","回收 %d"%int(t.spent*0.7),"ff9966")
		label(391,675,["快速单攻","驻兵拦截","群体减速","范围爆破"][t.k])
	else:
		for i in 4:
			button(i*185,185,TYPES[i],"◆  %d"%COST[i],COLORS[i])
	for i in 2:
		var state = "%d 秒"%ceil(cooldown[i]) if cooldown[i]>0 else ("选择落点" if mode==i+1 else "就绪")
		button(740+i*165,165,["空袭","援军"][i],state,"75e1eb")
	button(1070,210,"敌袭中" if active else "开始下一波","剩余 %d"%(queue.size()+enemies.size()) if active else "▶  出击",GOLD)
	if paused or result:
		draw_rect(Rect2(0,79,1280,531),Color("11191ee0"))
		label(454,333,result if result else "已暂停 · 点右上角继续",36,GOLD)
		if result:
			draw_rect(Rect2(510,380,260,80),Color("405866"))
			label(580,430,"重新部署",28)
