extends GutTest

var horror_director

func before_each():
	horror_director = HorrorDirector.get_instance()
	horror_director.reset()

func test_horror_intensity_higher_at_night():
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.DAY)
	var day = horror_director.get_horror_intensity()
	
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.NIGHT)
	# Wait for intensity to update
	for i in range(10):
		horror_director._process(0.1)
	
	var night = horror_director.get_horror_intensity()
	assert_gt(night, day * 1.2)

func test_time_of_day_cycles():
	assert_eq(horror_director.get_time_of_day(), HorrorDirector.TimeOfDay.DAY)
	
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.NIGHT)
	assert_eq(horror_director.get_time_of_day(), HorrorDirector.TimeOfDay.NIGHT)
	assert_true(horror_director.is_night())
	
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.DUSK)
	assert_true(horror_director.is_dusk_or_night())

func test_trigger_event_adds_to_queue():
	var initial_queue_size = horror_director._event_queue.size()
	horror_director.trigger_event("jumpscare_mirror")
	
	# Event should be queued or activated
	var final_size = horror_director._event_queue.size() + horror_director._active_events.size()
	assert_gt(final_size, initial_queue_size)

func test_event_cooldown_prevents_spam():
	horror_director.trigger_event("jumpscare_mirror")
	horror_director.trigger_event("jumpscare_mirror")
	horror_director.trigger_event("jumpscare_mirror")
	
	# Should only have one due to cooldown
	var count = 0
	for event in horror_director._active_events:
		if event.get("id") == "jumpscare_mirror":
			count += 1
	for event in horror_director._event_queue:
		if event.get("id") == "jumpscare_mirror":
			count += 1
	
	assert_eq(count, 1)

func test_max_concurrent_events():
	# Fill up active events
	for i in range(horror_director._max_concurrent_events):
		horror_director._active_events.append({"id": "test_%d" % i, "intensity_bonus": 0.1})
	
	horror_director.trigger_event("jumpscare_mirror")
	
	# Should not activate new event when at max
	assert_eq(horror_director._active_events.size(), horror_director._max_concurrent_events)

func test_intensity_multiplier():
	horror_director.set_intensity_override(0.5)
	var mult = horror_director.get_intensity_multiplier()
	assert_eq(mult, 1.5)

func test_save_load():
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.NIGHT)
	horror_director.set_intensity_override(0.8)
	
	var save_data = horror_director.get_save_data()
	assert_true(save_data.has("time_of_day"))
	assert_true(save_data.has("horror_intensity"))
	
	horror_director.reset()
	horror_director.load_save_data(save_data)
	
	assert_eq(horror_director.get_time_of_day(), HorrorDirector.TimeOfDay.NIGHT)