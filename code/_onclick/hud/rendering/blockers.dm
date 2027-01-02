/// Keep an exact copy of the visible tile footprint to clip sprites that extend past it.
/atom/movable/screen/plane_master/visible_tiles
	name = "visible tiles"
	plane = VISIBLE_TILES_PLANE
	render_target = VISIBLE_TILES_TARGET
	render_relay_plane = VISIBILITY_FADE_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/plane_master/visibility_fade
	name = "visibility fade"
	plane = VISIBILITY_FADE_PLANE
	render_target = VISIBILITY_FADE_TARGET
	render_relay_plane = null
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/plane_master/visibility_fade/Initialize()
	. = ..()
	// At an exposed corner of a hidden tile, three of four quadrants are visible.
	// Fade from 75% coverage so the mask reaches black before the square clip at that corner.
	add_filter("feather", 1, gauss_blur_filter(10))
	add_filter("inner_fade", 2, color_matrix_filter(list(
		1, 0, 0, 0,
		0, 1, 0, 0,
		0, 0, 1, 0,
		0, 0, 0, 4,
		0, 0, 0, -3)))
	add_filter("clip", 3, alpha_mask_filter(render_source = VISIBLE_TILES_TARGET))

/// Contains all shadow cone masks, whose image overrides are displayed only to their respective owners.
/atom/movable/screen/plane_master/field_of_vision_mask
	name = "field of vision mask plane master"
	plane = FIELD_OF_VISION_MASK_PLANE
	render_target = FIELD_OF_VISION_MASK_RENDER_TARGET
	blend_mode = BLEND_OVERLAY
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	render_relay_plane = null

/atom/movable/screen/plane_master/field_of_vision_mask/Initialize()
	. = ..()
	add_filter("vision_cone_blocker", 100, alpha_mask_filter(render_source = FIELD_OF_VISION_BLOCKER_RENDER_TARGET, flags = MASK_INVERSE))

/// Used to display the owner through the FoV mask
/atom/movable/screen/plane_master/field_of_vision_blocker
	name = "field of vision blocker plane master"
	plane = FIELD_OF_VISION_BLOCKER_PLANE
	render_target = FIELD_OF_VISION_BLOCKER_RENDER_TARGET
	blend_mode = BLEND_OVERLAY
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	render_relay_plane = null
