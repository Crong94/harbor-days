extends SceneTree
## 오늘 목표 난이도 재기 (12-22). 알아채는 빠르기별로 스무 날을 돌려 목표마다 이룬 비율과 하루 별 수를 본다.
## 실행: Godot --headless --path . --script res://tools/goal_balance.gd -- <알아채는 초> [가장 작은 생선 cm=18] [가장 큰 생선 cm=22]
## 큰 생선은 굽는 시간이 길어 하트가 줄어든다. 작은 것과 큰 것(18~31)을 둘 다 재야 한다

func _init() -> void:
	var react := float(OS.get_cmdline_user_args()[0])
	var a := OS.get_cmdline_user_args()
	var lo := float(a[1]) if a.size() > 1 else 18.0
	var hi := float(a[2]) if a.size() > 2 else 22.0
	var got := {}
	var total := {}
	var stars := [0, 0, 0, 0]
	var waits: Array = []
	var hearts := 0
	var served := 0
	for day in range(3, 31):
		var d := DiningLogic.new()
		var box := []
		for i in 14:
			box.append({"id": ["bolak", "mangsang", "noraemi"][i % 3], "size": lo + (hi - lo) * float(i * 5 % 14) / 13.0, "day": day})
		d.setup(day, box, DayFlow.GUESTS)
		var t := 0.0
		while not d.is_over() and t < 300.0:
			d.autoplay(1.0 / 20.0, 0.35, react < 1.0, react)
			d.update(1.0 / 20.0)
			t += 1.0 / 20.0
		var n := 0
		for g in ServiceGoals.summary(d.goals, d):
			total[g.id] = int(total.get(g.id, 0)) + 1
			got[g.id] = int(got.get(g.id, 0)) + int(g.done)
			n += int(g.done)
		stars[n] += 1
		waits.append(d.guests.map(func(x): return float(x.get("order_wait", 0.0))).max())
		served += d.served.size()
		hearts += d.served.filter(func(x): return x.heart).size()
	waits.sort()
	var line := "생선 %.0f~%.0fcm, 알아챔 %.1f초 | 별 0~3개인 날 %s | 하트 %d/%d | 가장 늦은 주문(가운데, 큰쪽 1/4) %.1f, %.1f초 |" % [lo, hi, react, stars, hearts, served, waits[waits.size() / 2], waits[waits.size() * 3 / 4]]
	for k in total:
		line += " %s %d/%d" % [k, got[k], total[k]]
	print(line)
	quit()
