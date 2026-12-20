extends SceneTree

var failures := 0
const TEST_SAVE := "user://prototype-test-save.sqlite"
const TEST_LEGACY := "user://prototype-test-legacy.json"
const MIGRATION_SAVE := "user://prototype-test-migration.sqlite"


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	game.save_game.path = TEST_SAVE
	game.save_game.legacy_path = TEST_LEGACY
	for path in [TEST_SAVE, TEST_SAVE + "-journal", TEST_LEGACY, MIGRATION_SAVE, MIGRATION_SAVE + "-journal", V1_SAVE, V1_SAVE + "-journal", V2_SAVE, V2_SAVE + "-journal"]:
		if FileAccess.file_exists(path):
			push_error("Refusing to overwrite an existing prototype test file: " + path)
			quit(1)
			return
	root.add_child(game)
	# Patrols are tested on their own; elsewhere they would make rides unpredictable.
	game.police.chances = [1.0]
	menu_StartupAndHelp_PausesGame(game)
	new_game_Started_EnablesGameplay(game)
	new_game_StationaryAtHome_RemainsSafeFromPassingTraffic(game)
	driveway_AcceleratingWithoutMerging_StopsAndCanStillMerge(game)
	load_game_SavedInDriveway_RestoresSafeStartingPosition(game)
	complete_leg_WaitingAtWork_RemainsSafeFromSpawnedTraffic(game)
	physics_process_Accelerating_ReachesTopSpeedQuickly(game)
	save_game_AtNewTopSpeed_RestoresSpeed(game)
	route_LocalSections_ContainMoreHouses(game)
	route_LocalSections_DisplayTwentyDistinctHouseDesigns(game)
	house_mesh_GeneratedTriangles_HaveConsistentFaceWinding(game)
	route_UpdateView_CullsCorrectlyAfterLongJumps(game)
	route_UpdateView_ReusesHousesAcrossRoute(game)
	section_at_RouteBoundaries_ReturnsExpectedSections(game)
	route_CornersAndReturn_GivesContinuousPathAndCorrectDirections(game)
	route_AdditionalResidentialTurns_ChangeDirectionAndGuideBothWays(game)
	route_HighwayBends_AreGentleAndContinuous(game)
	route_HighwaySection_HasThreeLanesAndMedian(game)
	build_scenery_PlantedTrees_KeepRoadsClearAndStayStable(game)
	update_view_MovingAlongRoute_AnchorsGroundTextures(game)
	update_lighting_ReturnLeg_SwitchesToNight(game)
	orient_sky_RouteTurns_KeepsSunFixedToRoute(game)
	route_IndustrialBuildings_UseTwentyStableRandomDesigns(game)
	road_name_at_RealRoute_FollowsRoadsInOrder(game)
	route_Headings_MatchRealCompassDirections(game)
	build_Landmarks_AppearAtTheirRealPlaces(game)
	build_RoadsideBuildings_StayClearOfTheRoad(game)
	physics_process_InsideTunnel_KeepsBikeInItsTube(game)
	create_menu_Help_CreditsOpenStreetMap(game)
	on_ramp_EnteringHighway_ConnectsAndSavesInBothDirections(game)
	route_ExitRamp_DivergesFromHighway(game)
	exit_EnteringAndRejoining_BothDirectionsRemainDrivable(game)
	steering_OppositeLanes_AllowsWrongWayInBothDirections(game)
	traffic_LanePlacement_VariesWithinLanes(game)
	traffic_MixedVehicles_AppearInBothDirections(game)
	traffic_MixedVehicleCollisions_RestartBothLegs(game)
	traffic_TruckAndMotorcycle_UseAppropriateCollisionSizes(game)
	traffic_OncomingCollision_CrashesInBothDirections(game)
	update_traffic_HighwayRide_AddsVehiclesWithoutOverlaps(game)
	update_traffic_HighwayJam_CrawlsAndLeavesFilteringGap(game)
	update_traffic_VehicleBehindSlowRider_FollowsWithoutCrashing(game)
	roll_jams_ManyRides_CongestsOnlySomeOfThem(game)
	signals_RedPhase_StopsTrafficAndMovesCrossCars(game)
	cross_traffic_IntersectionCollision_RestartsLeg(game)
	crash_Impact_ShowsWreckBeforeRestartingBothLegs(game)
	load_game_DuringCrash_RestoresRestartedLeg(game)
	riding_audio_DrivingBrakingCrashAndMenu_UpdatesPlayback(game)
	riding_audio_AutomaticShifts_ChangesEngineRevs(game)
	mirrors_GameRunning_RenderFromBehindBike(game)
	mirrors_BottomLayout_AvoidsSpeedometerAndMobileControls(game)
	speedometer_UpdatedSpeed_DisplaysCurrentValue(game)
	physics_process_AcceleratingAndSteering_AdvancesBike(game)
	unhandled_input_HighwayCheat_SkipsToOnRampInBothDirections(game)
	unhandled_input_HighwayCheatWhilePausedOrCrashed_DoesNothing(game)
	unhandled_input_InvincibleCheat_PreventsCrashesUntilRepeated(game)
	unhandled_input_InvincibleCheatWhilePaused_DoesNothing(game)
	complete_leg_RoundTrip_EndsAtHome(game)
	physics_process_ReachingDestination_RiderWalksInsideOnBothLegs(game)
	start_arrival_ClosedDuringScene_SavesCompletedLeg(game)
	unhandled_input_AcceptDuringArrival_SkipsScene(game)
	restart_DuringArrival_ReturnsToTheRide(game)
	load_game_FinishedCommute_ShowsBikeAtHome(game)
	update_traffic_CollisionDuringReturn_RestartsReturnLeg(game)
	save_game_ProgressAfterReopen_RestoresCommute(game)
	save_in_background_SeveralRequests_KeepsLatestProgress(game)
	save_in_background_DuringRide_DoesNotChangeProgressBeingWritten(game)
	save_in_background_InvalidDestination_ReportsErrorToPlayer(game)
	save_OlderBackgroundSavePending_KeepsNewerProgress(game)
	exit_tree_BackgroundSavePending_FinishesSaving(game)
	save_game_InvalidDestination_ReportsError(game)
	load_game_LegacyJson_MigratesWithoutDeletingOriginal(game)
	load_game_InvalidLegacy_ReportsErrorWithoutCreatingDatabase(game)
	fine_for_ExcessSpeedBands_ChargesMoreForMoreSpeed(game)
	patrol_spots_BothDirections_AvoidJunctionsRampsExitsBridgeAndTunnel(game)
	reset_ManyLegs_HasZeroToTwoPatrolsAndNoneIsMostCommon(game)
	update_SpeedingPastPatrol_StartsChaseWithFineForTheExcess(game)
	update_SpeedingWithinToleranceOrSlowedDown_DoesNotStartChase(game)
	update_JumpPastPatrol_DoesNotStartChase(game)
	update_RiderStops_CaughtWithTheNormalFine(game)
	update_RiderKeepsRidingWithPoliceBehind_CaughtEvadingForDoubleFine(game)
	update_Chase_PatrolPullsInBehindRiderOnTheirLine(game)
	update_RiderFarFasterThanPolice_EscapesByTheLead(game)
	update_RiderMatchingPoliceSpeed_EscapesWhenTimeRunsOut(game)
	update_PoliceMotorcycleChasing_IsHarderToOutrunThanCar(game)
	update_PoliceMotorcycleChasing_FlatOutFromAnyPassingSpeedEscapesOn600AndUp(game)
	update_TimeRunsOutWithPoliceInRange_CaughtEvadingNotEscaped(game)
	restart_DuringChase_ChargesDoubleFine(game)
	on_police_escaped_FewSecondsLater_ClearsMessageButNotSaveError(game)
	physics_process_SpeedingPastPatrolThenStopping_PaysFineAndPausesRide(game)
	physics_process_PolicePatrolAbsent_NeverStartsChase(game)
	start_arrival_ChaseInProgress_FinesDoubleAndStillPaysWage(game)
	start_arrival_CleanRoundTrip_PaysWageOnceAtHome(game)
	start_arrival_CrashedDuringTheDay_PaysNoWage(game)
	crash_Impact_ChargesRepairsButNeverBelowZero(game)
	crash_DuringChase_EndsChaseAndOnlyChargesRepairs(game)
	on_police_caught_FineLargerThanMoney_TakesOnlyWhatThereIs(game)
	show_menu_WithAndWithoutGame_OffersRestartAndMotorcycles(game)
	buy_bike_NotAffordableOrOutOfOrder_KeepsMoneyAndBikes(game)
	buy_bike_Affordable_SpendsSavesAndRidesIt(game)
	buy_bike_SaveFails_UndoesThePurchase(game)
	buy_bike_DuringChase_IsRefused(game)
	ride_bike_OwnedAndUnownedBikes_SwitchesOnlyToOwned(game)
	physics_process_EachBike_ReachesItsOwnTopSpeed(game)
	sync_gear_FasterBike_ShiftsAtScaledSpeeds(game)
	new_game_AfterEarningAndBuying_WipesMoneyAndBikesButRestartKeepsThem(game)
	save_game_MoneyAndBikes_SurviveReload(game)
	save_game_InvalidMoneyOrBikes_ReportsError(game)
	load_game_Version1Database_UpgradesKeepingProgress(game)
	update_gear_Upshift_DropsSpeedALittleWithoutShiftingBack(game)
	physics_process_Crash_AmbulanceCollectsTheRiderThenLeaves(game)
	ambulance_CrashRoute_MoveAroundNearbyTraffic(game)
	ambulance_Built_StandsOnTheRoadWithFlashingBeacons(game)
	patrol_vehicle_CarAndMotorcycle_FlashTheSameBeaconsUpCloseAndFarAway(game)
	police_reset_ManyLegs_UsesBothCarsAndMotorcycles(game)
	load_game_Version2Database_UpgradesWithDefaultPaint(game)
	new_game_ChosenPaint_IsAppliedToEveryBikeAndSaved(game)
	new_game_PaintPanel_StartsTheGameInTheChosenPaint(game)
	save_game_InvalidPaint_ReportsError(game)
	load_game_CorruptSave_ReportsError(game)
	game.engine_audio.stop()
	game.brake_audio.stop()
	game.crash_audio.stop()
	game.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	for path in [TEST_SAVE, TEST_SAVE + "-journal", TEST_LEGACY, MIGRATION_SAVE, MIGRATION_SAVE + "-journal", V1_SAVE, V1_SAVE + "-journal", V2_SAVE, V2_SAVE + "-journal"]:
		if FileAccess.file_exists(path):
			var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			_check(err == OK, "Test save is removed")
	if failures == 0:
		print("Prototype checks passed.")
	quit(1 if failures else 0)


func section_at_RouteBoundaries_ReturnsExpectedSections(game: Node) -> void:
	_check(game.section_at(0.0) == "Local roads", "Route starts on local roads")
	_check(game.section_at(1199.0) == "Local roads", "Local section ends at 1200 m")
	_check(game.section_at(1200.0) == "Highway", "Highway starts at 1200 m")
	_check(game.speed_limit_at(1200.0) == 100, "Highway limit is 100 km/h")
	_check(game.section_at(6300.0) == "Commercial area", "Commercial section starts at 6300 m")
	_check(game.speed_limit_at(6300.0) == 60, "Commercial limit is 60 km/h")
	_check(game.speed_limit_at(4600.0) == 80, "The Legacy Way limit is 80 km/h")
	_check(game.speed_limit_at(6700.0) == 50, "Inner-city back streets are limited to 50 km/h")


func route_CornersAndReturn_GivesContinuousPathAndCorrectDirections(game: Node) -> void:
	var route: Node = game.route
	_check("TURN LEFT" in route.guidance(280.0, false) and "Collingwood Drive" in route.guidance(280.0, false), "Outbound turn is signposted")
	_check("TURN RIGHT" in route.guidance(470.0, true) and "Eagle Street" in route.guidance(470.0, true), "Return direction reverses the turn")
	_check("FOLLOW THE LEFT" in route.guidance(325.0, false), "Turn guidance remains visible during the bend")
	_check("FOLLOW THE RIGHT" in route.guidance(325.0, true), "Return guidance remains visible during the bend")
	_check(absf(route.heading_at(375.0) - route.heading_at(299.0)) > 1.0, "The road changes heading through a corner")
	for boundary in [300.0, 325.0, 450.0, 1200.0, 6300.0]:
		_check(route.point_at(boundary - 0.01).distance_to(route.point_at(boundary + 0.01)) < 0.03, "Route is continuous at %s m" % boundary)
	_check(route.light_red.size() > 0 and route.light_green.size() == route.light_red.size(), "Signalised intersections have working signal meshes")


func route_AdditionalResidentialTurns_ChangeDirectionAndGuideBothWays(game: Node) -> void:
	var route: Node = game.route
	for turn in route.TURNS:
		var start: float = turn.start
		var end: float = start + turn.length
		var change: float = angle_difference(route.heading_at(start - 1.0), route.heading_at(end))
		_check(absf(change - deg_to_rad(turn.angle)) < 0.02, "The road turns by the angle of the real street corner")
		for returning in [false, true]:
			var left: bool = (turn.angle > 0.0) != returning
			var direction := "LEFT" if left else "RIGHT"
			var before: float = end + 10.0 if returning else start - 10.0
			_check("TURN " + direction in route.guidance(before, returning), "The new turn is signposted in both directions")
			_check("FOLLOW THE " + direction in route.guidance((start + end) / 2.0, returning), "Turn guidance remains visible through the new corner")
		for boundary in [start, start + route.STEP, end]:
			_check(route.point_at(boundary - 0.01).distance_to(route.point_at(boundary + 0.01)) < 0.03, "New residential turns have a continuous centerline")
			var pavement := false
			for child in route.sections[int(boundary / route.STEP)].get_children():
				if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size == Vector3(11, 0.2, 11):
					pavement = true
			_check(pavement, "Pavement connects the sections through each tight turn")


func route_HighwaySection_HasThreeLanesAndMedian(game: Node) -> void:
	var section: Node3D = game.route.sections[80]
	var carriageways: Array = []
	var stripes: Array = []
	for child in section.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			if is_equal_approx(child.mesh.size.x, 10.8):
				carriageways.append(child.position.x)
			if is_equal_approx(child.mesh.size.x, 0.12):
				stripes.append(child.position.x)
	carriageways.sort()
	_check(carriageways.size() == 2 and is_equal_approx(carriageways[1] - carriageways[0] - 10.8, 5.2), "Highway carriageways have a 5.2 m median")
	_check(stripes.size() == 4, "Each carriageway has two lane separators")
	_check(is_equal_approx(game.route.carriage_offset(2000.0, false), -game.route.carriage_offset(2000.0, true)), "Return trip uses the opposite carriageway")


