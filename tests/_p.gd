extends SceneTree
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for k in 10: await process_frame
	main.start_game(3); main.ready_t=0
	for k in 4: await process_frame
	for lap in 3:
		var g = main.ses.game
		g.grid.fill(0)
		for r in 20:
			for c in 10:
				if c!=9: g.grid[r*10+c]=1+(r*3+c)%7
		g.cur=0; g.rot=1; g.px=7; g.py=20
		main.ses.clock+=500
		var t=Time.get_ticks_usec()
		main.ses.press("hard")
		print("press(hard)+kaboom ",Time.get_ticks_usec()-t)
		while not main.ses.pending.is_empty() and main.ses.hitstop>0: await process_frame
		t=Time.get_ticks_usec()
		main.ses._start_blast()
		print("start_blast ",Time.get_ticks_usec()-t, " used ", main.ses.blast.used)
		t=Time.get_ticks_usec(); main.ses.blast.tick(1.0/120); main.ses.blast.t=0.5; print("tick1 ",Time.get_ticks_usec()-t)
		t=Time.get_ticks_usec(); main.ses.blast.tick(1.0/120); print("tick steer ",Time.get_ticks_usec()-t)
		t=Time.get_ticks_usec(); main.view._stack(0.016); print("view stack ",Time.get_ticks_usec()-t)
		for k in 30: await process_frame
		t=Time.get_ticks_usec(); main.ses._blast_over(); print("over ",Time.get_ticks_usec()-t)
		for k in 200: await process_frame
	quit()
