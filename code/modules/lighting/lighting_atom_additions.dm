
/turf
	///Lumcount added by sources other than lighting datum objects, such as the overlay lighting component.
	var/dynamic_lumcount = 0

/atom
	var/light_power = 1 // Intensity of the light.
	/// Halo diameter in pixels. Null scales with light range, zero disables bloom.
	var/bloom_size
	/// Offset from the sprite's tile center in pixels, positive right and up.
	var/bloom_offset_x = 0
	var/bloom_offset_y = 0
	///Range of the maximum brightness of light in tiles. Zero means no light.
	var/light_inner_range = 0
	///Range where light begins to taper into darkness in tiles.
	var/light_outer_range = 0
	///Adjusts curve for falloff gradient
	var/light_falloff_curve = LIGHTING_DEFAULT_FALLOFF_CURVE
	var/light_depth = 1 // how many zs we can go down through open spaces
	var/light_height = 1
	var/light_color     // Hexadecimal RGB string representing the colour of the light.
	///Boolean variable for toggleable lights. Has no effect without the proper light_system, light_range and light_power values.
	var/light_on = TRUE

	var/tmp/datum/light_source/light // Our light source. Don't fuck with this directly unless you have a good reason!
	var/tmp/list/light_sources       // Any light sources that are "inside" of us, for example, if src here was a mob that's carrying a flashlight, that flashlight's light source would be part of this list.

	var/light_system = STATIC_LIGHT
	///Bitflags to determine lighting-related atom properties.
	var/light_flags = NONE


/atom/movable
	///Lazylist to keep track on the sources of illumination.
	var/list/affected_dynamic_lights
	///Highest-intensity light affecting us, which determines our visibility.
	var/affecting_dynamic_lumi = 0

/atom/movable/Initialize(mapload, ...)
	. = ..()
	if((light_system == MOVABLE_LIGHT) && !istype(src, /atom/movable/outdoor_effect) && !istype(src, /atom/movable/lighting_object))
		AddComponent(/datum/component/overlay_lighting)
	if (has_initial_mana_pool && can_have_mana_pool())
		mana_pool = initialize_mana_pool()
		after_manapool_init()

///Keeps track of the sources of dynamic luminosity and updates our visibility with the highest.
/atom/movable/proc/update_dynamic_luminosity()
	var/highest = 0
	for(var/i in affected_dynamic_lights)
		if(affected_dynamic_lights[i] <= highest)
			continue
		highest = affected_dynamic_lights[i]
	if(highest == affecting_dynamic_lumi)
		return
	luminosity -= affecting_dynamic_lumi
	affecting_dynamic_lumi = highest
	luminosity += affecting_dynamic_lumi


///Helper to change several lighting overlay settings.
/atom/movable/proc/set_light_range_power_color(range, power, color)
	set_light_range(range)
	set_light_power(power)
	set_light_color(color)

/obj/effect/overlay/light_visible
	name = ""
	icon = 'icons/effects/light_overlays/light_32.dmi'
	icon_state = "light2"
	plane = O_LIGHTING_VISUAL_PLANE
	appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	alpha = 0
	vis_flags = NONE
	blocks_emissive = NONE

/// A small, non-interactive glow independent of the light mask's range offset.
/atom/movable/light_bloom
	name = ""
	icon = 'icons/effects/light_overlays/light_64.dmi'
	icon_state = "light2"
	plane = GAME_PLANE_UPPER
	blend_mode = BLEND_ADD
	appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blocks_emissive = NONE
	pixel_x = -16
	pixel_y = -16

/atom/movable/light_bloom/proc/configure(atom/emitter, radius, power)
	if(radius <= 0 || power <= 0 || emitter.bloom_size == 0)
		alpha = 0
		return
	var/diameter = emitter.bloom_size || clamp(10 + 2 * radius, 12, 30)
	color = emitter.light_color
	alpha = clamp(round((8 + 5 * radius) * sqrt(power)), 1, 72)
	transform = matrix().Scale(diameter / 64)
	emitter.position_bloom(src)

/// Override for sprites whose flame moves between directions or icon states.
/atom/proc/position_bloom(atom/movable/light_bloom/halo)
	halo.pixel_x = initial(halo.pixel_x) + bloom_offset_x
	halo.pixel_y = initial(halo.pixel_y) + bloom_offset_y