func build_scenery_PlantedTrees_KeepRoadsClearAndStayStable(game: Node) -> void:
	var trees: Array[Vector3] = game.route.tree_positions
	_check(trees.size() > 500, "Trees line the route")
	var clear := true
	for tree in trees:
		for i in game.route.points.size():
			var start: float = i * game.route.STEP
			var highway: bool = start > game.route.LOCAL_END and start < game.route.HIGHWAY_END
			# Exit roads reach 26 m from the centre; local kerbs end within 6 m.
			if Vector2(tree.x - game.route.points[i].x, tree.z - game.route.points[i].z).length() < (26.0 if highway else 6.0):
				clear = false
	_check(clear, "No tree grows on any part of the road")
	var holder := Node3D.new()
	root.add_child(holder)
	var other: Node3D = load("res://src/route.gd").new()
	holder.add_child(other)
	other.build()
	_check(trees == other.tree_positions, "The scenery stays the same on subsequent rides")
	holder.queue_free()


func update_view_MovingAlongRoute_AnchorsGroundTextures(game: Node) -> void:
	var road: ShaderMaterial = game.Surfaces.ground_material(game.Surfaces.Ground.ASPHALT)
	for returning in [false, true]:
		for distance in [60.0, 1500.0, 7200.0]:
			game.route.update_view(distance, returning, 0.0)
			var anchor: Transform3D = road.get_shader_parameter("world_to_route")
			var at := Vector3(12.0, 0.0, -30.0)
			_check((anchor * (game.world.transform * at)).distance_to(at) < 0.01, "Road texture stays fixed to the route while moving")
	game._update_chunks()


func update_lighting_ReturnLeg_SwitchesToNight(game: Node) -> void:
	var was_returning: bool = game.returning
	for returning in [true, false]:
		game.returning = returning
		game._update_lighting()
		_check(game.headlight.visible == returning, "The headlight is only used at night")
		_check(game.route.light_pools.size() > 0 and game.route.light_pools[0].visible == returning, "Street lights only shine at night")
		_check(is_equal_approx(game.Surfaces.sky_material().get_shader_parameter("night"), 1.0 if returning else 0.0), "The sky matches the time of day")
	game.returning = was_returning
	game._update_lighting()


func orient_sky_RouteTurns_KeepsSunFixedToRoute(game: Node) -> void:
	var old_distance: float = game.distance
	for distance in [0.0, 400.0, 3000.0, 4600.0]:
		game.distance = distance
		game._update_chunks()
		var toward_sun: Vector3 = game.world.basis.inverse() * game.sun.basis.z
		_check(toward_sun.distance_to(game.SUN_DIRECTION.normalized()) < 0.001, "The sun keeps its compass direction through corners")
	game.distance = old_distance
	game._update_chunks()


func route_HighwayBends_AreGentleAndContinuous(game: Node) -> void:
	var headings: Array[float] = []
	var max_change := 0.0
	for distance in range(1300, 6201, 25):
		var heading: float = game.route.heading_at(float(distance))
		if not headings.is_empty():
			max_change = maxf(max_change, absf(angle_difference(headings.back(), heading)))
		headings.append(heading)
		_check(game.route.point_at(distance - 0.01).distance_to(game.route.point_at(distance + 0.01)) < 0.03, "Highway remains continuous across each section")
	_check(headings.max() - headings.min() > 0.15, "The highway changes direction")
	_check(max_change < deg_to_rad(3.1), "Highway heading changes by about three degrees at most per 25 metres")


func route_IndustrialBuildings_UseTwentyStableRandomDesigns(game: Node) -> void:
	var layout: Array[int] = []
	var geometry: Dictionary = {}
	var first_cycle: Dictionary = {}
	var sides := [0, 0]
	for section in game.route.sections:
		for side in [-1, 1]:
			var name := "IndustrialLeft" if side < 0 else "IndustrialRight"
			var building: MeshInstance3D = section.get_node_or_null(name)
			if building == null:
				continue
			sides[0 if side < 0 else 1] += 1
			var style: int = building.get_meta("design_index")
			layout.append(style)
			if layout.size() <= 20:
				first_cycle[style] = true
			var arrays: Array = building.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			geometry[hash(vertices)] = true
			var bounds: AABB = building.transform * building.mesh.get_aabb()
			_check(bounds.end.x < -26.0 if side < 0 else bounds.position.x > 26.0, "Industrial buildings clear the highway and exits")
			_check(building.mesh.get_surface_count() == 1, "Industrial buildings use a single render surface")
	_check(sides[0] >= 20 and sides[1] >= 20, "Industrial buildings appear along both highway sides")
	_check(geometry.size() >= 20 and first_cycle.size() == 20, "The shuffled selection uses 20 geometrically distinct industrial designs")
	var sequential: Array[int] = []
	for i in 20:
		sequential.append(i)
	_check(layout.slice(0, 20) != sequential, "Industrial styles are selected in a shuffled order")
	var holder := Node3D.new()
	root.add_child(holder)
	var other: Node3D = load("res://src/route.gd").new()
	holder.add_child(other)
	other.build()
	var other_layout: Array[int] = []
	for section in other.sections:
		for name in ["IndustrialLeft", "IndustrialRight"]:
			var building: Node = section.get_node_or_null(name)
			if building != null:
				other_layout.append(building.get_meta("design_index"))
	_check(layout == other_layout, "The seeded industrial selection stays the same on subsequent rides")
	holder.queue_free()


func road_name_at_RealRoute_FollowsRoadsInOrder(game: Node) -> void:
	var names: Array[String] = []
	for i in game.route.SEGMENTS:
		var road: String = game.route.road_name_at(i * game.route.STEP)
		if names.is_empty() or names.back() != road:
			names.append(road)
	_check(names == ["Eagle Street", "Collingwood Drive", "Mine Street", "Francis Street", "Ipswich Motorway", "Centenary Motorway", "Western Freeway", "Legacy Way", "Inner City Bypass", "Allison Street", "Thompson Street", "Edmondstone Road", "Breakfast Creek Road"], "The ride uses the real roads in order")
	game.restart()
	_check("Eagle Street" in game.hud.text, "The display names the current road")


func route_Headings_MatchRealCompassDirections(game: Node) -> void:
	var route: Node = game.route
	_check(route.headings.size() == route.SEGMENTS and route.limits.size() == route.SEGMENTS and route.road_names.size() == route.SEGMENTS, "The map covers the whole route")
	# Compass bearings measured from the map: Eagle Street runs east, Collingwood Drive north.
	for bearing in [[250.0, 100.0], [375.0, 9.0], [6700.0, 187.0], [7400.0, 29.0]]:
		var forward: Vector3 = route.point_at(bearing[0] + 10.0) - route.point_at(bearing[0])
		_check(absf(angle_difference(atan2(forward.x, -forward.z), deg_to_rad(bearing[1]))) < 0.02, "Streets run in their real compass direction")
	var journey: Vector3 = route.points[route.SEGMENTS] - route.points[0]
	_check(journey.x > 0.0 and journey.z < 0.0, "Newstead lies north-east of Collingwood Park")


func build_Landmarks_AppearAtTheirRealPlaces(game: Node) -> void:
	var route: Node = game.route
	_check(route.on_bridge(3450.0) and route.road_name_at(3450.0) == "Centenary Motorway", "The Centenary Motorway crosses the river")
	_check(route.in_tunnel(4700.0) and route.road_name_at(4700.0) == "Legacy Way", "Legacy Way is a tunnel")
	for i in route.SEGMENTS:
		var start: float = i * route.STEP
		if route.in_tunnel(start) or route.on_bridge(start):
			for inbound in [false, true]:
				_check(route.exit_lane_center(start, inbound) == null and route.on_ramp_center(start, inbound) == null, "Exits and ramps stay out of the tunnel and off the bridge")
	route.update_view(1000.0, false, 0.0)
	_check(not route.skyline.visible, "The city is out of sight from the suburbs")
	route.update_view(5500.0, false, 0.0)
	_check(route.skyline.visible, "The city is in sight from the Inner City Bypass")
	var nearest := INF
	for point in route.points:
		nearest = minf(nearest, point.distance_to(route.skyline.position))
	_check(nearest > 250.0, "The road passes beside the city towers")
	game._update_chunks()


func build_RoadsideBuildings_StayClearOfTheRoad(game: Node) -> void:
	var route: Node = game.route
	var clear := true
	for i in route.SEGMENTS:
		if not route.house_plots[i] and not route.city_plots[i]:
			continue
		for side in [-1, 1]:
			var front: Vector3 = route.sections[i].transform * Vector3(side * 11.0, 0, -route.STEP / 2.0)
			for j in route.points.size():
				if (j < i or j > i + 1) and route.points[j].distance_to(front) < 9.0:
					clear = false
	_check(clear, "No building stands on another part of the winding road")


func physics_process_InsideTunnel_KeepsBikeInItsTube(game: Node) -> void:
	for returning in [false, true]:
		for wrong_way in [false, true]:
			game.restart()
			game.returning = returning
			game.distance = game.ROUTE_LENGTH - 4700.0 if returning else 4700.0
			var separation: float = 2.0 * game.route.CARRIAGE_OFFSET
			game.player_x = separation if wrong_way else 0.0
			game.speed = 80.0
			for i in game.car_offsets.size():
				game.car_offsets[i] = 10000.0
			var action := "left" if wrong_way else "right"
			game.touch_inputs[action] = true
			for step in 20:
				game._physics_process(0.1)
			game.touch_inputs[action] = false
			_check(game.route.in_tunnel(game._route_position()) and game.tunnel_light.visible, "The bike is still in the lit tunnel")
			_check(absf(game.player_x - (separation if wrong_way else 0.0)) <= 5.01, "The tunnel wall separates the two directions")
	game.restart()
	_check(not game.tunnel_light.visible, "The tunnel lighting stays in the tunnel")


func create_menu_Help_CreditsOpenStreetMap(game: Node) -> void:
	_check("OpenStreetMap contributors" in game.help_panel.get_child(0).text, "The map data is credited in the game")


func on_ramp_EnteringHighway_ConnectsAndSavesInBothDirections(game: Node) -> void:
	for returning in [false, true]:
		game.restart()
		game.returning = returning
		game.distance = 1080.0
		_check("ON RAMP" in game.route.guidance(game._route_position(), returning), "The highway on-ramp is signposted in both directions")
		game.player_x = 0.0
		game.speed = 80.0
		for i in game.car_offsets.size():
			game.car_offsets[i] = 10000.0
		game.touch_inputs["accelerate"] = true
		var saw_ramp := false
		var saved_on_ramp := false
		for step in 100:
			game._physics_process(0.25)
			var position: float = game._route_position()
			var center: Variant = game.route.on_ramp_center(position, returning)
			if center != null:
				_check("ON RAMP" in game.navigation.text, "On-ramp guidance remains visible while merging")
				var section_index := floori(position / game.route.STEP)
				var section: Node3D = game.route.sections[section_index]
				var ramp: MeshInstance3D = section.get_node_or_null("OnRamp")
				_check(ramp != null, "The on-ramp has visible pavement")
				if ramp != null:
					var along: float = position - section_index * game.route.STEP - game.route.STEP / 2.0
					var pavement_x: float = ramp.position.x - tan(ramp.rotation.y) * along
					var bike_x: float = game.route.carriage_offset(position, returning) + game.player_x * (-1.0 if returning else 1.0)
					_check(absf(bike_x - pavement_x) <= 2.0, "The motorcycle follows the on-ramp pavement")
				if float(center) < -6.0:
					saw_ramp = true
					_check(absf(game.player_x - float(center)) <= 1.65, "The ramp carries the bike away from the highway before merging")
					if not saved_on_ramp:
						var saved_x: float = game.player_x
						_check(game._save_progress(), "Progress saves on the on-ramp")
						game.player_x = 0.0
						game._load_game()
						_check(is_equal_approx(game.player_x, saved_x), "Loading restores the on-ramp position")
						for i in game.car_offsets.size():
							game.car_offsets[i] = 10000.0
						saved_on_ramp = true
			if game.distance > 1620.0:
				break
		_check(saw_ramp and saved_on_ramp, "The on-ramp is rideable and saveable in either direction")
		_check(game.distance > 1620.0 and absf(game.player_x + 3.6) < 0.25, "The on-ramp merges into the left highway lane")
	game.touch_inputs["accelerate"] = false
	game.restart()


func mirrors_GameRunning_RenderFromBehindBike(game: Node) -> void:
	game._new_game()
	_check(game.mirror_views.size() == 2 and game.mirror_cameras.size() == 2, "Two rear-view mirrors exist")
	_check(game.mirror_views[0].world_3d == root.world_3d and game.mirror_views[0].render_target_update_mode == SubViewport.UPDATE_ONCE, "Mirrors render the game world")
	_check(game.mirror_cameras[0].position.x < game.mirror_cameras[1].position.x, "Mirror cameras have distinct viewpoints")
	for mirror in game.mirror_views:
		mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	game.mirror_timer = 0.0
	game._physics_process(1.0 / 60.0)
	_check(game.mirror_views[0].render_target_update_mode == SubViewport.UPDATE_DISABLED, "Mirrors wait between updates")
	game._physics_process(1.0 / 60.0)
	_check(game.mirror_views[0].render_target_update_mode == SubViewport.UPDATE_ONCE, "Mirrors refresh during the ride")
	game._show_menu()
	_check(game.mirror_views[0].render_target_update_mode == SubViewport.UPDATE_DISABLED, "Mirrors stop rendering in the menu")
	game._resume_game()


func mirrors_BottomLayout_AvoidsSpeedometerAndMobileControls(game: Node) -> void:
	var touch_layer := CanvasLayer.new()
	root.add_child(touch_layer)
	game._create_touch_controls(touch_layer)
	for mobile in [false, true]:
		var rects: Array[Rect2] = game._mirror_layout(mobile)
		for rect in rects:
			var frame := rect.grow(4.0)
			_check(frame.end.y <= 720.0 and frame.end.y >= 700.0, "Mirrors sit at the bottom of the screen")
			_check(not frame.intersects(game.speedometer.get_rect()), "Mirrors do not overlap the speedometer")
			if mobile:
				for button in touch_layer.get_children():
					_check(not frame.intersects(button.get_rect()), "Mirrors do not overlap mobile controls")
		_check(not rects[0].intersects(rects[1]), "The two mirrors remain separate")
		if mobile == OS.has_feature("mobile"):
			_check(game.game_layer.get_node("LeftMirror").get_rect() == rects[0], "The left mirror uses the bottom layout")
			_check(game.game_layer.get_node("RightMirror").get_rect() == rects[1], "The right mirror uses the bottom layout")
	touch_layer.free()


