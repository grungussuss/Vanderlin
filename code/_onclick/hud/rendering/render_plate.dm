/*!
 * Custom rendering solution to allow for advanced effects
 * We (ab)use plane masters and render source/target to cheaply render 2+ planes as 1
 * if you want to read more read the _render_readme.md
 */


/**
 * Render relay object assigned to a plane master to be able to relay it's render onto other planes that are not it's own
 */
/atom/movable/render_plane_relay
	screen_loc = "-4,1"
	layer = -1
	plane = 0
	appearance_flags = PASS_MOUSE | NO_CLIENT_COLOR | KEEP_TOGETHER

/**
 * ## Rendering plate
 *
 * Acts like a plane master, but for plane masters
 * Renders other planes onto this plane, through the use of render objects
 * Any effects applied onto this plane will act on the unified plane
 * IE a bulge filter will apply as if the world was one object
 * remember that once planes are unified on a render plate you cant change the layering of them!
 */
/atom/movable/screen/plane_master/rendering_plate
	name = "default rendering plate"


///this plate renders the final screen to show to the player
/atom/movable/screen/plane_master/rendering_plate/master
	name = "master rendering plate"
	plane = RENDER_PLANE_MASTER
	render_relay_plane = null
	generate_render_target = FALSE

///renders general in charachter game objects
/atom/movable/screen/plane_master/rendering_plate/game_world
	name = "game rendering plate"
	plane = RENDER_PLANE_GAME
	render_target = RENDER_PLANE_GAME_RENDER_TARGET
	render_relay_plane = RENDER_PLANE_GAME_PROCESSING

/atom/movable/screen/plane_master/rendering_plate/game_world_processing
	name = "game processing rendering plate"
	plane = RENDER_PLANE_GAME_PROCESSING
	render_relay_plane = RENDER_PLANE_GAME_POST_PROCESSING
	var/chromatic_intensity = 0

/atom/movable/screen/plane_master/rendering_plate/game_world_processing/backdrop(mob/mymob)
	. = ..()
	remove_filter("black")
	remove_filter("red")
	remove_filter("green")
	remove_filter("blue")
	add_filter("black", 1, layering_filter(render_source = RENDER_PLANE_GAME_RENDER_TARGET, color = "#000000FF"))
	add_filter("red", 2, layering_filter(render_source = RENDER_PLANE_GAME_RENDER_TARGET, color = "#FF000001"))
	add_filter("green", 3, layering_filter(render_source = RENDER_PLANE_GAME_RENDER_TARGET, color = "#00FF0001"))
	add_filter("blue", 4, layering_filter(render_source = RENDER_PLANE_GAME_RENDER_TARGET, color = "#0000FF01"))

/atom/movable/screen/plane_master/rendering_plate/game_world_post_processing
	name = "game post-processing rendering plate"
	plane = RENDER_PLANE_GAME_POST_PROCESSING
	render_relay_plane = RENDER_PLANE_MASTER
	var/area/tint_area
	var/mob/tint_viewer

/atom/movable/screen/plane_master/rendering_plate/game_world_post_processing/Initialize()
	. = ..()
	// Tint the lit world using its luminance. Black stays black and the tint fades out at 35% luma.
	var/list/shadow_tint = list(
		1.15 * LUMA_R, 0.55 * LUMA_R, 2.1 * LUMA_R, -0.3 * LUMA_R,
		1.15 * LUMA_G, 0.55 * LUMA_G, 2.1 * LUMA_G, -0.3 * LUMA_G,
		1.15 * LUMA_B, 0.55 * LUMA_B, 2.1 * LUMA_B, -0.3 * LUMA_B,
		0, 0, 0, 0.105,
		0, 0, 0, 0)
	add_filter("purple_shadows", 1, layering_filter(render_source = RENDER_PLANE_GAME_RENDER_TARGET, color = shadow_tint))
	add_filter("tile_visibility", 2, alpha_mask_filter(render_source = VISIBILITY_FADE_TARGET))

