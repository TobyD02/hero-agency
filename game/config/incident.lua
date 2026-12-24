--- How incidents play, apart from the characters in them
return {
	--- How far anyone sees, in tiles in a straight line. Walls block it.
	sightRange = 10,
	--- How someone sneaking is noticed. The chance of a roll next to them is nearChance, with
	--- chancePerPoint for each point perception is above their stealth, kept within leastChance and
	--- mostChance. Further off it falls away to nothing at the edge of sight, by the power falloff.
	notice = {
		nearChance = 1.15,
		chancePerPoint = 0.04,
		leastChance = 0.05,
		mostChance = 0.95,
		falloff = 3,
		--- Tiles within which it is as likely as next to them
		nearDistance = 1.5,
		--- Seconds before the same one rolls again
		interval = 2,
		--- Coming this many tiles closer than at the last roll brings another at once
		closer = 2,
		--- Seconds out of a team's sight after which someone it noticed can hide from it again
		forgetAfter = 3,
	},
	--- How fast someone sneaking walks, compared with their speed
	sneakSpeedShare = 0.7,
	--- Who leads the others exploring, lowest first
	---@type table<RoleId, integer>
	exploreOrder = { scout = 1, tank = 2, dps = 3, healer = 4 },
	--- How far from the leader each role goes to uncover things for themselves, in tiles of walking.
	--- Healers keep closer, so they are not the first to meet anyone.
	---@type table<RoleId, number>
	exploreReach = { scout = 10, tank = 10, dps = 10, healer = 6 },
	--- One who has been left out of reach comes back to within this many tiles
	exploreCloseTo = 4,
	--- How close, in tiles, to where another is going makes a place less worth going to. Each tile
	--- closer counts as one more to walk.
	exploreSpacing = 5,
	--- The leader waits while anyone with them is further behind than this, and the room below for each
	--- of the group, who may be queueing in a passage and unable to come closer. Nobody still in reach
	--- is waited for, however few they are.
	exploreWaitBeyond = 6,
	exploreQueueRoom = 1.5,
	--- Seconds after the last attack on someone for which they are still under attack
	underAttackTime = 3,
	--- Uses of first aid it takes to get a downed hero up
	reviveUses = 3,
	--- A friend with less than this share of their health is healed
	healBelowShare = 0.7,
	--- How much more damaged a friend must be, beyond what one use restores, for a healer to leave the
	--- one it is seeing to
	healerSwitchMargin = 10,
	--- How far, in tiles of walking, a hero goes to revive or heal one of another group, while that group
	--- has anyone up
	healOtherGroupWithin = 8,
	--- How close, in tiles, an enemy makes a side of a friend one to avoid treating them from
	treatClearance = 3,
	--- How much clearer of enemies another side must be for a healer in reach to move round to it
	treatSideMargin = 0.5,
	--- How many tiles further than the nearest side a healer walks to get to a safer one
	treatDetour = 4,
	--- How fast time passes while slowed, compared with real time
	slowTimeScale = 0.25,
	--- Friends are only buffed with an enemy within this many tiles of walking, so none is wasted
	buffEnemyWithin = 10,
	--- Seconds a hero takes to save a civilian
	saveTime = 4,
	--- Share of the civilians that must be saved for a rescue to be won
	rescuePassShare = 0.5,
	--- Shortest and longest rest, in seconds, of a patrolling villain that has got where it was going
	patrolShortestRest = 1,
	patrolLongestRest = 3,
	--- How fast a villain walks on patrol, compared with its speed
	patrolSpeedShare = 0.4,
	--- How many tiles each way one with nothing to do may step to make room for a friend
	giveWayRadius = 4,
	--- The longest walk, in tiles, that two swap places over
	giveWaySwapSteps = 8,
	--- Seconds for which one that has made room, or swapped, is not moved again and does not patrol or
	--- follow
	giveWayHold = 2,
}