func route_ExitRamp_DivergesFromHighway(game: Node) -> void:
	var offsets: Array[float] = []
	for index in [114, 119]:
		for child in game.route.sections[index].get_children():
			if child is MeshInstance3D and child.mesh is BoxMesh and is_equal_approx(child.mesh.size.x, 4.0) and child.position.x < 0:
				offsets.append(child.position.x)
	_check(offsets.size() == 2 and offsets[1] < offsets[0] - 5.0, "Exit ramp diverges from the carriageway")


func exit_EnteringAndRejoining_BothDirectionsRemainDrivable(game: Node) -> void:
	_check(game.route.EXITS.size() == 4, "The highway has four exits")
	for returning in [false, true]:
		for exit in game.route.EXITS:
			_check_exit(game, returning, exit.at)
	game.touch_inputs["accelerate"] = false
	game.restart()


func _check_exit(game: Node, returning: bool, exit_distance: float) -> void:
	game.restart()
	game.returning = returning
	var entry: float = exit_distance + 100.0 if returning else exit_distance - 50.0
	game.distance = 7500.0 - entry if returning else entry
	game.player_x = -4.8
	game.speed = 90.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	_check("EXIT LEFT" in game.route.guidance(game._route_position(), returning), "Exit is signposted in both directions")
	game.touch_inputs["left"] = true
	game.touch_inputs["accelerate"] = true
	game._physics_process(0.1)
	_check(game.player_x < -5.0, "Steering left enters the exit")
	game.touch_inputs["left"] = false
	var entered_frontage := false
	var verified_save := false
	for step in 100:
		game._physics_process(0.25)
		if game.player_x < -12.0:
			entered_frontage = true
			var center: Variant = game.route.exit_lane_center(game._route_position(), returning)
			_check(center != null and absf(game.player_x - float(center)) <= 1.51, "Bike stays on the exit road")
			var position: float = game._route_position()
			var section_index := floori(position / game.route.STEP)
			var ramp: MeshInstance3D
			for child in game.route.sections[section_index].get_children():
				if child.has_meta("exit_distance") and child.get_meta("exit_distance") == exit_distance and child.get_meta("inbound") == returning:
					ramp = child
					break
			_check(ramp != null, "Each exit has its own connected pavement")
			if ramp != null:
				var along: float = position - section_index * game.route.STEP - game.route.STEP / 2.0
				var pavement_x: float = ramp.position.x - tan(ramp.rotation.y) * along
				var bike_x: float = game.route.carriage_offset(position, returning) + game.player_x * (-1.0 if returning else 1.0)
				_check(absf(bike_x - pavement_x) <= 2.0, "The exit follows its visible pavement")
			if not verified_save:
				var saved_x: float = game.player_x
				_check(game._save_progress(), "Progress saves on the exit")
				game.player_x = 0.0
				game._load_game()
				_check(is_equal_approx(game.player_x, saved_x), "Loading restores the exit position")
				for i in game.car_offsets.size():
					game.car_offsets[i] = 10000.0
				verified_save = true
		var progress: float = entry - game._route_position() if returning else game._route_position() - entry
		if progress > 510.0:
			break
	_check(entered_frontage, "The exit reaches the frontage road")
	_check(verified_save, "Exit position is saved and reloaded")
	_check(game.player_x >= -5.01, "The exit reconnects to the highway")


func speedometer_UpdatedSpeed_DisplaysCurrentValue(game: Node) -> void:
	game.speed = 73.0
	game._update_hud()
	_check(is_equal_approx(game.speedometer.speed, 73.0), "Analog speedometer follows the bike speed")


func steering_OppositeLanes_AllowsWrongWayInBothDirections(game: Node) -> void:
	for returning in [false, true]:
		for position in [500.0, 2000.0]:
			game.restart()
			game.returning = returning
			game.distance = 7500.0 - position if returning else position
			game.player_x = 0.0
			game.speed = 80.0
			for i in game.car_offsets.size():
				game.car_offsets[i] = 10000.0
			game.touch_inputs["right"] = true
			game._physics_process(3.0)
			var other_center: float = 2.0 * absf(game.route.carriage_offset(game._route_position(), returning))
			_check(game.player_x >= other_center, "Steering reaches the opposite carriageway")
			if position == 2000.0:
				var saved_x: float = game.player_x
				_check(game._save_progress(), "Wrong-way position saves")
				game.player_x = 0.0
				game._load_game()
				_check(is_equal_approx(game.player_x, saved_x), "Wrong-way position loads")
			game.touch_inputs["right"] = false
	game.restart()


func traffic_LanePlacement_VariesWithinLanes(game: Node) -> void:
	var offsets: Array = game.car_lane_offsets
	_check(offsets.min() < -0.3 and offsets.max() > 0.3, "Cars occupy different positions within lanes")
	for offset in offsets:
		_check(absf(offset) <= 0.6, "Car remains within its lane")


func traffic_MixedVehicles_AppearInBothDirections(game: Node) -> void:
	var directions := [{}, {}]
	for i in game.cars.size():
		var vehicle: Node3D = game.cars[i]
		var kind: int = vehicle.get_meta("vehicle_type")
		directions[1 if i % 4 == 3 else 0][kind] = true
		var model: Node = vehicle.get_child(0)
		if kind == game.VehicleType.CAR:
			_check(model.scene_file_path == "res://assets/models/car.glb", "Car traffic uses the car model")
		elif kind == game.VehicleType.MOTORCYCLE:
			_check(model.scene_file_path == "res://assets/models/motorcycle.glb", "Motorcycle traffic includes a rider")
		elif kind == game.VehicleType.TRUCK:
			_check(model is MeshInstance3D and model.mesh.get_aabb().size.z > 6.0, "Truck traffic has a full-length truck model")
			if model is MeshInstance3D:
				_check(model.mesh.get_surface_count() == 1, "Trucks use a single render surface")
				_check(absf(game.car_lane_offsets[i]) + model.mesh.get_aabb().size.x / 2.0 <= 1.8, "Trucks stay within their lane")
	_check(directions[0].size() == 3 and directions[1].size() == 3, "Cars, motorcycles and trucks travel in both directions")


func traffic_MixedVehicleCollisions_RestartBothLegs(game: Node) -> void:
	for returning in [false, true]:
		for i in [0, 2, 6, 7, 11, 3]:
			game.restart()
			game.returning = returning
			game.distance = 7000.0 if returning else 500.0
			for j in game.car_offsets.size():
				game.car_offsets[j] = 10000.0
			game.car_offsets[i] = 0.0
			var lane: float = game.car_lane_offsets[i]
			game.player_x = 3.6 - lane if i % 4 == 3 else lane
			game._update_traffic(0.0)
			_check(game.crashes == 1 and game.returning == returning, "Each vehicle type causes a crash on either leg and carriageway")
	game.restart()


func traffic_TruckAndMotorcycle_UseAppropriateCollisionSizes(game: Node) -> void:
	for i in [0, 6]:
		game.restart()
		game.distance = 500.0
		for j in game.car_offsets.size():
			game.car_offsets[j] = 10000.0
		game.car_offsets[i] = 3.8
		game.player_x = game.car_lane_offsets[i]
		game._update_traffic(0.0)
		_check(game.crashes == (1 if i == 6 else 0), "The longer truck has a longer collision area than a car")
	for i in [0, 2]:
		game.restart()
		game.distance = 500.0
		for j in game.car_offsets.size():
			game.car_offsets[j] = 10000.0
		game.car_offsets[i] = 0.0
		game.player_x = game.car_lane_offsets[i] + 1.2
		game._update_traffic(0.0)
		_check(game.crashes == (0 if i == 2 else 1), "Motorcycles allow more lateral clearance than cars")
	game.restart()


func traffic_OncomingCollision_CrashesInBothDirections(game: Node) -> void:
	for returning in [false, true]:
		for position in [500.0, 2000.0]:
			game.restart()
			game.returning = returning
			game.distance = 7500.0 - position if returning else position
			for i in game.car_offsets.size():
				game.car_offsets[i] = 10000.0
			game.car_offsets[3] = 0.0
			var lane: float = game.car_lane_offsets[3] + (-3.6 if position == 2000.0 else 0.0)
			game.player_x = 2.0 * absf(game.route.carriage_offset(position, returning)) - lane
			game._update_traffic(0.0)
			_check(game.crashes == 1, "Oncoming traffic collision causes a crash")
	game.restart()


func _simulate_traffic(game: Node, seconds: float) -> void:
	for tick in int(seconds * 60.0):
		game.distance += game.speed / 3.6 / 60.0
		game._update_traffic(1.0 / 60.0)


func _start_highway_ride(game: Node, returning: bool, jammed: bool) -> void:
	game.traffic_random.seed = 2024
	game.restart()
	game.returning = returning
	game.distance = 2500.0
	game._reset_traffic()
	game.jams[0] = {"start": 2300.0, "end": 3100.0, "speed": 10.0} if jammed else {}
	game.jams[1] = {}
	for i in game.cars.size():
		if i >= game.TRAFFIC_TYPES.size():
			game.car_offsets[i] = INF
	game.traffic_filled = false


func _overlapping_vehicles(game: Node) -> int:
	var overlaps := 0
	for i in game.cars.size():
		for j in i:
			if i % 3 == j % 3 and (i % 4 == 3) == (j % 4 == 3) and game.cars[i].visible and game.cars[j].visible:
				var lengths: float = game.TRAFFIC_HALF_LENGTHS[game._vehicle_type(i)] + game.TRAFFIC_HALF_LENGTHS[game._vehicle_type(j)]
				if absf(game.car_offsets[i] - game.car_offsets[j]) < lengths:
					overlaps += 1
	return overlaps


func update_traffic_HighwayRide_AddsVehiclesWithoutOverlaps(game: Node) -> void:
	for returning in [false, true]:
		_start_highway_ride(game, returning, false)
		game.speed = 100.0
		# Ride along the lane line, clear of vehicles in both lanes.
		game.player_x = -1.8
		for step in 4:
			_simulate_traffic(game, 3.0)
			game._clear_crash()
			game.speed = 100.0
			var visible_count := 0
			for car in game.cars:
				visible_count += int(car.visible)
			_check(visible_count > game.TRAFFIC_TYPES.size() * 2, "The highway carries much more traffic than local streets")
			_check(_overlapping_vehicles(game) == 0, "Highway vehicles do not drive through each other")
	game.restart()
	var waiting := true
	for i in range(game.TRAFFIC_TYPES.size(), game.cars.size()):
		waiting = waiting and not game.cars[i].visible
	_check(waiting, "The extra vehicles stay off local streets at the start of a ride")


func update_traffic_HighwayJam_CrawlsAndLeavesFilteringGap(game: Node) -> void:
	for returning in [false, true]:
		_start_highway_ride(game, returning, true)
		game.speed = 25.0
		game.player_x = 1.8
		_simulate_traffic(game, 5.0)
		var before: Array = game.car_offsets.duplicate()
		var start: float = game.distance
		_simulate_traffic(game, 5.0)
		var queued := 0
		var crawling := true
		for i in game.cars.size():
			if i % 4 == 3 or is_inf(before[i]) or is_inf(game.car_offsets[i]) or before[i] < 0.0 or before[i] > 150.0:
				continue
			queued += 1
			var average: float = (game.distance + game.car_offsets[i] - start - before[i]) / 5.0 * 3.6
			crawling = crawling and average >= 0.0 and average < 25.0
		_check(queued >= 15 and crawling, "Congested highway traffic queues and moves at a crawl")
		_check(_overlapping_vehicles(game) == 0, "Queued vehicles keep their distance")
		_simulate_traffic(game, 15.0)
		_check(game.crashes == 0, "A bike can ride between the right-hand lanes of a jam")
	game.restart()


func update_traffic_VehicleBehindSlowRider_FollowsWithoutCrashing(game: Node) -> void:
	_start_highway_ride(game, false, false)
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game.car_offsets[0] = -60.0
	game.speed = 30.0
	game.player_x = -3.6
	_simulate_traffic(game, 10.0)
	_check(game.crashes == 0 and game.car_offsets[0] < 0.0 and game.car_offsets[0] > -20.0, "Traffic slows down behind the bike")
	game.restart()


func roll_jams_ManyRides_CongestsOnlySomeOfThem(game: Node) -> void:
	game.traffic_random.seed = 7
	var jammed := 0
	for ride in 100:
		game._roll_jams()
		if not game.jams[0].is_empty():
			jammed += 1
			_check(game.jams[0].start > game.HIGHWAY_TRAFFIC_START and game.jams[0].end < game.HIGHWAY_TRAFFIC_END, "Jams only form on the highway")
	_check(jammed > 30 and jammed < 90, "Only some rides meet a jam")
	game.restart()


func signals_RedPhase_StopsTrafficAndMovesCrossCars(game: Node) -> void:
	game.restart()
	game.route.light_time = 2.0
	game._update_chunks()
	_check(not game.route.cross_cars[0].visible, "Cross traffic is hidden during the green phase")
	game.route.light_time = 12.0
	game._update_chunks()
	var car: Node3D = game.route.cross_cars[0]
	var x := car.position.x
	_check(car.visible, "Cross traffic appears while the main light is red")
	game._update_chunks(1.0)
	_check(not is_equal_approx(car.position.x, x), "Cross traffic moves through the intersection")
	for returning in [false, true]:
		game.restart()
		game.returning = returning
		var start := 330.0 if returning else 284.0
		game.distance = 7500.0 - start if returning else start
		game.speed = 0.0
		for i in game.car_offsets.size():
			game.car_offsets[i] = 10000.0
		game.car_offsets[0] = 0.0
		game.car_speeds[0] = 72.0
		game.route.light_time = 12.0
		game._update_traffic(1.2)
		var stop := 320.5 if returning else 304.5
		var stopped_at: float = 7500.0 - (game.distance + game.car_offsets[0]) if returning else game.distance + game.car_offsets[0]
		_check(is_equal_approx(stopped_at, stop), "Traffic stops before a red light")
		game.route.light_time = 0.0
		game._update_traffic(1.0)
		var resumed_at: float = 7500.0 - (game.distance + game.car_offsets[0]) if returning else game.distance + game.car_offsets[0]
		_check(absf(resumed_at - stop) > 1.0, "Traffic resumes on green")
	game.car_speeds[0] = 48.0
	game.restart()


