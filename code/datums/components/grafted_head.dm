/datum/component/grafted_head
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/obj/item/bodypart/head/head
	var/mob/living/grafted_head/passenger
	/// TRUE while the grafted head is the one steering the body
	var/swapped = FALSE
	var/facing = SOUTH
	var/list/head_overlays
	var/datum/action/innate/grafted_head_control/host_action
	var/datum/action/innate/grafted_head_control/take_back/passenger_action

/datum/component/grafted_head/Initialize(obj/item/bodypart/head/donor)
	if(!ishuman(parent) || !istype(donor) || !donor.brain)
		return COMPONENT_INCOMPATIBLE
	var/mob/living/carbon/human/host = parent
	head = donor
	head.forceMove(host)
	set_organ_decay(FALSE)

	passenger = new(host)
	passenger.graft = src
	head.brainmob?.mind?.transfer_to(passenger)
	refresh_passenger()

	host_action = new(src)
	host_action.Grant(host)
	passenger_action = new(src)

	head_overlays = list()
	for(var/direction in GLOB.cardinals)
		head_overlays["[direction]"] = build_head_overlays(direction)
	facing = get_facing(host.dir)
	host.add_overlay(head_overlays["[facing]"])

	if(host.stat == DEAD)
		passenger.death()

	RegisterSignal(head, COMSIG_MOVABLE_MOVED, PROC_REF(on_head_moved))
	RegisterSignal(head, COMSIG_QDELETING, PROC_REF(on_part_deleted))
	RegisterSignal(passenger, COMSIG_QDELETING, PROC_REF(on_part_deleted))

/datum/component/grafted_head/RegisterWithParent()
	RegisterSignal(parent, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_dir_change))
	RegisterSignal(parent, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(parent, COMSIG_MOB_STATCHANGE, PROC_REF(on_stat_change))
	RegisterSignal(parent, COMSIG_PREQDELETED, PROC_REF(on_host_predelete))
	RegisterSignal(parent, COMSIG_QDELETING, PROC_REF(on_part_deleted))

/datum/component/grafted_head/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_ATOM_DIR_CHANGE, COMSIG_ATOM_EXAMINE, COMSIG_MOB_STATCHANGE, COMSIG_PREQDELETED, COMSIG_QDELETING))

/datum/component/grafted_head/Destroy(force, silent)
	var/mob/living/carbon/human/host = parent
	if(swapped && !QDELETED(passenger))
		swap_control()
	if(head_overlays)
		host.cut_overlay(head_overlays["[facing]"])
		head_overlays = null
	release_head()
	if(passenger)
		UnregisterSignal(passenger, COMSIG_QDELETING)
		passenger.graft = null
		QDEL_NULL(passenger)
	QDEL_NULL(host_action)
	QDEL_NULL(passenger_action)
	return ..()

