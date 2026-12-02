extends GutTest

var sanity_system

func before_each():
	sanity_system = SanitySystem.new()
	sanity_system.max_sanity = 100.0
	sanity_system._current_sanity = 100.0

func test_sanity_clamped_0_100():
	sanity_system.drain(150)
	assert_eq(sanity_system.get_sanity(), 0)
	
	sanity_system.restore(200)
	assert_eq(sanity_system.get_sanity(), 100)

func test_drain_and_restore():
	sanity_system.drain(30)
	assert_eq(sanity_system.get_sanity(), 70)
	
	sanity_system.restore(10)
	assert_eq(sanity_system.get_sanity(), 80)

func test_sanity_percent():
	sanity_system._current_sanity = 50
	assert_eq(sanity_system.get_sanity_percent(), 0.5)

func test_threshold_crossing():
	# Mock signal tracking
	var crossed_thresholds = []
	sanity_system.threshold_crossed.connect(func(threshold, descending):
		crossed_thresholds.append({"threshold": threshold, "descending": descending})
	)
	
	sanity_system.drain(30) # 100 -> 70, crosses 75
	assert_true(any(c["threshold"] == 75 and c["descending"] for c in crossed_thresholds))
	
	sanity_system.drain(30) # 70 -> 40, crosses 50
	assert_true(any(c["threshold"] == 50 and c["descending"] for c in crossed_thresholds))
	
	sanity_system.restore(40) # 40 -> 80, crosses 50, 75 ascending
	assert_true(any(c["threshold"] == 50 and not c["descending"] for c in crossed_thresholds))

func test_hallucination_triggered():
	var hallucinations = []
	sanity_system.hallucination_triggered.connect(func(type, intensity):
		hallucinations.append({"type": type, "intensity": intensity})
	)
	
	sanity_system.drain(60) # Crosses 75, 50, 25
	assert_gt(hallucinations.size(), 0)

func test_is_below_threshold():
	sanity_system._current_sanity = 60
	assert_true(sanity_system.is_below_threshold(75))
	assert_false(sanity_system.is_below_threshold(50))

func test_get_current_threshold():
	sanity_system._current_sanity = 80
	assert_eq(sanity_system.get_current_threshold(), 75)
	
	sanity_system._current_sanity = 60
	assert_eq(sanity_system.get_current_threshold(), 50)
	
	sanity_system._current_sanity = 30
	assert_eq(sanity_system.get_current_threshold(), 25)
	
	sanity_system._current_sanity = 10
	assert_eq(sanity_system.get_current_threshold(), 0)