func cross_traffic_IntersectionCollision_RestartsLeg(game: Node) -> void:
	for returning in [false, true]:
		game.restart()
		game.returning = returning
		game.distance = 7500.0 - 314.3 if returning else 314.3
		game.route.light_time = 13.0
		game._update_chunks()
		var cross_car: Node3D = game.route.cross_cars[0]
		game.player_x = cross_car.global_position.x
		game.bike.position.x = game.player_x
		game._update_cross_traffic()
		_check(game.crashes == 1 and game.crash_remaining > 0.0, "Cross traffic collision starts the crash scene")
		game._physics_process(game.CRASH_DURATION)
		_check(game.distance == 0.0, "Cross traffic collision restarts the leg")


func crash_Impact_ShowsWreckBeforeRestartingBothLegs(game: Node) -> void:
	for returning in [false, true]:
		game._new_game()
		game.returning = returning
		game.distance = 500.0
		game.player_x = 0.5
		game.speed = 80.0
		game._crash()
		game._crash()
		_check(game.crashes == 1 and game.speed == 0.0 and game.distance == 500.0, "A crash freezes the ride at the impact point")
		_check(not game.bike.visible and game.wreck.visible, "The wreck replaces the upright motorcycle")
		_check(is_equal_approx(game.wreck.position.x, 0.5), "The wreck remains at the crash position")
		var wreck_bike: Node3D = game.wreck.get_child(0)
		var rider: Node3D = game.wreck.get_child(1)
		_check(is_equal_approx(wreck_bike.rotation.z, PI / 2.0) and rider.scene_file_path == "res://assets/models/fallen_rider.glb", "The bike and fallen rider are shown on the ground")
		var bike_mesh := _first_mesh(wreck_bike)
		var rider_mesh := _first_mesh(rider)
		if bike_mesh == null or rider_mesh == null:
			_check(false, "The wreck and fallen rider have visible meshes")
		else:
			var bike_bounds: AABB = (game.wreck.global_transform.affine_inverse() * bike_mesh.global_transform) * bike_mesh.get_aabb()
			var rider_bounds: AABB = (game.wreck.global_transform.affine_inverse() * rider_mesh.global_transform) * rider_mesh.get_aabb()
			_check(bike_bounds.position.y >= -0.1 and bike_bounds.position.y < 0.2, "The wrecked bike rests on the road")
			_check(rider_bounds.position.y >= -0.1 and rider_bounds.end.y < 0.8, "The fallen rider lies on the road")
			_check(bike_bounds.end.x < rider_bounds.position.x, "The fallen rider is separate from the bike")
		var saved: Dictionary = game.save_game.load_game()
		_check(not saved.is_empty() and saved.distance == 0.0 and saved.crashes == 1 and saved.returning == returning, "A crash immediately saves the restarted leg")
		game._physics_process(2.0)
		var menu_remaining: float = game.crash_remaining
		game._show_menu()
		game._physics_process(game.CRASH_DURATION)
		_check(is_equal_approx(game.crash_remaining, menu_remaining), "The crash countdown pauses in the menu")
		game._resume_game()
		game._physics_process(menu_remaining - 0.1)
		_check(game.wreck.visible and game.distance == 500.0, "The crash scene stays visible for its full duration")
		game._physics_process(0.11)
		_check(not game.wreck.visible and game.bike.visible and game.distance == 0.0, "The current leg restarts after the crash scene")
		_check(game.returning == returning and game.crashes == 1, "The restarted leg preserves direction and crash count")


func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _first_mesh(child)
		if found != null:
			return found
	return null


func load_game_DuringCrash_RestoresRestartedLeg(game: Node) -> void:
	game._new_game()
	game.distance = 800.0
	game._crash()
	game._load_game()
	_check(is_zero_approx(game.crash_remaining) and game.bike.visible and not game.wreck.visible, "Loading clears the crash scene")
	_check(game.distance == 0.0 and game.crashes == 1, "Loading after a crash restores the saved restart")


func riding_audio_DrivingBrakingCrashAndMenu_UpdatesPlayback(game: Node) -> void:
	game._new_game()
	_check(game.engine_audio.playing and not game.brake_audio.playing, "The engine plays while riding")
	var idle_pitch: float = game.engine_audio.pitch_scale
	game.speed = 80.0
	game._update_riding_audio(true)
	_check(game.engine_audio.pitch_scale > idle_pitch and game.brake_audio.playing, "The engine revs and braking plays a sound")
	for player in [game.engine_audio, game.brake_audio, game.crash_audio]:
		var stream: AudioStreamWAV = player.stream
		var audible := false
		for i in range(0, stream.data.size(), 2):
			if absi(stream.data.decode_s16(i)) > 300:
				audible = true
				break
		_check(stream.get_length() > 0.0 and audible, "Each sound contains audible samples")
	_check(game.engine_audio.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and game.brake_audio.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Engine and braking sounds loop")
	_check(game.crash_audio.stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "The crash sound does not loop")
	game._crash()
	_check(game.crash_audio.playing and not game.engine_audio.playing and not game.brake_audio.playing, "A crash plays the impact and stops riding sounds")
	game._show_menu()
	_check(not game.crash_audio.playing and not game.engine_audio.playing, "Sounds stop in the menu")
	game._resume_game()
	_check(not game.engine_audio.playing, "The engine stays off during the crash scene")
	game._physics_process(game.CRASH_DURATION)
	_check(game.engine_audio.playing, "The engine resumes after the leg restarts")


func riding_audio_AutomaticShifts_ChangesEngineRevs(game: Node) -> void:
	game._new_game()
	game.distance = 500.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	var engine_stream: AudioStream = game.engine_audio.stream
	game.speed = 23.0
	game._sync_gear()
	game.touch_inputs["accelerate"] = true
	game._physics_process(0.1)
	var base_pitch: float = lerpf(0.75, 2.3, game.speed / game.top_speed())
	_check(game.gear == 2 and game.engine_audio.playing and game.engine_audio.stream == engine_stream and game.engine_audio.pitch_scale < base_pitch, "An upshift briefly lowers the existing engine revs")
	game._update_riding_audio(false, game.GEAR_SHIFT_DURATION)
	_check(is_equal_approx(game.engine_audio.pitch_scale, base_pitch), "Engine pitch smoothly returns to the speed-based pitch")
	game.touch_inputs["accelerate"] = false
	game.speed = 23.0
	game._physics_process(0.1)
	_check(game.gear == 2 and is_zero_approx(game.gear_shift_remaining), "Small speed changes do not repeatedly shift gears")
	game.speed = 20.0
	game.touch_inputs["brake"] = true
	game._physics_process(0.1)
	base_pitch = lerpf(0.75, 2.3, game.speed / game.top_speed())
	_check(game.gear == 1 and game.engine_audio.pitch_scale > base_pitch and game.engine_audio.stream == engine_stream, "A downshift briefly raises the existing engine revs")
	game.touch_inputs["brake"] = false
	game.speed = 45.0
	game._sync_gear()
	game.speed = 19.5
	game._physics_process(0.1)
	base_pitch = lerpf(0.75, 2.3, game.speed / game.top_speed())
	_check(game.gear == 1 and game.engine_audio.pitch_scale > base_pitch, "Coasting below the threshold also raises the revs")
	game._show_menu()
	_check(not game.engine_audio.playing and is_zero_approx(game.gear_shift_remaining), "Opening the menu stops the engine and cancels the shift")
	game.speed = 100.0
	game._resume_game()
	_check(game.gear == 5 and is_zero_approx(game.gear_shift_remaining), "Resuming synchronizes the gear without a shift")
	game._crash()
	_check(game.gear == 1 and is_zero_approx(game.gear_shift_remaining), "Crashing cancels shifts and resets the gear")
	game.restart()


func menu_StartupAndHelp_PausesGame(game: Node) -> void:
	_check(not game.playing and game.menu_layer.visible, "Menu appears at startup")
	_check(game.load_button.disabled, "Load is disabled when no save exists")
	game.touch_inputs["accelerate"] = true
	game._physics_process(1.0)
	_check(game.distance == 0.0, "Gameplay is paused in the menu")
	game.touch_inputs["accelerate"] = false
	game._show_help(true)
	_check(game.help_panel.visible and not game.menu_buttons.visible, "Help replaces menu buttons")
	game._show_help(false)
	_check(not game.help_panel.visible and game.menu_buttons.visible, "Back returns to menu")


func new_game_Started_EnablesGameplay(game: Node) -> void:
	game._new_game()
	_check(game.playing and game.game_layer.visible and not game.menu_layer.visible, "New game starts riding")
	game.distance = 100.0
	game.touch_inputs["accelerate"] = true
	game._show_menu()
	_check(game.resume_button.visible and not game.touch_inputs["accelerate"], "Menu allows resuming and clears touch input")
	game.new_game_button.pressed.emit()
	_check(not game.playing and game.distance == 100.0, "New game requests confirmation before discarding progress")
	game._resume_game()
	_check(game.playing and game.distance == 100.0, "Resuming preserves progress")


func new_game_StationaryAtHome_RemainsSafeFromPassingTraffic(game: Node) -> void:
	game._new_game()
	_check(game.player_x < -3.0, "A new game starts off the road")
	game.car_offsets[0] = -35.0
	for step in 300:
		game._physics_process(1.0 / 60.0)
	_check(game.crashes == 0 and is_zero_approx(game.distance), "Waiting at home is safe from passing cars")
	_check(game.car_offsets[0] > 0.0, "A car from behind passes the driveway")


func driveway_AcceleratingWithoutMerging_StopsAndCanStillMerge(game: Node) -> void:
	game.restart()
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game.touch_inputs["accelerate"] = true
	for step in 40:
		game._physics_process(0.1)
	_check(is_equal_approx(game.distance, game.route.HOME_DRIVEWAY_LENGTH) and is_zero_approx(game.speed), "The bike stops at the end of the driveway")
	_check("STEER RIGHT" in game.navigation.text, "Driveway guidance explains how to merge")
	game.touch_inputs["right"] = true
	for step in 20:
		game._physics_process(0.1)
	game.touch_inputs["accelerate"] = false
	game.touch_inputs["right"] = false
	_check(game.distance > game.route.HOME_DRIVEWAY_LENGTH and game.player_x >= -1.65, "Steering right gets the bike onto the road")


func load_game_SavedInDriveway_RestoresSafeStartingPosition(game: Node) -> void:
	game._new_game()
	var saved_x: float = game.player_x
	game.player_x = 0.0
	game._load_game()
	_check(is_equal_approx(game.player_x, saved_x), "Loading restores the driveway position")
	game._physics_process(1.0 / 60.0)
	_check(is_equal_approx(game.player_x, saved_x) and game.crashes == 0, "The loaded bike remains safely in the driveway")


func complete_leg_WaitingAtWork_RemainsSafeFromSpawnedTraffic(game: Node) -> void:
	game.restart()
	game._complete_leg()
	for step in 300:
		game._physics_process(1.0 / 60.0)
	_check(game.returning and game.crashes == 0, "Waiting at work is safe from spawned traffic")


func physics_process_Accelerating_ReachesTopSpeedQuickly(game: Node) -> void:
	game.restart()
	game.distance = 500.0
	game.player_x = 0.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game.touch_inputs["accelerate"] = true
	for step in 30:
		game._physics_process(0.1)
	_check(game.speed >= 100.0, "The bike accelerates to at least 100 km/h in three seconds")
	for step in 20:
		game._physics_process(0.1)
	game.touch_inputs["accelerate"] = false
	_check(is_equal_approx(game.speed, 130.0), "Acceleration reaches but does not exceed 130 km/h")


func save_game_AtNewTopSpeed_RestoresSpeed(game: Node) -> void:
	game.speed = 130.0
	_check(game._save_progress(), "Progress saves at the new top speed")
	game.speed = 0.0
	game._load_game()
	_check(is_equal_approx(game.speed, 130.0), "Loading restores the new top speed")


func route_LocalSections_ContainMoreHouses(game: Node) -> void:
	var homes := 0
	for plot in game.route.house_plots:
		if plot:
			homes += 2
	_check(homes >= 50, "Suburban streets contain at least 50 houses")
	_check(game.route.city_plots.count(true) >= 20, "City buildings line the inner-city streets")


func route_LocalSections_DisplayTwentyDistinctHouseDesigns(game: Node) -> void:
	var meshes: Array[Mesh] = []
	var geometry: Dictionary = {}
	for distance in [100.0, 400.0, 700.0, 1000.0]:
		game.route.update_view(distance, false, 0.0)
		for section in game.route.sections:
			for child in section.get_children():
				if child.name == "HouseLeft" or child.name == "HouseRight":
					var house: MeshInstance3D = child
					if house.mesh not in meshes:
						meshes.append(house.mesh)
						_check(house.mesh.get_surface_count() == 1, "Each house uses one render surface")
						var arrays: Array = house.mesh.surface_get_arrays(0)
						var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
						var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
						var material: ShaderMaterial = house.mesh.surface_get_material(0)
						_check(colors.size() == vertices.size() and "COLOR.rgb" in material.shader.code, "House materials display the generated colours")
						geometry[hash(vertices)] = true
					var front: Vector3 = house.basis * Vector3.RIGHT
					_check(front.x > 0.99 if child.name == "HouseLeft" else front.x < -0.99, "House fronts face the street")
	_check(meshes.size() >= 20 and geometry.size() >= 20, "The route displays at least 20 geometrically distinct houses")
	game.route.update_view(100.0, false, 0.0)
	var home: MeshInstance3D = game.route.sections[0].get_node("HouseLeft")
	var home_mesh := home.mesh
	_check(home.position.x + home.mesh.get_aabb().end.x < -6.8, "The home house does not obstruct the driveway start")
	game.route.update_view(7300.0, true, 0.0)
	game.route.update_view(100.0, false, 0.0)
	home = game.route.sections[0].get_node("HouseLeft")
	_check(home.mesh == home_mesh, "Returning to a plot restores its house design")
	game._update_chunks()


func house_mesh_GeneratedTriangles_HaveConsistentFaceWinding(game: Node) -> void:
	var box := BoxMesh.new()
	var box_arrays := box.get_mesh_arrays()
	var box_vertices: PackedVector3Array = box_arrays[Mesh.ARRAY_VERTEX]
	var box_normals: PackedVector3Array = box_arrays[Mesh.ARRAY_NORMAL]
	var box_indices: PackedInt32Array = box_arrays[Mesh.ARRAY_INDEX]
	var box_normal := (box_vertices[box_indices[1]] - box_vertices[box_indices[0]]).cross(box_vertices[box_indices[2]] - box_vertices[box_indices[0]])
	var expected_sign := signf(box_normal.dot(box_normals[box_indices[0]]))
	var checked: Array[Mesh] = []
	var winding_matches := true
	for distance in [100.0, 400.0, 700.0, 1000.0]:
		game.route.update_view(distance, false, 0.0)
		for section in game.route.sections:
			for child in section.get_children():
				if child is MeshInstance3D and (child.name == "HouseLeft" or child.name == "HouseRight") and child.mesh not in checked:
					checked.append(child.mesh)
					var arrays: Array = child.mesh.surface_get_arrays(0)
					var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
					for i in range(0, vertices.size(), 3):
						var face := (vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i])
						if not is_zero_approx(face.length_squared()) and signf(face.dot(normals[i])) != expected_sign:
							winding_matches = false
	_check(checked.size() >= 20 and winding_matches, "All house faces use the same winding as Godot box meshes")
	game._update_chunks()


