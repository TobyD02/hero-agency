--- How incidents play, apart from the characters in them
return {
	--- Health a healing unit restores each second
	healRate = 8,
	--- Share of the damage that a blocking unit does not take
	blockReduction = 0.5,
	--- How much more damaged a friend must be for a healer to leave the one it is seeing to
	healerSwitchMargin = 10,
	--- How fast time passes while slowed, compared with real time
	slowTimeScale = 0.25,
	--- Seconds a hero takes to save a civilian
	saveTime = 4,
	--- Share of the civilians that must be saved for a rescue to be won
	rescuePassShare = 0.5,
	--- Fewest and most rooms in a layout, the start room included
	minRooms = 3,
	maxRooms = 6,
	--- Shortest and longest rest, in seconds, of a patrolling villain that has got where it was going
	patrolShortestRest = 1,
	patrolLongestRest = 3,
	--- How fast a villain walks on patrol, compared with its speed
	patrolSpeedShare = 0.4,
}
