---@class MissionSize
---@field minStops integer
---@field maxStops integer
---@field boss boolean
---@field minRooms integer The start room included
---@field maxRooms integer
---@field maxVillains integer In one incident
---@field minVillains integer? With it, the most villains of each incident is picked from this to `maxVillains`

--- The size of a mission and of the squad sent on it
return {
	--- No more than the hero starting tiles in a start room, which has 8
	squadSize = 4,
	--- How much of their most health a supply stop gives each hero back, the downed included
	supplyHealShare = 0.5,
	--- The fewest stops on a route for a map to have supply stops
	minStopsForSupply = 4,
	--- By a call's difficulty, from 1: the stops on a route, whether it ends in a boss, and the size of
	--- each incident's layout. `maxVillains` does not count the boss.
	---@type MissionSize[]
	difficulties = {
		{ minStops = 1, maxStops = 1, boss = false, minRooms = 3, maxRooms = 3, maxVillains = 3 },
		{ minStops = 2, maxStops = 3, boss = false, minRooms = 3, maxRooms = 4, maxVillains = 5 },
		{ minStops = 3, maxStops = 5, boss = false, minRooms = 4, maxRooms = 5, maxVillains = 7 },
		{ minStops = 5, maxStops = 7, boss = true, minRooms = 4, maxRooms = 6, maxVillains = 9 },
		{ minStops = 7, maxStops = 9, boss = true, minRooms = 5, maxRooms = 6, maxVillains = 12 },
	},
	--- What a small agency makes of a difficulty in place of the above, by its size and then the
	--- difficulty. Any other pairing is as above.
	---@type table<integer, table<integer, MissionSize>>
	smallAgencies = {
		[1] = {
			{ minStops = 1, maxStops = 1, boss = false, minRooms = 3, maxRooms = 3, minVillains = 1, maxVillains = 2 },
		},
	},
	--- For every floor between the start and the last
	minStopsPerFloor = 2,
	maxStopsPerFloor = 4,
	--- How often a stop is each type, one against the other. The floor of rescues is on top of these.
	combatWeight = 3,
	rescueWeight = 1,
	--- A map has one supply stop for every this many floors, and at least one
	floorsPerSupply = 4,
}