func route_UpdateView_CullsCorrectlyAfterLongJumps(game: Node) -> void:
	for distance in [0.0, 25.0, 700.001, 2950.0, 0.0, 7500.0, 4000.0]:
		game.route.update_view(distance, false, 0.0)
		for i in game.route.sections.size():
			var expected: bool = absf(i * game.route.STEP - distance) < 700.0
			_check(game.route.sections[i].visible == expected, "Section culling follows the current route position")
			for house_name in ["HouseLeft", "HouseRight"]:
				var house: Node3D = game.route.sections[i].get_node_or_null(house_name)
				var expected_house: bool = game.route.house_plots[i] and absf(i * game.route.STEP - distance) < 350.0
				_check((house != null) == expected_house, "House placement follows the current route position")
				if house != null:
					_check(house.visible, "A nearby house is visible")
	game._update_chunks()


func route_UpdateView_ReusesHousesAcrossRoute(game: Node) -> void:
	game.route.update_view(200.0, false, 0.0)
	var before := _house_instance_ids(game)
	game.route.update_view(7300.0, true, 0.0)
	var after := _house_instance_ids(game)
	_check(before.size() == 56 and before == after, "House instances are reused after crossing the route")
	game._update_chunks()


func _house_instance_ids(game: Node) -> Array:
	var ids: Array = []
	for house in game.route.available_left + game.route.available_right:
		ids.append(house.get_instance_id())
	for section in game.route.sections:
		for house_name in ["HouseLeft", "HouseRight"]:
			var house: Node = section.get_node_or_null(house_name)
			if house != null:
				ids.append(house.get_instance_id())
	ids.sort()
	return ids


func complete_leg_RoundTrip_EndsAtHome(game: Node) -> void:
	game.restart()
	game._complete_leg()
	_check(game.returning, "Reaching work starts the return trip")
	_check(not game.finished, "Reaching work does not finish the commute")
	game._complete_leg()
	_check(game.finished, "Reaching home finishes the commute")


func _arrive(game: Node, returning: bool) -> void:
	game._new_game()
	game.returning = returning
	game.distance = game.ROUTE_LENGTH - 0.1
	game.player_x = 0.0
	game.speed = 60.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game._physics_process(0.1)


func physics_process_ReachingDestination_RiderWalksInsideOnBothLegs(game: Node) -> void:
	for returning in [false, true]:
		_arrive(game, returning)
		var scene: Node3D = game.arrival
		_check(game.arriving and scene.visible and scene.camera.current, "Reaching the destination shows the arrival scene")
		_check(not game.bike.visible and not game.speedometer.visible, "The ride gives way to the parked bike")
		_check(scene.rider.visible and scene.rider.position.distance_to(scene.bike.position) < 1.5, "The rider starts beside the bike")
		var previous: Vector3 = scene.rider.position
		var smooth := true
		var opened := 0.0
		var steps := 0
		while game.arriving and steps < 900:
			game._physics_process(1.0 / 60.0)
			steps += 1
			if scene.rider.visible:
				smooth = smooth and scene.rider.position.distance_to(previous) < 0.04
				previous = scene.rider.position
			opened = maxf(opened, scene.hinge.rotation.y)
			if steps == 120:
				game._show_menu()
				game._physics_process(5.0)
				_check(game.arriving and scene.rider.position == previous, "The menu pauses the arrival scene")
				game._resume_game()
		_check(smooth and steps < 900, "The rider walks steadily to the building")
		_check(opened > 1.0 and previous.x < scene.site.door.x, "The rider goes in through an open door")
		_check(game.finished == returning and game.returning, "The commute carries on after the scene")
		if not returning:
			_check(not scene.visible and game.main_camera.current and game.bike.visible and game.speedometer.visible, "The ride home starts from the usual view")
	game.restart()


func start_arrival_ClosedDuringScene_SavesCompletedLeg(game: Node) -> void:
	for returning in [false, true]:
		_arrive(game, returning)
		_check(game.arriving, "The arrival scene is playing")
		var saved: Dictionary = game.save_game.load_game()
		_check(saved.distance == 0.0 and saved.returning and saved.finished == returning, "The leg counts as complete as soon as the rider arrives")
	game.restart()


func unhandled_input_AcceptDuringArrival_SkipsScene(game: Node) -> void:
	_arrive(game, false)
	_type_text(game, "highway")
	_check(game.arriving and game.distance == game.ROUTE_LENGTH, "Cheat codes do not interrupt the arrival scene")
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	game._unhandled_input(event)
	_check(not game.arriving and game.returning and game.distance == 0.0, "The arrival scene can be skipped")
	game.restart()


func restart_DuringArrival_ReturnsToTheRide(game: Node) -> void:
	_arrive(game, true)
	game.restart()
	_check(not game.arriving and not game.arrival.visible and game.main_camera.current and game.bike.visible, "Restarting leaves the arrival scene")
	_check(not game.returning and game.distance == 0.0, "Restarting begins a new commute")


func load_game_FinishedCommute_ShowsBikeAtHome(game: Node) -> void:
	game.restart()
	game.returning = true
	game._complete_leg()
	game._load_game()
	_check(game.finished and game.arrival.visible and not game.arrival.rider.visible, "A finished commute rests outside the house")
	_check(is_zero_approx(game._route_position()), "A finished commute is shown at home")
	game.restart()


func _type_text(game: Node, text: String) -> void:
	for letter in text:
		var event := InputEventKey.new()
		event.pressed = true
		event.unicode = letter.unicode_at(0)
		game._unhandled_input(event)


func unhandled_input_HighwayCheat_SkipsToOnRampInBothDirections(game: Node) -> void:
	for returning in [false, true]:
		game.restart()
		game.returning = returning
		_type_text(game, "highwa")
		_check(is_zero_approx(game.distance), "An incomplete cheat code does nothing")
		_type_text(game, "y")
		var to_ramp: float = game.route.ON_RAMP_START - game.distance
		_check(to_ramp > 0.0 and to_ramp <= 100.0, "The cheat code stops just before the highway on-ramp")
		_check(is_zero_approx(game.player_x) and is_zero_approx(game.crash_remaining), "The cheat code places the bike safely in its lane")
		_check(game.returning == returning, "The cheat code keeps the direction of travel")
	game.restart()


func unhandled_input_HighwayCheatWhilePausedOrCrashed_DoesNothing(game: Node) -> void:
	game.restart()
	game.playing = false
	_type_text(game, "highway")
	_check(is_zero_approx(game.distance), "The cheat code is ignored while paused")
	game.playing = true
	game._crash()
	_type_text(game, "highway")
	_check(is_zero_approx(game.distance), "The cheat code is ignored during a crash")
	game.restart()


func _hit_everything(game: Node, returning: bool) -> void:
	game.restart()
	game.returning = returning
	game.distance = game.ROUTE_LENGTH - 314.3 if returning else 314.3
	game.player_x = 0.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game.car_offsets[0] = 0.0
	game._update_traffic(0.0)
	game.route.light_time = 13.0
	game._update_chunks()
	game.player_x = game.route.cross_cars[0].global_position.x
	game.bike.position.x = game.player_x
	game._update_cross_traffic()


func unhandled_input_InvincibleCheat_PreventsCrashesUntilRepeated(game: Node) -> void:
	for returning in [false, true]:
		_type_text(game, "invincible")
		_check(game.invincible and "INVINCIBLE" in game.hud.text, "The cheat code turns on and is shown on screen")
		_hit_everything(game, returning)
		_check(game.crashes == 0 and is_zero_approx(game.crash_remaining), "Hitting traffic does not crash an invincible bike")
		_check(game.cars[0].visible and game.cars[0].global_position.length() < 5.0, "Traffic keeps moving as the bike passes through it")
		_type_text(game, "invincible")
		_check(not game.invincible and "Crashes" in game.hud.text, "Typing the code again turns it off")
		_hit_everything(game, returning)
		_check(game.crashes == 1, "Crashes return once the cheat is off")
		game._clear_crash()
	game.restart()


func unhandled_input_InvincibleCheatWhilePaused_DoesNothing(game: Node) -> void:
	game.playing = false
	_type_text(game, "invincible")
	_check(not game.invincible, "The invincibility code is ignored while paused")
	game.playing = true


func physics_process_AcceleratingAndSteering_AdvancesBike(game: Node) -> void:
	game.restart()
	var start_x: float = game.player_x
	game.touch_inputs["accelerate"] = true
	game.touch_inputs["right"] = true
	game._physics_process(1.0)
	_check(game.speed > 0.0, "Accelerating increases speed")
	_check(game.distance > 0.0, "Accelerating advances the trip")
	_check(game.player_x > start_x, "Steering moves the bike")
	game.touch_inputs["accelerate"] = false
	game.touch_inputs["right"] = false


func update_traffic_CollisionDuringReturn_RestartsReturnLeg(game: Node) -> void:
	game.restart()
	game._complete_leg()
	game.distance = 500.0
	game.speed = 80.0
	game.car_offsets[0] = 0.0
	game.player_x = 0.0
	game._update_traffic(0.0)
	_check(game.returning, "A return crash stays on the return leg")
	_check(game.distance == 500.0 and game.crash_remaining > 0.0, "The return crash remains at the collision")
	_check(game.speed == 0.0, "A crash stops the bike")
	_check(game.crashes == 1, "A crash is counted")
	game._physics_process(game.CRASH_DURATION)
	_check(game.distance == 0.0, "A crash resets the leg distance after the crash scene")


func save_game_ProgressAfterReopen_RestoresCommute(game: Node) -> void:
	game.distance = 1234.5
	game.speed = 77.0
	game.player_x = 1.5
	game.returning = true
	game.crashes = 2
	game.finished = false
	_check(game._save_progress(), "Progress saves successfully")
	var database_file := FileAccess.open(TEST_SAVE, FileAccess.READ)
	if database_file == null:
		_check(false, "SQLite database can be opened")
	else:
		var header := database_file.get_buffer(16)
		_check(header.slice(0, 15) == "SQLite format 3".to_utf8_buffer() and header[15] == 0, "Save is a SQLite database")
		database_file.close()
	game.distance = 10.0
	game.returning = false
	game._show_menu()
	_check(game._save_progress(), "Existing save can be replaced")
	game.distance = 1234.5
	game.returning = true
	_check(game._save_progress(), "Progress saves after replacement")
	var other: Node = load("res://main.tscn").instantiate()
	other.save_game.path = TEST_SAVE
	other.save_game.legacy_path = TEST_LEGACY
	root.add_child(other)
	_check(not other.load_button.disabled, "Existing save enables Load")
	other._load_game()
	_check(other.playing and other.returning, "Loading starts the saved return trip")
	_check(is_equal_approx(other.distance, 1234.5) and is_equal_approx(other.speed, 77.0), "Loading restores distance and speed")
	_check(is_equal_approx(other.player_x, 1.5) and other.crashes == 2, "Loading restores position and crashes")
	other.engine_audio.stop()
	other.queue_free()


func load_game_CorruptSave_ReportsError(game: Node) -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	_check(file != null, "Test save opens for corruption check")
	if file == null:
		return
	file.store_string("not a database")
	file.close()
	var saved: Dictionary = game.save_game.load_game()
	_check(saved.is_empty() and not game.save_game.error.is_empty(), "Invalid save reports an error")


func _progress_at(distance: float) -> Dictionary:
	return {"distance": distance, "speed": 50.0, "player_x": 0.0, "returning": false, "finished": false, "crashes": 0, "money": 0, "bikes_owned": 0, "bike": 0, "color": 0}


func save_in_background_SeveralRequests_KeepsLatestProgress(game: Node) -> void:
	for distance in [100.0, 200.0, 300.0]:
		_check(game.save_game.save_in_background(_progress_at(distance)), "Background saves are accepted while another is running")
	_check(game.save_game.load_game().get("distance") == 300.0, "Loading waits for the latest background save")


func save_in_background_DuringRide_DoesNotChangeProgressBeingWritten(game: Node) -> void:
	var data := _progress_at(400.0)
	game.save_game.save_in_background(data)
	data.distance = 999.0
	_check(game.save_game.load_game().get("distance") == 400.0, "A save holds the progress from when it was requested")


func save_in_background_InvalidDestination_ReportsErrorToPlayer(game: Node) -> void:
	game.message.text = ""
	game.save_game.path = TEST_SAVE + "/invalid.json"
	game._save_in_background()
	game.save_game.finish()
	_check(game.message.text.begins_with("Save failed: ") and game.menu_status.text.begins_with("Save failed: "), "A failed background save is shown to the player")
	game.save_game.path = TEST_SAVE
	game._save_in_background()
	game.save_game.finish()
	_check(game.message.text == "Progress saved." and game.menu_status.text.is_empty(), "The warning clears once saving works again")


func save_OlderBackgroundSavePending_KeepsNewerProgress(game: Node) -> void:
	game.save_game.save_in_background(_progress_at(500.0))
	game.save_game.save_in_background(_progress_at(600.0))
	_check(game.save_game.save(_progress_at(700.0)), "Saving from the menu works during a background save")
	game.save_game.finish()
	_check(game.save_game.load_game().get("distance") == 700.0, "Older progress never replaces newer progress")


func exit_tree_BackgroundSavePending_FinishesSaving(game: Node) -> void:
	var other: Node = load("res://main.tscn").instantiate()
	other.save_game.path = TEST_SAVE
	other.save_game.legacy_path = TEST_LEGACY
	root.add_child(other)
	other.save_game.save_in_background(_progress_at(800.0))
	other.free()
	_check(game.save_game.load_game().get("distance") == 800.0, "Closing the game finishes the save in progress")


func save_game_InvalidDestination_ReportsError(game: Node) -> void:
	game.save_game.path = TEST_SAVE + "/invalid.json"
	var data := {"distance": 1.0, "speed": 0.0, "player_x": 0.0, "returning": false, "finished": false, "crashes": 0, "money": 0, "bikes_owned": 0, "bike": 0, "color": 0}
	_check(not game.save_game.save(data) and not game.save_game.error.is_empty(), "Save error is reported")
	game.save_game.path = TEST_SAVE
	var saved: Dictionary = game.save_game.load_game()
	_check(not saved.is_empty(), "A failed save does not overwrite existing progress")


