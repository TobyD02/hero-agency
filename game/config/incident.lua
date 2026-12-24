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
	--- How many tiles of walking from the leader each role is content to be, which puts healers at the
	--- back
	---@type table<RoleId, number>
	exploreBehind = { scout = 2, tank = 2, dps = 3, healer = 4.5 },
	--- The leader waits while anyone with them is further behind than this
	exploreWaitBeyond = 7,
	--- Seconds after the last attack on someone for which they are still under attack
	underAttackTime = 3,
	--- Uses of first aid it takes to get a downed hero up
	reviveUses = 3,
	--- A friend with less than this share of their health is healed
	healBelowShare = 0.7,
	--- How much more damaged a friend must be, beyond what one use restores, for a healer to leave the
	--- one it is seeing to
	healerSwitchMargin = 10,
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
}
