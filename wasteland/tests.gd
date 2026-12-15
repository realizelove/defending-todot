extends SceneTree

var game
var failures = 0
func check(ok,what):
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func touch(x,y):
	var event = InputEventScreenTouch.new()
	event.position = Vector2(x,y)
	event.pressed = true
	game._unhandled_input(event)

func _initialize():
	run.call_deferred()

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	touch(165,280)
	touch(45,660)
	touch(45,660)
	touch(45,660)
	check(game.towers[0].lv==3 and game.scrap==20,"upgrade")
	touch(220,650)
	check(game.scrap==188 and game.towers.is_empty(),"sale")
	touch(313,320)
	game.tick(0.05)
	check(game.hero.x<575,"hero")
	touch(800,660)
	touch(150,170)
	check(game.cooldown[0]>0,"strike")
	touch(960,660)
	touch(110,150)
	check(game.allies.size()==1,"reinforce")
	touch(1200,45)
	touch(1170,660)
	check(game.wave==0,"pause")
	touch(1200,45)
	game.life = 1
	game.hero = Vector2(12,580)
	game.goal = game.hero
	game.allies.clear()
	game.start()
	for i in 2600:
		game.tick(0.04)
		if game.result:
			break
	check(game.life==0 and game.result!="","loss")
	game.free()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var seen = {}
	var stopped = false
	var plan = [0,1,2,3,5,4,6,7,8,9]
	for w in 15:
		for level in [1,2,3]:
			for i in plan:
				var k = [0,1,2,3,0,3,2,1,0,3][i]
				if game.towers.has(i) and game.towers[i].lv>=level:
					continue
				if game.scrap<game.COST[k]*maxi(1,level-1):
					continue
				game.tap(game.PADS[i])
				touch(40+185*(k if level==1 else 0),655)
		touch(1140,650)
		for j in 6000:
			game.tick(0.04)
			for e in game.enemies:
				seen[e.k] = true
				stopped = stopped or e.stop
			if not game.active or game.result:
				break
		print(w+1," life=",game.life," towers=",game.towers.size()," scrap=",game.scrap)
		check(not game.active,"wave %s"%(w+1))
		if game.result:
			break
	check(stopped and seen.size()==7,"interception and types")
	check(game.wave==15 and game.life>0 and game.result!="","win")
	print("failures=",failures)
	quit(int(failures>0))