func load_game_LegacyJson_MigratesWithoutDeletingOriginal(game: Node) -> void:
	var file := FileAccess.open(TEST_LEGACY, FileAccess.WRITE)
	_check(file != null, "Legacy test file opens")
	if file == null:
		return
	file.store_string(JSON.stringify({"version": 1, "game": {"distance": 543.0, "speed": 42.0, "player_x": -1.0, "returning": true, "finished": false, "crashes": 3}}))
	file.close()
	game.save_game.path = TEST_SAVE + "/unwritable.sqlite"
	var failed: Dictionary = game.save_game.load_game()
	_check(failed.is_empty() and not game.save_game.error.is_empty(), "Migration failure is reported")
	_check(FileAccess.file_exists(TEST_LEGACY), "Failed migration preserves the legacy file")
	game.save_game.path = MIGRATION_SAVE
	var loaded: Dictionary = game.save_game.load_game()
	_check(not loaded.is_empty() and loaded.distance == 543.0, "Legacy progress loads")
	_check(loaded.get("money") == 0 and loaded.get("bikes_owned") == 0 and loaded.get("bike") == 0, "Legacy progress starts with no money and the 250 cc")
	_check(FileAccess.file_exists(MIGRATION_SAVE) and FileAccess.file_exists(TEST_LEGACY), "Migration creates SQLite and preserves legacy file")
	file = FileAccess.open(TEST_LEGACY, FileAccess.WRITE)
	_check(file != null, "Legacy test file can be updated")
	if file != null:
		file.store_string("{invalid")
		file.close()
	var reloaded: Dictionary = game.save_game.load_game()
	_check(not reloaded.is_empty() and reloaded.returning and reloaded.crashes == 3, "Migrated database takes precedence over legacy file")
	game.save_game.path = TEST_SAVE


func load_game_InvalidLegacy_ReportsErrorWithoutCreatingDatabase(game: Node) -> void:
	var file := FileAccess.open(TEST_LEGACY, FileAccess.WRITE)
	if file == null:
		_check(false, "Legacy test file opens for corruption check")
		return
	file.store_string("{invalid")
	file.close()
	game.save_game.path = TEST_SAVE + "/unwritable.sqlite"
	var loaded: Dictionary = game.save_game.load_game()
	_check(loaded.is_empty() and not game.save_game.error.is_empty(), "Invalid legacy save reports an error")
	_check(not FileAccess.file_exists(game.save_game.path), "Invalid legacy save is not migrated")
	game.save_game.path = TEST_SAVE


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)


# --- Police, money and motorcycles ---

const PoliceScript = preload("res://src/police.gd")
const V1_SAVE := "user://prototype-test-v1.sqlite"
const V2_SAVE := "user://prototype-test-v2.sqlite"
const STEP := 1.0 / 60.0


func _make_police(game: Node) -> Node3D:
	var police: Node3D = PoliceScript.new()
	police.route = game.route
	game.world.add_child(police)
	police.build()
	police.chances = [0.0, 1.0]
	return police


func _record(police: Node3D) -> Dictionary:
	var events := {"started": [], "escaped": 0, "caught": []}
	police.chase_started.connect(func(fine: int) -> void: events.started.append(fine))
	police.escaped.connect(func() -> void: events.escaped += 1)
	police.caught.connect(func(fine: int, evaded: bool) -> void: events.caught.append([fine, evaded]))
	return events


## One parked patrol at `spot`, in a car unless told otherwise, with the rider 50 m before it.
func _patrol_at(police: Node3D, returning: bool, spot: float, motorcycle := false) -> void:
	police.reset(returning, spot - 50.0)
	var patrol: Dictionary = police.patrols[0]
	police._set_vehicle(patrol, motorcycle)
	patrol.state = police.State.PARKED
	patrol.position = spot
	patrol.lateral = police._parked_lateral(spot)


## Rides on at a speed that slows by `braking` km/h each second, until a pursuit
## ends or `seconds` have passed. Returns the time taken.
func _ride_until_done(police: Node3D, travel: float, speed: float, braking: float, seconds: float) -> float:
	var time := 0.0
	while police.chasing and time < seconds:
		speed = maxf(0.0, speed - braking * STEP)
		travel += speed / 3.6 * STEP
		police.update(STEP, travel, speed, 0.0)
		time += STEP
	return time


func fine_for_ExcessSpeedBands_ChargesMoreForMoreSpeed(_game: Node) -> void:
	_check(PoliceScript.fine_for(11.0) == 50 and PoliceScript.fine_for(20.0) == 50, "Up to 20 km/h over costs $50")
	_check(PoliceScript.fine_for(20.5) == 100 and PoliceScript.fine_for(40.0) == 100, "Up to 40 km/h over costs $100")
	_check(PoliceScript.fine_for(40.5) == 200 and PoliceScript.fine_for(90.0) == 200, "More than 40 km/h over costs $200")


func patrol_spots_BothDirections_AvoidJunctionsRampsExitsBridgeAndTunnel(game: Node) -> void:
	var route: Node = game.route
	for returning in [false, true]:
		var spots: Array[float] = route.patrol_spots(returning)
		_check(spots.size() >= 40, "Each direction has plenty of places for a patrol")
		var local := false
		var highway := false
		var clear := true
		var ascending := true
		var straight := true
		for i in spots.size():
			var spot := spots[i]
			var at: float = route.LENGTH - spot if returning else spot
			ascending = ascending and (i == 0 or spot > spots[i - 1])
			clear = clear and spot >= 150.0 and spot <= route.LENGTH - 150.0
			clear = clear and not route.in_tunnel(at) and not route.on_bridge(at)
			var beside: float = route.patrol_rider_lateral(at, returning)
			for offset in [-12.5, 0.0, 12.5]:
				for lane: Variant in [route.on_ramp_center(at + offset, returning), route.exit_lane_center(at + offset, returning)]:
					clear = clear and (lane == null or absf(float(lane) - beside) > 3.5)
			for turn in route.TURNS:
				clear = clear and not (at > turn.start - 60.0 and at < turn.start + turn.length + 60.0)
			straight = straight and route._bend_at(route._index_at(at)) <= route.PATROL_MAX_BEND
			local = local or at < route.LOCAL_END
			highway = highway or (at >= route.LOCAL_END and at < route.HIGHWAY_END)
		_check(ascending, "Patrol places are listed in the order they are met")
		_check(clear, "Patrols keep clear of the leg ends, junctions, the roads of ramps and exits, bridges and the tunnel")
		_check(straight, "Patrols wait on open road, not in a corner")
		_check(local and highway, "Patrols can wait on both local roads and the highway")


func reset_ManyLegs_HasZeroToTwoPatrolsAndNoneIsMostCommon(game: Node) -> void:
	var police := _make_police(game)
	police.chances = [0.5, 0.35, 0.15]
	police.random.seed = 11
	var counts := [0, 0, 0]
	var well_placed := true
	for i in 600:
		police.reset(i % 2 == 1, 100.0)
		var placed: Array[float] = []
		for patrol in police.patrols:
			if patrol.state == police.State.PARKED:
				placed.append(patrol.position)
		counts[placed.size()] += 1
		for spot in placed:
			well_placed = well_placed and spot >= 300.0
		if placed.size() == 2:
			well_placed = well_placed and absf(placed[0] - placed[1]) >= police.MIN_SEPARATION
	_check(counts[0] > counts[1] and counts[1] > counts[2] and counts[2] > 0, "Most legs have no patrol, and two patrols are the rarest")
	_check(counts[0] > 240 and counts[0] < 360, "About half of the legs have no patrol")
	_check(well_placed, "Patrols start well ahead of the rider and apart from each other")
	police.free()


func update_SpeedingPastPatrol_StartsChaseWithFineForTheExcess(game: Node) -> void:
	for returning in [false, true]:
		var limit: int = game.route.speed_limit_at(game.route.LENGTH - 2000.0 if returning else 2000.0)
		for excess in [15.0, 25.0, 50.0]:
			var police := _make_police(game)
			var events := _record(police)
			_patrol_at(police, returning, 2000.0)
			police.update(0.01, 2000.5, limit + excess, 0.0)
			_check(police.chasing and events.started == [PoliceScript.fine_for(excess)], "Passing a patrol %s km/h over the limit starts a chase with the matching fine" % excess)
			police.free()


func update_SpeedingWithinToleranceOrSlowedDown_DoesNotStartChase(game: Node) -> void:
	var police := _make_police(game)
	var events := _record(police)
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 1990.0, 160.0, 0.0)
	_check(not police.chasing, "Speeding some way before the patrol is not noticed")
	police.update(0.01, 2000.5, 110.0, 0.0)
	_check(not police.chasing and events.started.is_empty(), "Ten km/h over the limit is tolerated")
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 2000.5, 110.5, 0.0)
	_check(police.chasing, "A little more than ten km/h over is not")
	police.free()


func update_JumpPastPatrol_DoesNotStartChase(game: Node) -> void:
	var police := _make_police(game)
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 2150.0, 160.0, 0.0)
	_check(not police.chasing, "Teleporting past a patrol, as the highway cheat does, is not seen")
	police.free()


func update_RiderStops_CaughtWithTheNormalFine(game: Node) -> void:
	var police := _make_police(game)
	var events := _record(police)
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 2000.5, 125.0, 0.0)
	_ride_until_done(police, 2000.5, 125.0, 40.0, 30.0)
	_check(events.caught == [[100, false]] and not police.chasing, "Stopping for the police pays the normal fine once")
	_check(events.escaped == 0 and police.patrols[0].state == police.State.STOPPED and police.patrols[0].vehicle.visible, "The patrol waits behind the stopped rider")
	police.dismiss()
	_check(not police.patrols[0].vehicle.visible, "The patrol leaves after the stop")
	police.free()


func update_RiderKeepsRidingWithPoliceBehind_CaughtEvadingForDoubleFine(game: Node) -> void:
	var police := _make_police(game)
	var events := _record(police)
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 2000.5, 125.0, 0.0)
	var time := _ride_until_done(police, 2000.5, 100.0, 0.0, 30.0)
	_check(events.caught == [[200, true]], "Riding on with the police close behind costs double")
	_check(time > police.EVADE_TIME and time < 20.0, "The police need time to catch up, then wait for the rider to stop")
	police.free()


func update_Chase_PatrolPullsInBehindRiderOnTheirLine(game: Node) -> void:
	var police := _make_police(game)
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 2000.5, 125.0, 0.0)
	var travel := 2000.5
	for i in 180:
		travel += 100.0 / 3.6 * STEP
		police.update(STEP, travel, 100.0, 0.5)
	var patrol: Dictionary = police.patrols[0]
	_check(patrol.position < travel and travel - patrol.position < 60.0, "The patrol chases close behind the rider")
	_check(is_equal_approx(patrol.lateral, 0.5) and patrol.vehicle.visible, "The patrol takes the rider's line and stays in view")
	police.free()


func update_RiderFarFasterThanPolice_EscapesByTheLead(game: Node) -> void:
	var police := _make_police(game)
	var events := _record(police)
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 2000.5, 150.0, 0.0)
	var time := _ride_until_done(police, 2000.5, 200.0, 0.0, 60.0)
	_check(events.escaped == 1 and events.caught.is_empty() and not police.chasing, "A much faster rider gets away")
	_check(time < police.ESCAPE_TIME and not police.patrols[0].vehicle.visible, "A big lead ends the chase early and the patrol is left behind")
	police.free()


func update_RiderMatchingPoliceSpeed_EscapesWhenTimeRunsOut(game: Node) -> void:
	var police := _make_police(game)
	var events := _record(police)
	_patrol_at(police, false, 2000.0)
	police.update(0.01, 2000.5, 150.0, 0.0)
	var time := _ride_until_done(police, 2000.5, 139.5, 0.0, 60.0)
	_check(events.escaped == 1 and events.caught.is_empty(), "A rider the police cannot catch eventually escapes")
	_check(absf(time - police.ESCAPE_TIME) < 0.1, "Escaping that way takes thirty seconds")
	police.free()


func update_PoliceMotorcycleChasing_IsHarderToOutrunThanCar(game: Node) -> void:
	# Rider's speed, then whether they escape a car and a motorcycle.
	var rides := [[game.BIKES[0].top_speed, false, false], [150.0, true, false], [160.0, true, false], [game.BIKES[1].top_speed, true, true], [game.BIKES[2].top_speed, true, true]]
	for returning in [false, true]:
		for ride in rides:
			var times: Array[float] = []
			for motorcycle in [false, true]:
				var police := _make_police(game)
				var events := _record(police)
				_patrol_at(police, returning, 2000.0, motorcycle)
				police.update(0.01, 2000.5, ride[0], 0.0)
				times.append(_ride_until_done(police, 2000.5, ride[0], 0.0, 60.0))
				var escapes: bool = ride[1 + int(motorcycle)]
				_check(events.escaped == int(escapes) and events.caught.size() == int(not escapes), "At %d km/h the rider %s a police %s" % [ride[0], "escapes" if escapes else "is caught by", "motorcycle" if motorcycle else "car"])
				police.free()
			if not ride[1] and not ride[2]:
				_check(times[1] < times[0], "The motorcycle catches a slow rider sooner than the car")
			elif ride[0] == game.BIKES[2].top_speed:
				_check(times[1] > times[0], "The motorcycle takes longer to shake off than the car")



## Rides the bike `tier` at full throttle from `speed`, losing speed at each upshift as
## the game does, until the pursuit ends. Returns whether the rider escaped clear of the police.
func _ride_flat_out(game: Node, police: Node3D, travel: float, speed: float, tier: int) -> bool:
	var bike: Dictionary = game.BIKES[tier]
	var shifts: Array = game.GEAR_UP_SPEEDS.map(func(at: float) -> float: return at * bike.top_speed / game.BASE_TOP_SPEED)
	var gear := shifts.filter(func(at: float) -> bool: return speed >= at).size()
	var events := _record(police)
	var time := 0.0
	while police.chasing and time < 60.0:
		speed = minf(bike.top_speed, speed + bike.acceleration * STEP)
		if gear < shifts.size() and speed >= shifts[gear]:
			gear += 1
			speed -= game.GEAR_SHIFT_SPEED_LOSS * bike.top_speed / game.BASE_TOP_SPEED
		travel += speed / 3.6 * STEP
		police.update(STEP, travel, speed, 0.0)
		time += STEP
	# The patrol is left where the chase ended.
	return events.escaped == 1 and travel - police.patrols[0].position > police.CATCH_RANGE


