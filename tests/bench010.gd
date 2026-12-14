extends "res://tests/run_tests.gd"
func run():
	fresh()
	seed(1010)
	call_guest(0)
	game.sequence=[1,2]
	game.spawn()
	game.spawn()
	tick(480)
	place()
	pour(150)
	game.cam.fov=75.
	game.cam.look_at(Vector3(2.69,1.12,3.15))
	game.set_process_input(false)
	game.testing=false
	var t0=Time.get_ticks_usec()
	var prev=0
	var samples=[]
	print("METAL ",RenderingServer.get_video_adapter_name()," ",RenderingServer.get_current_rendering_method()," ",root.get_texture().get_size())
	var next=5000000
	while true:
		await process_frame
		var now=Time.get_ticks_usec()
		var t=(now-t0)*.000001
		if t<3.:continue
		if prev:samples.append(now-prev)
		prev=now
		if now-t0<next:continue
		next+=2000000
		var seconds=samples.reduce(func(a,b):return a+b,0)/1000000.
		var sorted=samples.duplicate()
		sorted.sort()
		print("BENCH queue ",game.people.size()," n=",samples.size()," seconds=%.3f mean=%.2f fps p95=%.3f ms p99=%.3f ms"%[seconds,samples.size()/seconds,sorted[ceili(.95*samples.size())-1]/1000.,sorted[ceili(.99*samples.size())-1]/1000.])
		if t>=63:break
	check(game.people.size()==3 and game.o.ml==500,"same scene")
	game.free()
	quit(int(failed))
