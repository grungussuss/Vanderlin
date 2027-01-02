// Camera mob, used by AI camera and blob.

/mob/camera
	name = "camera mob"
	density = FALSE
	move_force = INFINITY
	move_resist = INFINITY
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	see_in_dark = 7
	invisibility = INVISIBILITY_ABSTRACT // No one can see us
	sight = SEE_SELF
	var/static_visibility_range = 16
	var/use_static = USE_STATIC_NONE // currently none but later will be different
	var/use_visibility = FALSE
	var/list/visibleCameraChunks = list()

/mob/camera/proc/GetViewerClient()
	if(client)
		return client
	return null

/mob/camera/primogenitor/proc/update_visibility()
	if(use_static != USE_STATIC_NONE)
		GLOB.cameranet.visibility(src, client, use_static = use_static)

/mob/camera/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_GODMODE, INNATE_TRAIT)

/mob/camera/forceMove(atom/destination)
	var/oldloc = loc
	loc = destination
	Moved(oldloc, NONE, TRUE)

/mob/camera/canUseStorage()
	return FALSE

/mob/camera/emote(act, m_type = null, message = null, intentional = FALSE, force_silence = FALSE, forced = FALSE, targeted = FALSE)
	return
