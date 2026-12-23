--- How incidents play, apart from the characters in them
return {
	--- How far anyone sees, in tiles in a straight line. Walls block it.
	sightRange = 10,
	--- How close, in tiles, to where a friend is exploring makes a place less worth exploring. Each
	--- tile closer counts as one more to walk.
	exploreSpacing = 10,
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
