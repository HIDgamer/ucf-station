/mob/living/grafted_head
	name = "grafted head"
	real_name = "grafted head"
	var/datum/component/grafted_head/graft

/mob/living/grafted_head/Initialize(mapload)
	. = ..()
	add_traits(list(TRAIT_GODMODE, TRAIT_IMMOBILIZED, TRAIT_HANDS_BLOCKED), INNATE_TRAIT)

/mob/living/grafted_head/Destroy()
	graft = null
	return ..()

/mob/living/grafted_head/Login()
	. = ..()
	if(!. || !client)
		return
	to_chat(src, span_notice("You're a head along for the ride. You can look around and talk, but someone else is steering."))

/mob/living/grafted_head/can_speak(allow_mimes = FALSE)
	return ..() && graft?.passenger_can_speak()

/mob/living/grafted_head/can_suicide()
	to_chat(src, span_warning("You can't do that as a grafted head."))
	return FALSE

/mob/living/carbon/human/can_suicide()
	var/datum/component/grafted_head/graft = GetComponent(/datum/component/grafted_head)
	if(graft?.swapped)
		to_chat(src, span_warning("This body isn't yours to end."))
		return FALSE
	return ..()
