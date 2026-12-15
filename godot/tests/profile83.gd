extends Node

func run(world, path: String):
	var k = world.player
	var p = world.pixel
	k.set_physics_process(false)
	var rows := []
	for mode in ["classic","kira","pixel","both","emotion","half","frozen","rigid","single_material","culling","no_cast","high","high_no_cast","both_again","classic_again"]:
		k.set_beta_character(false,false)
		p.set_beta_character(false,false)
		await get_tree().process_frame
		k.set_beta_character(not mode.begins_with("classic") and mode != "pixel", false)
		p.set_beta_character(not mode.begins_with("classic") and mode != "kira", false)
		world._apply_graphics_profile(2 if mode.begins_with("high") else 1)
		k.anim_player.play("Walk")
		p.set_emotion_state("speaking" if mode == "emotion" else "idle")
		var mat := StandardMaterial3D.new()
		var surfaces := 0
		var transparent := 0
		var double := 0
		for model in [k.motion_pose,p]:
			for mesh in model.find_children("*","MeshInstance3D",true,false):
				for i in mesh.mesh.get_surface_count():
					surfaces += 1
					var m = mesh.get_active_material(i)
					if m is BaseMaterial3D:
						if mode == "culling":
							m = m.duplicate()
							m.cull_mode = BaseMaterial3D.CULL_BACK
							mesh.set_surface_override_material(i,m)
						if m.transparency: transparent += 1
						if m.cull_mode == BaseMaterial3D.CULL_DISABLED: double += 1
				if mode == "single_material": mesh.material_override = mat
				if mode.ends_with("no_cast"): mesh.cast_shadow = 0
				if mode == "rigid": mesh.skeleton = NodePath("")
		for a in [k.anim_player,p.animator]:
			if mode in ["half","frozen","rigid"]: a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		await get_tree().create_timer(1.0).timeout
		var start := Time.get_ticks_usec()
		var count := 0
		var draws := 0
		var elapsed := 0.0
		while elapsed < 3.0:
			await RenderingServer.frame_post_draw
			count += 1
			elapsed = (Time.get_ticks_usec()-start)/1e6
			draws += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			if mode == "half" and count%2 == 0:
				for a in [k.anim_player,p.animator]: a.advance(2*get_process_delta_time())
		var row := {"mode":mode,"fps":count/elapsed,"ms":elapsed*1000/count,"world_draws":float(draws)/count,"surfaces":surfaces,"alpha":transparent,"double":double}
		rows.append(row)
		print(JSON.stringify(row))
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(JSON.stringify(rows,"  "))
		file.close()
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.rows="+JSON.stringify(rows),true)
	if OS.has_feature("web"): return
	get_tree().quit()