func update_PoliceMotorcycleChasing_FlatOutFromAnyPassingSpeedEscapesOn600AndUp(game: Node) -> void:
	for returning in [false, true]:
		for limit in [40.0, 60.0, 80.0, 100.0]:
			for tier in game.BIKES.size():
				var police := _make_police(game)
				_patrol_at(police, returning, 2000.0, true)
				# The patrol here is in a faster zone, so it is set off first.
				police.update(0.01, 2000.5, 150.0, 0.0)
				var escaped := _ride_flat_out(game, police, 2000.5, limit + 11.0, tier)
				_check(escaped == (tier > 0), "Passing a police motorcycle at %d km/h, then riding the %s flat out, %s" % [limit + 11.0, game.BIKES[tier].name, "gets away" if tier > 0 else "is caught"])
				police.free()


func update_TimeRunsOutWithPoliceInRange_CaughtEvadingNotEscaped(game: Node) -> void:
	for motorcycle in [false, true]:
		var police := _make_police(game)
		var events := _record(police)
		_patrol_at(police, false, 2000.0, motorcycle)
		police.update(0.01, 2000.5, 125.0, 0.0)
		# The patrol has caught up just as time is running out.
		police.chase_time = police.ESCAPE_TIME - 1.0
		police.patrols[0].position = 2000.5 - police.FOLLOW_GAP
		police.patrols[0].speed = 100.0 / 3.6
		_ride_until_done(police, 2000.5, 100.0, 0.0, 30.0)
		_check(events.escaped == 0 and events.caught == [[200, true]], "Time running out with the police right behind is not an escape")
		police.free()


func restart_DuringChase_ChargesDoubleFine(game: Node) -> void:
	_prepare_patrol_ride(game, true)
	game.police.chasing = true
	game.police.fine = 100
	game._update_siren()
	game.restart()
	_check(game.money == 800 and not game.police.chasing, "Restarting mid-chase costs the evasion fine")
	_check(game.message.text.contains("$200") and not game.siren_audio.playing, "The player is told of the fine and the siren stops")
	game.police.chasing = true
	game._new_game()
	_check(game.money == 0 and not game.police.chasing and not game.message.text.contains("Fined"), "A new game simply drops the chase")
	game.save_game.finish()


func on_police_escaped_FewSecondsLater_ClearsMessageButNotSaveError(game: Node) -> void:
	for save_error in [false, true]:
		_prepare_patrol_ride(game, false)
		game.police.patrols[0].state = game.police.State.GONE
		game._on_police_escaped()
		_check(game.message.text == "You lost the police.", "The escape is reported")
		if save_error:
			game.message.text = "Save failed: disk full"
		for i in int((game.NOTICE_DURATION + 0.5) / STEP):
			game._physics_process(STEP)
		var expected := "Save failed: disk full" if save_error else ""
		_check(game.message.text == expected, "The escape notice goes after a few seconds, leaving any save error")
	game.invincible = false
	game.restart()


func _prepare_patrol_ride(game: Node, returning: bool) -> void:
	game._new_game()
	game.returning = returning
	game.invincible = true
	game.police.chances = [0.0, 1.0]
	game.distance = 1970.0
	game.player_x = 0.0
	game.speed = 125.0
	game._reset_traffic()
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	var patrol: Dictionary = game.police.patrols[0]
	game.police._set_vehicle(patrol, false)
	patrol.state = game.police.State.PARKED
	patrol.position = 2000.0
	patrol.lateral = game.police._parked_lateral(2000.0)
	game.money = 1000


func physics_process_SpeedingPastPatrolThenStopping_PaysFineAndPausesRide(game: Node) -> void:
	for returning in [false, true]:
		_prepare_patrol_ride(game, returning)
		game.touch_inputs["accelerate"] = true
		var steps := 0
		while not game.police.chasing and steps < 300:
			game._physics_process(STEP)
			steps += 1
		var expected := 100 if not returning else 200
		_check(game.police.chasing and game.police.fine == expected, "Speeding past a patrol starts a chase on both legs")
		_check("POLICE" in game.navigation.text and game.siren_audio.playing, "The player is told to pull over and hears the siren")
		_check(game.message.text.contains("$%d" % expected), "The message names the fine")
		game.touch_inputs["accelerate"] = false
		game.touch_inputs["brake"] = true
		steps = 0
		while game.police_stop_remaining <= 0.0 and steps < 1500:
			game._physics_process(STEP)
			steps += 1
		game.touch_inputs["brake"] = false
		_check(game.police_stop_remaining > 0.0 and game.speed == 0.0 and not game.police.chasing, "The police stop the ride")
		_check(game.money == 1000 - expected and game.message.text.begins_with("Pulled over"), "The fine is taken from the player's money")
		_check(not game.siren_audio.playing and not game.engine_audio.playing, "The siren and engine fall silent during the stop")
		var saved: Dictionary = game.save_game.load_game()
		game.save_game.finish()
		_check(saved.money == 1000 - expected, "The fine is saved")
		var stopped_at: float = game.distance
		game._physics_process(game.POLICE_STOP_DURATION)
		_check(is_zero_approx(game.police_stop_remaining) and game.message.text.is_empty() and game.distance == stopped_at, "The ride carries on from the same spot")
		game.invincible = false
	game.restart()


func physics_process_PolicePatrolAbsent_NeverStartsChase(game: Node) -> void:
	_prepare_patrol_ride(game, false)
	game.police.patrols[0].state = game.police.State.GONE
	game.touch_inputs["accelerate"] = true
	for i in 240:
		game._physics_process(STEP)
	game.touch_inputs["accelerate"] = false
	_check(game.distance > 2000.0 and not game.police.chasing and game.money == 1000, "Speeding past nobody costs nothing")
	game.invincible = false
	game.restart()


func start_arrival_ChaseInProgress_FinesDoubleAndStillPaysWage(game: Node) -> void:
	game._new_game()
	game.money = 300
	game.returning = true
	game.police.chasing = true
	game.police.fine = 100
	game.distance = game.ROUTE_LENGTH - 0.1
	game.speed = 60.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game._physics_process(0.1)
	_check(not game.police.chasing and game.money == 300 - 200 + game.WAGE, "Reaching home mid-chase costs a double fine, then the wage is paid")
	_check(game.message.text.contains("Police") and not game.siren_audio.playing, "The player is told and the siren stops")
	game.restart()


func _reach_destination(game: Node, returning: bool, crash_count: int, money: int) -> void:
	game._new_game()
	game.money = money
	game.crashes = crash_count
	game.returning = returning
	game.distance = game.ROUTE_LENGTH - 0.1
	game.player_x = 0.0
	game.speed = 60.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game._physics_process(0.1)


func start_arrival_CleanRoundTrip_PaysWageOnceAtHome(game: Node) -> void:
	_reach_destination(game, false, 0, 0)
	_check(game.money == 0, "Reaching work pays nothing yet")
	game._finish_arrival()
	game.crashes = 0
	game.distance = game.ROUTE_LENGTH - 0.1
	game.speed = 60.0
	for i in game.car_offsets.size():
		game.car_offsets[i] = 10000.0
	game._physics_process(0.1)
	_check(game.money == game.WAGE and game.message.text.contains("$%d" % game.WAGE), "Getting home after a clean day pays the wage")
	_check(game.save_game.load_game().money == game.WAGE, "The wage is saved with the finished leg")
	game._finish_arrival()
	_check(game.money == game.WAGE and game.finished, "Skipping the scene does not pay again")
	game._load_game()
	_check(game.money == game.WAGE, "Loading the finished day does not pay again")
	game.restart()
	_check(game.money == game.WAGE, "Starting the next day keeps the money")


func start_arrival_CrashedDuringTheDay_PaysNoWage(game: Node) -> void:
	_reach_destination(game, true, 1, 50)
	_check(game.money == 50 and not game.message.text.contains("Paid"), "A day with a crash earns no wage")
	game.restart()


func crash_Impact_ChargesRepairsButNeverBelowZero(game: Node) -> void:
	game._new_game()
	game.money = 250
	game._crash()
	_check(game.money == 150 and game.message.text.contains("$100"), "A crash costs the repair bill")
	game._clear_crash()
	game.money = 40
	game._crash()
	_check(game.money == 0, "Money cannot go below zero")
	game._clear_crash()
	game.restart()


func crash_DuringChase_EndsChaseAndOnlyChargesRepairs(game: Node) -> void:
	_prepare_patrol_ride(game, false)
	game.invincible = false
	game.touch_inputs["accelerate"] = true
	var steps := 0
	while not game.police.chasing and steps < 300:
		game._physics_process(STEP)
		steps += 1
	game.touch_inputs["accelerate"] = false
	_check(game.police.chasing and game.siren_audio.playing, "The chase is on")
	game._crash()
	_check(not game.police.chasing and not game.siren_audio.playing, "A crash ends the chase and silences the siren")
	_check(game.money == 1000 - game.CRASH_REPAIR_COST, "The crash costs repairs but no fine")
	game._clear_crash()
	game.restart()


func on_police_caught_FineLargerThanMoney_TakesOnlyWhatThereIs(game: Node) -> void:
	game._new_game()
	game.money = 50
	game._on_police_caught(200, false)
	_check(game.money == 0 and game.message.text.contains("all you had"), "A fine cannot take more money than the player has")
	game.police_stop_remaining = 0.0
	game.restart()


func show_menu_WithAndWithoutGame_OffersRestartAndMotorcycles(game: Node) -> void:
	game._new_game()
	game.finished = true
	game._show_menu()
	_check(game.restart_button.visible and game.restart_button.text == "Next day" and not game.bikes_button.disabled, "A finished day offers the next day and the motorcycles")
	game.finished = false
	game._show_menu()
	_check(game.restart_button.text == "Restart commute", "A day in progress offers a restart")
	game.has_game = false
	game._show_menu()
	_check(not game.restart_button.visible and game.bikes_button.disabled, "Without a game there is nothing to restart or buy for")
	game.has_game = true
	game._resume_game()
	game.restart()


func buy_bike_NotAffordableOrOutOfOrder_KeepsMoneyAndBikes(game: Node) -> void:
	game._new_game()
	game.money = 899
	_check(not game._buy_bike(1) and game.money == 899 and game.bikes_owned == 0, "The 600 cc cannot be bought without enough money")
	game.money = 5000
	_check(not game._buy_bike(2) and game.money == 5000 and game.bikes_owned == 0, "The 1 L needs the 600 cc first")
	_check(not game._buy_bike(0) and not game._buy_bike(3), "Nothing else can be bought")


func buy_bike_Affordable_SpendsSavesAndRidesIt(game: Node) -> void:
	game._new_game()
	game.money = 1000
	_check(game._buy_bike(1), "The 600 cc can be bought")
	_check(game.money == 100 and game.bikes_owned == 1 and game.bike_tier == 1, "The price is paid and the new bike is ridden")
	_check(is_equal_approx(game.top_speed(), 170.0) and is_equal_approx(game.speedometer.max_speed, 180.0), "The bike has its own top speed and dial")
	var saved: Dictionary = game.save_game.load_game()
	_check(saved.money == 100 and saved.bikes_owned == 1 and saved.bike == 1, "The purchase is saved at once")
	game.money = 1800
	_check(game._buy_bike(2) and game.money == 0 and game.bikes_owned == 2 and is_equal_approx(game.top_speed(), 210.0), "The 1 L can be bought next")
	game._new_game()


func buy_bike_SaveFails_UndoesThePurchase(game: Node) -> void:
	game._new_game()
	game.money = 1000
	game.save_game.path = TEST_SAVE + "/invalid.json"
	_check(not game._buy_bike(1), "A purchase that cannot be saved is refused")
	game.save_game.path = TEST_SAVE
	_check(game.money == 1000 and game.bikes_owned == 0 and game.bike_tier == 0, "The money and bikes are put back")
	_check(game.menu_status.text.begins_with("Save failed: "), "The player is told why")
	game._new_game()


func buy_bike_DuringChase_IsRefused(game: Node) -> void:
	game._new_game()
	game.money = 1000
	game.police.chasing = true
	_check(not game._buy_bike(1) and not game._ride_bike(0), "Bikes cannot be changed during a chase")
	game._show_bikes(true)
	_check(game.bike_buttons[1].disabled, "The button is disabled during a chase")
	game.police.chasing = false
	game._show_bikes(false)
	game._new_game()


func ride_bike_OwnedAndUnownedBikes_SwitchesOnlyToOwned(game: Node) -> void:
	game._new_game()
	game.bikes_owned = 1
	game.bike_tier = 1
	game.speed = 160.0
	_check(game._ride_bike(0) and game.bike_tier == 0 and is_equal_approx(game.top_speed(), 130.0), "An owned bike can be ridden again")
	_check(is_equal_approx(game.speed, 130.0), "Switching to a slower bike limits the current speed")
	_check(not game._ride_bike(2) and game.bike_tier == 0, "A bike that is not owned cannot be ridden")
	game._show_bikes(true)
	_check(game.bike_buttons[0].text == "Riding" and game.bike_buttons[1].text == "Ride" and game.bike_buttons[2].text.begins_with("Buy"), "The panel shows what can be done with each bike")
	game._show_bikes(false)
	game._new_game()


func physics_process_EachBike_ReachesItsOwnTopSpeed(game: Node) -> void:
	for tier in 3:
		game._new_game()
		game.bikes_owned = 2
		game.bike_tier = tier
		game._apply_bike()
		game.distance = 500.0
		game.player_x = 0.0
		for i in game.car_offsets.size():
			game.car_offsets[i] = 10000.0
		game.touch_inputs["accelerate"] = true
		var previous := 0.0
		var faster := true
		for step in 100:
			game._physics_process(0.1)
			faster = faster and game.speed >= previous
			previous = game.speed
		game.touch_inputs["accelerate"] = false
		_check(is_equal_approx(game.speed, game.BIKES[tier].top_speed) and faster, "Bike %d reaches its own top speed and no more" % tier)
	game._new_game()


func sync_gear_FasterBike_ShiftsAtScaledSpeeds(game: Node) -> void:
	game._new_game()
	game.bikes_owned = 2
	game.bike_tier = 2
	game.speed = 30.0
	game._sync_gear()
	_check(game.gear == 1, "The 1 L is still in first gear at 30 km/h")
	game.speed = 40.0
	game._sync_gear()
	_check(game.gear == 2, "The 1 L changes up at a proportionally higher speed")
	game._new_game()


