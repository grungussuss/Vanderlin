/area
	luminosity           = TRUE
	var/dynamic_lighting = DYNAMIC_LIGHTING_FORCED
	/// Running RGB totals avoid scanning the area when a light changes or a player enters.
	var/ambient_red = 0
	var/ambient_green = 0
	var/ambient_blue = 0
	var/ambient_light_tint = "#ffffff"

/area/proc/adjust_ambient_light(red, green, blue)
	ambient_red += red
	ambient_green += green
	ambient_blue += blue
	// Normalize against the strongest channel. A neutral baseline keeps tiny lights subtle.
	var/peak = max(ambient_red, ambient_green, ambient_blue)
	var/scale = 45 / max(255 * 4, peak)
	var/new_tint = rgb(
		round(255 - (peak - ambient_red) * scale),
		round(255 - (peak - ambient_green) * scale),
		round(255 - (peak - ambient_blue) * scale))
	if(new_tint == ambient_light_tint)
		return
	ambient_light_tint = new_tint
	SEND_SIGNAL(src, COMSIG_AREA_LIGHT_TINT)

/// One reversible contribution per light, independent of how many tiles it illuminates.
/datum/area_light_sample
	var/area/registered_area
	var/tint
	var/weight = 0
	var/red = 0
	var/green = 0
	var/blue = 0

/datum/area_light_sample/proc/update(area/destination, atom/emitter)
	var/new_weight = clamp(round(emitter.light_outer_range * emitter.light_power), 0, 32)
	if(!new_weight)
		destination = null
	var/new_tint = emitter.light_color || "#ffffff"
	if(registered_area == destination && weight == new_weight && tint == new_tint)
		return
	if(registered_area != destination)
		registered_area?.adjust_ambient_light(-red, -green, -blue)
		registered_area = destination
		red = green = blue = 0
	weight = new_weight
	tint = new_tint
	if(!destination)
		return
	var/new_red = GetRedPart(tint) * weight
	var/new_green = GetGreenPart(tint) * weight
	var/new_blue = GetBluePart(tint) * weight
	destination.adjust_ambient_light(new_red - red, new_green - green, new_blue - blue)
	red = new_red
	green = new_green
	blue = new_blue

/datum/area_light_sample/Destroy()
	registered_area?.adjust_ambient_light(-red, -green, -blue)
	registered_area = null
	return ..()

/area/proc/set_dynamic_lighting(new_dynamic_lighting = DYNAMIC_LIGHTING_ENABLED)
	if (new_dynamic_lighting == dynamic_lighting)
		return FALSE

	dynamic_lighting = new_dynamic_lighting

	if (IS_DYNAMIC_LIGHTING(src))
		cut_overlay(/obj/effect/fullbright)
		for (var/turf/T in src)
			if (IS_DYNAMIC_LIGHTING(T))
				T.lighting_build_overlay()

	else
		add_overlay(/obj/effect/fullbright)
		for (var/turf/T in src)
			if (T.lighting_object)
				T.lighting_clear_overlay()

	return TRUE

/area/vv_edit_var(var_name, var_value)
	switch(var_name)
		if("dynamic_lighting")
			set_dynamic_lighting(var_value)
			return TRUE
	return ..()
