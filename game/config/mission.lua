--- The size of a mission and of the squad sent on it
return {
	--- No more than the hero starting tiles in a start room, which has 8
	squadSize = 2,
	--- Including the start and boss floors
	mapFloors = 8,
	--- For every floor between the start and the boss
	minStopsPerFloor = 2,
	maxStopsPerFloor = 4,
	--- How often a stop is each type, one against the other. The floor of rescues is on top of these.
	combatWeight = 3,
	rescueWeight = 1,
	--- A map has one supply stop for every this many floors, and at least one
	floorsPerSupply = 4,
}