func new_game_AfterEarningAndBuying_WipesMoneyAndBikesButRestartKeepsThem(game: Node) -> void:
	game._new_game()
	game.money = 500
	game.bikes_owned = 2
	game.bike_tier = 2
	game.restart()
	_check(game.money == 500 and game.bikes_owned == 2 and game.bike_tier == 2, "Restarting the commute keeps money and bikes")
	game._restart_commute()
	_check(game.money == 500 and game.bike_tier == 2, "The menu's restart keeps money and bikes too")
	game._new_game()
	_check(game.money == 0 and game.bikes_owned == 0 and game.bike_tier == 0 and is_equal_approx(game.top_speed(), 130.0), "A new game starts with nothing but the 250 cc")
	_check(game.save_game.load_game().money == 0, "The wiped state is saved")


func save_game_MoneyAndBikes_SurviveReload(game: Node) -> void:
	var data := _progress_at(100.0)
	data.money = 1234
	data.bikes_owned = 2
	data.bike = 1
	_check(game.save_game.save(data), "Money and bikes save")
	var loaded: Dictionary = game.save_game.load_game()
	_check(loaded.money == 1234 and loaded.bikes_owned == 2 and loaded.bike == 1, "Money and bikes load again")
	game._load_game()
	_check(game.money == 1234 and game.bikes_owned == 2 and game.bike_tier == 1 and is_equal_approx(game.top_speed(), 170.0), "The game restores them")
	game._new_game()


func save_game_InvalidMoneyOrBikes_ReportsError(game: Node) -> void:
	for change in [{"money": -1}, {"money": 1.5}, {"bikes_owned": 3}, {"bike": 1}, {"bike": -1}]:
		var data := _progress_at(100.0)
		data.merge(change, true)
		_check(not game.save_game.save(data) and not game.save_game.error.is_empty(), "Out-of-range %s is refused" % [change])
	var missing := _progress_at(100.0)
	missing.erase("money")
	_check(not game.save_game.save(missing), "Money must be provided")


func load_game_Version1Database_UpgradesKeepingProgress(game: Node) -> void:
	var db: Object = ClassDB.instantiate("SQLite")
	db.path = V1_SAVE
	db.verbosity_level = 0
	_check(db.open_db(), "Version 1 test database opens")
	for statement in [
		"CREATE TABLE progress (id INTEGER PRIMARY KEY CHECK(id = 1), distance REAL NOT NULL, speed REAL NOT NULL, player_x REAL NOT NULL, is_returning INTEGER NOT NULL CHECK(is_returning IN (0, 1)), finished INTEGER NOT NULL CHECK(finished IN (0, 1)), crashes INTEGER NOT NULL);",
		"CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);",
		"INSERT INTO progress VALUES (1, 321.0, 40.0, 0.5, 1, 0, 2);",
		"PRAGMA user_version = 1;"
	]:
		_check(db.query(statement), "Version 1 test database is built")
	db.close_db()
	game.save_game.path = V1_SAVE
	var loaded: Dictionary = game.save_game.load_game()
	_check(loaded.get("distance") == 321.0 and loaded.crashes == 2 and loaded.returning, "An older save keeps its ride")
	_check(loaded.get("money") == 0 and loaded.get("bikes_owned") == 0 and loaded.get("bike") == 0, "An older save starts with no money and the 250 cc")
	var data := loaded.duplicate()
	data.money = 55
	data.bikes_owned = 1
	data.bike = 1
	_check(game.save_game.save(data), "The upgraded database saves")
	var reloaded: Dictionary = game.save_game.load_game()
	_check(reloaded.money == 55 and reloaded.bikes_owned == 1 and reloaded.bike == 1 and reloaded.distance == 321.0, "The upgraded database keeps new and old values")
	db.open_db()
	db.query("PRAGMA user_version;")
	_check(int(db.query_result[0].user_version) == 3, "The database is marked as version 3")
	db.query("PRAGMA user_version = 4;")
	db.close_db()
	game.save_game.load_game()
	_check(not game.save_game.error.is_empty(), "A database from a newer game is refused")
	game.save_game.path = TEST_SAVE


func _painted_with(model: Node, color: Color) -> bool:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_surface_override_material(surface) as BaseMaterial3D
			if material != null and material.albedo_color.is_equal_approx(color):
				return true
	return false


func new_game_ChosenPaint_IsAppliedToEveryBikeAndSaved(game: Node) -> void:
	var blue: Color = game.BIKE_COLORS[1].color
	game._new_game(1)
	_check(game.bike_color == 1, "The chosen paint is remembered")
	_check(_painted_with(game.bike, blue), "The chosen paint is on the bike")
	_check(_painted_with(game.wreck, blue), "The chosen paint is on the wreck")
	game.money = 5000
	game.bikes_owned = 0
	_check(game._buy_bike(2) == false and game._buy_bike(1) == true, "A bike can be bought in the chosen paint")
	_check(_painted_with(game.bike, blue), "Buying a bigger bike keeps the paint")
	_check(game.save_game.load_game().color == 1, "The paint is saved")
	game._new_game(0)
	_check(game.bike_color == 0 and not _painted_with(game.bike, blue), "The first paint restores the model's own red")
	game._new_game(99)
	_check(game.bike_color == game.BIKE_COLORS.size() - 1, "An unknown paint is limited to the palette")
	game._new_game()


func new_game_PaintPanel_StartsTheGameInTheChosenPaint(game: Node) -> void:
	game._new_game()
	game._show_menu()
	game.new_game_button.pressed.emit()
	_check(not game.paint_panel.visible, "An existing game asks for confirmation before offering paints")
	game._show_paint(true)
	_check(game.paint_panel.visible and not game.menu_buttons.visible, "The paint panel replaces the menu")
	_check(game.paint_previews.size() == game.BIKE_COLORS.size(), "Each paint has a picture of the bike")
	for index in range(1, game.paint_previews.size()):
		_check(_painted_with(game.paint_previews[index], game.BIKE_COLORS[index].color) and game.paint_buttons[index].icon != null, "Button %d shows the bike in its paint" % index)
	game.paint_buttons[3].pressed.emit()
	_check(game.paint_choice == 3 and game.paint_buttons[3].button_pressed and not game.paint_buttons[0].button_pressed, "Choosing a paint highlights only that one")
	_check(not game.playing, "Choosing a paint does not start the ride")
	game._show_paint(false)
	_check(game.menu_buttons.visible and not game.paint_panel.visible, "Back returns to the menu")
	game._show_paint(true)
	game._new_game(game.paint_choice)
	_check(game.paint_previews.size() == game.BIKE_COLORS.size(), "Reopening the panel reuses the pictures")
	_check(game.playing and game.bike_color == 3 and not game.menu_layer.visible, "Start begins a ride in the chosen paint")
	game.paint_choice = 0
	game._new_game()


func save_game_InvalidPaint_ReportsError(game: Node) -> void:
	for color in [-1, game.save_game.BIKE_COLORS, 1.5]:
		var data := _progress_at(100.0)
		data.color = color
		_check(not game.save_game.save(data) and not game.save_game.error.is_empty(), "Paint %s is refused" % [color])
	var missing := _progress_at(100.0)
	missing.erase("color")
	_check(not game.save_game.save(missing), "The paint must be provided")
	_check(game.save_game.BIKE_COLORS == game.BIKE_COLORS.size(), "The save accepts exactly the palette")


func load_game_Version2Database_UpgradesWithDefaultPaint(game: Node) -> void:
	var db: Object = ClassDB.instantiate("SQLite")
	db.path = V2_SAVE
	db.verbosity_level = 0
	_check(db.open_db(), "Version 2 test database opens")
	for statement in [
		"CREATE TABLE progress (id INTEGER PRIMARY KEY CHECK(id = 1), distance REAL NOT NULL, speed REAL NOT NULL, player_x REAL NOT NULL, is_returning INTEGER NOT NULL CHECK(is_returning IN (0, 1)), finished INTEGER NOT NULL CHECK(finished IN (0, 1)), crashes INTEGER NOT NULL, money INTEGER NOT NULL DEFAULT 0, bikes_owned INTEGER NOT NULL DEFAULT 0, bike INTEGER NOT NULL DEFAULT 0);",
		"CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);",
		"INSERT INTO progress VALUES (1, 456.0, 30.0, 0.5, 0, 0, 1, 700, 1, 1);",
		"PRAGMA user_version = 2;"
	]:
		_check(db.query(statement), "Version 2 test database is built")
	db.close_db()
	game.save_game.path = V2_SAVE
	var loaded: Dictionary = game.save_game.load_game()
	_check(loaded.get("distance") == 456.0 and loaded.money == 700 and loaded.bikes_owned == 1 and loaded.bike == 1, "A version 2 save keeps its ride, money and bikes")
	_check(loaded.get("color") == 0, "A version 2 save starts with the first paint")
	loaded.color = 4
	_check(game.save_game.save(loaded) and game.save_game.load_game().color == 4, "The upgraded database keeps a new paint")
	game.save_game.path = TEST_SAVE


func update_gear_Upshift_DropsSpeedALittleWithoutShiftingBack(game: Node) -> void:
	game._new_game()
	game.speed = game._gear_up_speed(0) + 0.1
	var before: float = game.speed
	game._update_gear()
	var lost: float = before - game.speed
	_check(game.gear == 2 and lost > 0.5 and lost < game.GEAR_DOWNSHIFT_MARGIN, "An upshift costs a little speed")
	game._update_gear()
	_check(game.gear == 2, "The bike stays in the higher gear after the drop")
	game.speed = 0.5
	game._sync_gear()
	game.speed = 0.0
	game._update_gear()
	_check(game.speed == 0.0, "Shifting never makes the speed negative")


func physics_process_Crash_AmbulanceCollectsTheRiderThenLeaves(game: Node) -> void:
	game._new_game()
	game._crash()
	_check(game.crash_remaining == game.CRASH_DURATION and not game.ambulance.visible and game.fallen_rider.visible, "The rider lies alone just after the crash")
	game._physics_process(game.AMBULANCE_ARRIVES + 0.5)
	_check(game.ambulance.visible and game.ambulance.position.z > game.AMBULANCE_STOP_Z, "The ambulance comes in from behind")
	_check(game.siren_audio.playing, "Its siren sounds")
	game._physics_process(game.AMBULANCE_STOPS - game.AMBULANCE_ARRIVES)
	_check(is_equal_approx(game.ambulance.position.z, game.AMBULANCE_STOP_Z) and game.fallen_rider.visible, "It stops beside the wreck before loading")
	game._physics_process(game.AMBULANCE_LOADS - game.AMBULANCE_STOPS + 0.1)
	_check(not game.fallen_rider.visible and game.message.text.contains("ambulance"), "The rider is taken away")
	game._physics_process(game.AMBULANCE_LEAVES - game.AMBULANCE_LOADS + 0.5)
	_check(game.ambulance.position.z < game.AMBULANCE_STOP_Z, "The ambulance drives off")
	game._physics_process(game.CRASH_DURATION)
	_check(not game.ambulance.visible and game.fallen_rider.visible and not game.siren_audio.playing and game.crash_remaining == 0.0, "The restarted ride has no ambulance or siren")
	game._crash()
	game._clear_crash()
	_check(not game.ambulance.visible and game.fallen_rider.visible, "Clearing a crash resets the scene")
	# Let the saves the crashes started finish before later tests change the save path.
	game.save_game.finish()


func ambulance_CrashRoute_MoveAroundNearbyTraffic(game: Node) -> void:
	game._new_game()
	game.distance = 3000.0
	game.player_x = 0.0
	game._crash()
	game.car_offsets[2] = game.AMBULANCE_STOP_Z
	game.ambulance_lateral = game.wreck.position.x + game.AMBULANCE_OFFSET
	var target: float = game._ambulance_target_lateral(game.AMBULANCE_STOP_Z)
	_check(target != game.wreck.position.x + game.AMBULANCE_OFFSET, "The ambulance chooses a clear lane beside nearby traffic")
	_check(game._ambulance_traffic_clear(target, game.AMBULANCE_STOP_Z), "The selected ambulance lane is clear")
	game.save_game.finish()


func ambulance_Built_StandsOnTheRoadWithFlashingBeacons(game: Node) -> void:
	var lights: Array[StandardMaterial3D] = []
	var van: Node3D = game.Models.ambulance(lights)
	var bounds: AABB = game.Models.model_bounds(van)
	_check(absf(bounds.position.y) < 0.05 and bounds.size.y > 2.3 and bounds.size.z > 5.0, "The ambulance is van-sized and stands on the road")
	_check(bounds.end.x < game.AMBULANCE_OFFSET, "The ambulance passes beside the camera and the wreck")
	var used := {}
	for mesh: MeshInstance3D in van.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			used[mesh.get_active_material(surface)] = true
	_check(lights.size() == 2 and used.has(lights[0]) and used.has(lights[1]), "Both beacon colours are on the model")
	van.free()


func patrol_vehicle_CarAndMotorcycle_FlashTheSameBeaconsUpCloseAndFarAway(game: Node) -> void:
	for motorcycle in [false, true]:
		var lights: Array[StandardMaterial3D] = []
		var vehicle: Node3D = game.Models.police_motorcycle(lights) if motorcycle else game.Models.police_car(lights)
		var bounds: AABB = game.Models.model_bounds(vehicle.get_child(0))
		_check(absf(bounds.position.y) < 0.05 and (bounds.size.x < 1.2) == motorcycle, "The vehicle has the right size and stands on the road")
		for level in 2:
			var used := {}
			for mesh: MeshInstance3D in vehicle.get_child(level).find_children("*", "MeshInstance3D", true, false):
				for surface in mesh.mesh.get_surface_count():
					used[mesh.get_active_material(surface)] = true
			_check(lights.size() == 2 and used.has(lights[0]) and used.has(lights[1]), "Both beacon colours flash at detail level %d" % level)
		vehicle.free()


func police_reset_ManyLegs_UsesBothCarsAndMotorcycles(game: Node) -> void:
	var police: Node3D = game.police
	var chances: Array = police.chances
	police.chances = [0.0, 0.0, 1.0]
	var motorcycles := 0
	var total := 0
	for i in 100:
		police.reset(i % 2 == 1, 0.0)
		for patrol in police.patrols:
			if patrol.state != police.State.PARKED:
				continue
			total += 1
			motorcycles += int(patrol.motorcycle)
			var spare: Node3D = patrol.vehicles[int(not patrol.motorcycle)].vehicle
			_check(patrol.vehicle == patrol.vehicles[int(patrol.motorcycle)].vehicle and not spare.visible, "Only the chosen vehicle is shown")
	_check(motorcycles > total / 4 and motorcycles < total * 3 / 4, "Patrols are a mix of cars and motorcycles")
	police.chances = chances
	police.reset(false, 0.0)