/atom/movable/screen/plane_master/rendering_plate/game_world_post_processing/backdrop(mob/mymob)
	. = ..()
	if(tint_viewer != mymob)
		if(tint_viewer)
			UnregisterSignal(tint_viewer, COMSIG_ENTER_AREA)
		tint_viewer = mymob
		RegisterSignal(mymob, COMSIG_ENTER_AREA, PROC_REF(change_tint_area))
	change_tint_area(mymob, get_area(mymob))

/atom/movable/screen/plane_master/rendering_plate/game_world_post_processing/proc/change_tint_area(mob/viewer, area/destination)
	SIGNAL_HANDLER
	if(tint_area == destination)
		return
	if(tint_area)
		UnregisterSignal(tint_area, COMSIG_AREA_LIGHT_TINT)
	tint_area = destination
	if(tint_area)
		RegisterSignal(tint_area, COMSIG_AREA_LIGHT_TINT, PROC_REF(fade_area_tint))
	fade_area_tint(tint_area)

/atom/movable/screen/plane_master/rendering_plate/game_world_post_processing/proc/fade_area_tint(area/source)
	SIGNAL_HANDLER
	animate(src, color = source?.ambient_light_tint || "#ffffff", time = 1.5 SECONDS, easing = SINE_EASING)

/atom/movable/screen/plane_master/rendering_plate/game_world_post_processing/Destroy()
	tint_viewer = null
	tint_area = null
	return ..()

///render plate for OOC stuff like ghosts, hud-screen effects, etc
/atom/movable/screen/plane_master/rendering_plate/non_game
	name = "non-game rendering plate"
	plane = RENDER_PLANE_NON_GAME
	render_target = RENDER_PLANE_NON_GAME_RENDER_TARGET
	render_relay_plane = RENDER_PLANE_NON_GAME_PROCESSING

/atom/movable/screen/plane_master/rendering_plate/non_game_processing
	name = "non-game processing rendering plate"
	plane = RENDER_PLANE_NON_GAME_PROCESSING
	render_relay_plane = RENDER_PLANE_NON_GAME_POST_PROCESSING

/atom/movable/screen/plane_master/rendering_plate/non_game_post_processing
	name = "non-game post-processing rendering plate"
	plane = RENDER_PLANE_NON_GAME_POST_PROCESSING
	render_relay_plane = RENDER_PLANE_MASTER

/**
 * Plane master proc called in backdrop() that creates a relay object, sets it as needed and then adds it to the clients screen
 * Sets:
 * * layer from plane to avoid z-fighting
 * * plane to relay the render to
 * * render_source so that the plane will render on this object
 * * mouse opacity to ensure proper mouse hit tracking
 * * name for debugging purposes
 * Other vars such as alpha will automatically be applied with the render source
 * Arguments:
 * * mymob: mob whose plane is being backdropped
 * * relay_plane: plane we are relaying this plane master to
 */
/atom/movable/screen/plane_master/proc/relay_render_to_plane(mob/mymob, relay_plane)
	if(!mymob.client)
		return

	if(relay in mymob.client.screen) //backdrop can be called multiple times
		return

	if(!render_target && generate_render_target)
		render_target = "*[name]: AUTOGENERATED RENDER TGT"

	relay = new()
	relay.render_source = render_target
	relay.plane = relay_plane
	relay.layer = (plane + abs(LOWEST_EVER_PLANE)) * 0.5 //layer must be positive but can be a decimal
	if(blend_mode_override)
		relay.blend_mode = blend_mode_override
	else
		relay.blend_mode = blend_mode

	relay.mouse_opacity = mouse_opacity
	relay.name = render_target
	mymob.client.screen += relay

	if(blend_mode != BLEND_MULTIPLY) //internal snowflake do not touch
		blend_mode = BLEND_DEFAULT