/datum/component/grafted_head/proc/release_head()
	if(QDELETED(head))
		head = null
		return
	var/mob/living/carbon/human/host = parent
	UnregisterSignal(head, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	set_organ_decay(TRUE)
	if(head.brainmob)
		passenger?.mind?.transfer_to(head.brainmob)
	if(head.loc == host)
		var/atom/drop_spot = host.drop_location()
		if(drop_spot)
			head.forceMove(drop_spot)
		else
			qdel(head)
	if(!QDELETED(head))
		head.update_icon_dropped()
	head = null

/datum/component/grafted_head/proc/set_organ_decay(decaying)
	for(var/obj/item/organ/organ in head)
		if(decaying)
			START_PROCESSING(SSobj, organ)
		else
			STOP_PROCESSING(SSobj, organ)

/datum/component/grafted_head/proc/on_head_moved(datum/source)
	SIGNAL_HANDLER
	if(head.loc != parent)
		qdel(src)

/datum/component/grafted_head/proc/on_part_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/component/grafted_head/proc/on_host_predelete(datum/source)
	SIGNAL_HANDLER
	if(swapped)
		swap_control()

/datum/component/grafted_head/proc/get_facing(direction)
	if(direction & EAST)
		return EAST
	if(direction & WEST)
		return WEST
	if(direction & NORTH)
		return NORTH
	return SOUTH

/datum/component/grafted_head/proc/build_head_overlays(direction)
	var/mob/living/carbon/human/host = parent
	var/list/parts = head.get_limb_icon(dropped = FALSE)
	parts += build_eye_overlays()

	var/offset = 7
	var/base_layer = BENEATH_HAIR_LAYER
	switch(direction)
		if(NORTH)
			offset = -7
		if(EAST)
			offset = -5
			base_layer = BODY_BEHIND_LAYER
		if(WEST)
			offset = 5

	for(var/image/part as anything in parts)
		part.layer = -base_layer + part.layer / 100
		part.pixel_w += offset
		part.pixel_z -= 3
		host.apply_height(part, UPPER_BODY)
	return parts

/datum/component/grafted_head/proc/build_eye_overlays()
	. = list()
	var/obj/item/organ/internal/eyes/eyes = head.eyes
	if(!eyes)
		if(head.head_flags & HEAD_EYEHOLES)
			. += image('icons/mob/species/human/human_face.dmi', "eyes_missing", -BODY_LAYER)
	else if(eyes.eye_icon_state && (head.head_flags & HEAD_EYESPRITES))
		var/eye_icon = head.brainmob?.stored_dna?.species?.eyes_icon || 'bastionstation/icons/mob/species/human/human_face.dmi'
		var/image/eye_left = image(eye_icon, "[eyes.eye_icon_state]_l", -BODY_LAYER)
		var/image/eye_right = image(eye_icon, "[eyes.eye_icon_state]_r", -BODY_LAYER)
		if(head.head_flags & HEAD_EYECOLOR)
			eye_left.color = eyes.eye_color_left
			eye_right.color = eyes.eye_color_right
		. += eye_left
		. += eye_right
	for(var/image/part as anything in .)
		head.worn_face_offset?.apply_offset(part)

/datum/component/grafted_head/proc/on_dir_change(mob/living/carbon/human/source, old_dir, new_dir)
	SIGNAL_HANDLER
	var/new_facing = get_facing(new_dir)
	if(new_facing == facing)
		return
	source.cut_overlay(head_overlays["[facing]"])
	facing = new_facing
	source.add_overlay(head_overlays["[facing]"])

/datum/component/grafted_head/proc/on_examine(mob/living/carbon/human/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	examine_list += span_warning("[head.real_name]'s head is grafted onto [source.p_their()] shoulder.")

/datum/component/grafted_head/proc/on_stat_change(mob/living/carbon/human/source, new_stat, old_stat)
	SIGNAL_HANDLER
	if(new_stat == DEAD)
		if(swapped)
			swap_control()
		passenger.death()
	else if(old_stat == DEAD)
		passenger.revive()
		passenger.set_stat(CONSCIOUS)

/datum/component/grafted_head/proc/refresh_passenger()
	var/mob/living/carbon/human/host = parent
	var/passenger_name = "[swapped ? host.real_name : head.real_name]'s head"
	passenger.real_name = passenger_name
	passenger.name = passenger_name
	var/datum/species/species = swapped ? host.dna.species : head.brainmob?.stored_dna?.species
	passenger.remove_all_languages(LANGUAGE_SPECIES)
	if(species)
		passenger.copy_languages(GLOB.prototype_language_holders[species.species_language_holder], LANGUAGE_SPECIES)

/datum/component/grafted_head/proc/passenger_can_speak()
	var/mob/living/carbon/human/host = parent
	if(host.stat == UNCONSCIOUS || host.stat == HARD_CRIT)
		return FALSE
	if(swapped)
		return !!host.get_organ_slot(ORGAN_SLOT_TONGUE)
	return !!head.tongue

/datum/component/grafted_head/proc/request_swap(mob/user)
	var/mob/living/carbon/human/host = parent
	if(!swapped)
		if(host.stat != CONSCIOUS && host.stat != SOFT_CRIT)
			return
		if(!passenger.client)
			to_chat(user, span_warning("There's nobody home in [head.real_name]'s head right now."))
			return
	swap_control()
	host.log_message("had control of their body swapped with [head.real_name]'s grafted head by [key_name(user)].", LOG_GAME)
	if(swapped)
		to_chat(host, span_userdanger("You're in control of the body now."))
		to_chat(passenger, span_notice("You let go, and someone else is steering. You can take control back at any time."))
	else
		to_chat(host, span_userdanger("You have your body back."))
		to_chat(passenger, span_warning("You're back to being just a head."))

/datum/component/grafted_head/proc/swap_control()
	var/mob/living/carbon/human/host = parent
	var/datum/mind/host_mind = host.mind
	var/datum/mind/passenger_mind = passenger.mind
	var/mob/living/grafted_head/holder = new(host)
	passenger_mind?.transfer_to(holder)
	host_mind?.transfer_to(passenger)
	passenger_mind?.transfer_to(host)
	qdel(holder)
	swapped = !swapped
	refresh_passenger()

	host_action.name = swapped ? "Give Back Control" : "Give Control"
	host_action.build_all_button_icons(UPDATE_BUTTON_NAME)
	if(swapped)
		passenger_action.Grant(passenger)
	else
		passenger_action.Remove(passenger)

/datum/action/innate/grafted_head_control
	name = "Give Control"
	button_icon = 'icons/mob/actions/actions_spells.dmi'
	button_icon_state = "mindswap"

/datum/action/innate/grafted_head_control/Activate()
	var/datum/component/grafted_head/graft = target
	graft.request_swap(owner)

/datum/action/innate/grafted_head_control/take_back
	name = "Take Back Control"
