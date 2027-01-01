/datum/surgery/head_graft
	name = "Head grafting"
	possible_locs = list(BODY_ZONE_CHEST)
	steps = list(
		/datum/surgery_step/incise,
		/datum/surgery_step/retract_skin,
		/datum/surgery_step/saw,
		/datum/surgery_step/clamp_bleeders,
		/datum/surgery_step/graft_head,
		/datum/surgery_step/close,
	)

/datum/surgery/head_graft/can_start(mob/user, mob/living/patient)
	return ..() && !patient.GetComponent(/datum/component/grafted_head)

/datum/surgery/head_graft_removal
	name = "Grafted head removal"
	possible_locs = list(BODY_ZONE_CHEST)
	steps = list(
		/datum/surgery_step/incise,
		/datum/surgery_step/retract_skin,
		/datum/surgery_step/clamp_bleeders,
		/datum/surgery_step/remove_grafted_head,
		/datum/surgery_step/close,
	)

/datum/surgery/head_graft_removal/can_start(mob/user, mob/living/patient)
	return ..() && patient.GetComponent(/datum/component/grafted_head)

/datum/surgery_step/graft_head
	name = "graft head (head)"
	implements = list(/obj/item/bodypart/head = 100)
	time = 6.4 SECONDS

/datum/surgery_step/graft_head/preop(mob/user, mob/living/target, target_zone, obj/item/tool, datum/surgery/surgery)
	var/obj/item/bodypart/head/donor = tool
	var/mob/living/brain/occupant = donor.brainmob
	if(!donor.brain)
		to_chat(user, span_warning("There's no brain in [donor]."))
		return SURGERY_STEP_FAIL
	if(donor.brain.suicided || donor.brain.damage >= donor.brain.maxHealth)
		to_chat(user, span_warning("The brain in [donor] is too far gone."))
		return SURGERY_STEP_FAIL
	if(!occupant || !(occupant.key || occupant.get_ghost(FALSE, TRUE)))
		to_chat(user, span_warning("There's nobody home in [donor]."))
		return SURGERY_STEP_FAIL
	display_results(
		user,
		target,
		span_notice("You begin to graft [donor] onto [target]'s shoulder..."),
		span_notice("[user] begins to graft [donor] onto [target]'s shoulder."),
		span_notice("[user] begins to graft something onto [target]'s shoulder."),
	)
	display_pain(target, "You feel something being stitched into your shoulder!")

/datum/surgery_step/graft_head/success(mob/user, mob/living/target, target_zone, obj/item/tool, datum/surgery/surgery, default_display_results = FALSE)
	if(target.GetComponent(/datum/component/grafted_head))
		return FALSE
	if(!user.temporarilyRemoveItemFromInventory(tool))
		to_chat(user, span_warning("You can't seem to part with [tool]!"))
		return FALSE
	. = ..()
	display_results(
		user,
		target,
		span_notice("You graft [tool] onto [target]'s shoulder."),
		span_notice("[user] grafts [tool] onto [target]'s shoulder!"),
		span_notice("[user] finishes the graft."),
	)
	var/datum/component/grafted_head/graft = target.AddComponent(/datum/component/grafted_head, tool)
	graft?.passenger.notify_ghost_cloning("Your head has been grafted onto someone. Re-enter it to live on!", source = target)

/datum/surgery_step/remove_grafted_head
	name = "remove grafted head (scalpel)"
	implements = list(
		TOOL_SCALPEL = 100,
		TOOL_SAW = 100,
		/obj/item/melee/arm_blade = 80,
		/obj/item/knife/butcher = 25,
	)
	time = 6.4 SECONDS

/datum/surgery_step/remove_grafted_head/preop(mob/user, mob/living/target, target_zone, obj/item/tool, datum/surgery/surgery)
	display_results(
		user,
		target,
		span_notice("You begin to cut the grafted head off [target]'s shoulder..."),
		span_notice("[user] begins to cut the grafted head off [target]'s shoulder."),
		span_notice("[user] begins to cut at [target]'s shoulder."),
	)
	display_pain(target, "You feel a blade working through your shoulder!")

/datum/surgery_step/remove_grafted_head/success(mob/user, mob/living/target, target_zone, obj/item/tool, datum/surgery/surgery, default_display_results = FALSE)
	var/datum/component/grafted_head/graft = target.GetComponent(/datum/component/grafted_head)
	if(!graft)
		return FALSE
	. = ..()
	var/obj/item/bodypart/head/removed = graft.head
	display_results(
		user,
		target,
		span_notice("You cut [removed] off [target]'s shoulder."),
		span_notice("[user] cuts [removed] off [target]'s shoulder!"),
		span_notice("[user] finishes cutting."),
	)
	qdel(graft)
	if(!QDELETED(removed))
		user.put_in_hands(removed)
