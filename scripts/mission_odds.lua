--- The chances of a mission, by difficulty, squad size and level, for `scripts/simulate_campaign.lua`.
---
--- Each line of `MEASURED` is one printed by the mission type of `scripts/simulate_incidents.lua`,
--- which says what the numbers are. They were measured with every hero on Auto and at full health,
--- and are slow to measure again: that takes about twenty minutes with five run at once. Measure again
--- after changing anything an incident or mission goes by, a line for each of these, the size being 1
--- for difficulty 1 in the bedroom, 2 for it elsewhere, and the difficulty for the rest:
---
---   luajit scripts/simulate_incidents.lua size difficulty heroes level mission 1 count seconds

local MEASURED = [[
mission 1 1 1 1 249 218 48300 0 0 31 124.67 0.00
mission 1 1 1 3 213 190 42450 0 0 23 111.82 0.00
mission 1 1 1 5 142 123 26750 0 0 19 72.87 0.00
mission 1 1 1 8 166 127 27500 0 0 37 76.52 1.14
mission 1 1 2 1 108 108 24950 0 0 0 190.36 0.00
mission 1 1 2 3 100 99 23150 0 0 2 173.23 0.00
mission 1 1 2 5 110 108 24450 0 1 2 188.34 0.83
mission 1 1 2 8 68 67 15400 0 0 2 115.42 0.00
mission 1 1 3 1 60 60 14550 0 0 0 169.78 0.00
mission 1 1 3 3 62 62 14900 0 0 0 173.00 0.00
mission 1 1 3 5 61 61 14850 0 0 0 169.55 0.00
mission 1 1 3 8 53 51 12400 0 0 3 139.60 2.53
mission 1 1 4 1 80 80 18950 0 0 0 305.16 0.00
mission 1 1 4 3 54 54 13050 0 0 0 206.30 0.00
mission 1 1 4 5 51 51 12000 0 0 0 195.73 0.00
mission 1 1 4 8 50 50 11750 0 1 0 187.21 0.00
mission 2 1 1 1 152 39 11700 0 0 113 15.43 0.00
mission 2 1 1 5 104 23 6350 0 0 81 9.80 0.00
mission 2 1 1 10 99 14 3400 0 0 81 5.69 3.05
mission 2 1 2 1 67 52 14800 0 4 27 76.76 1.58
mission 2 1 2 5 43 34 10800 0 3 18 46.58 0.00
mission 2 1 2 10 42 23 7300 0 2 34 31.42 2.99
mission 2 1 3 1 64 63 19200 0 0 3 158.05 0.00
mission 2 1 3 5 36 33 10450 0 2 9 82.16 0.00
mission 2 1 3 10 39 35 10350 0 2 10 84.24 0.11
mission 2 1 4 1 44 44 13700 0 1 0 155.88 0.00
mission 2 1 4 5 40 40 12200 0 0 0 143.13 0.00
mission 2 1 4 10 30 30 9050 0 2 0 102.51 0.00
mission 2 2 2 1 46 6 4800 4725 2 80 3.80 0.00
mission 2 2 2 3 26 3 2350 2575 1 46 1.76 0.00
mission 2 2 2 5 36 4 3200 1625 0 64 3.84 0.00
mission 2 2 2 8 33 2 1250 2875 0 62 2.20 0.00
mission 2 2 2 12 38 1 450 2150 1 74 0.88 0.00
mission 2 2 3 1 24 15 12700 2050 4 27 26.32 0.00
mission 2 2 3 3 13 4 4000 1925 0 27 7.30 0.00
mission 2 2 3 5 23 12 10900 2050 1 33 19.36 0.00
mission 2 2 3 8 33 10 7500 2250 3 69 18.62 0.00
mission 2 2 3 12 33 8 6900 2300 3 75 12.87 0.00
mission 2 2 4 1 22 21 19400 375 2 4 62.06 0.00
mission 2 2 4 3 21 17 16750 1025 2 16 52.00 0.00
mission 2 2 4 5 22 19 18350 450 0 12 53.70 0.00
mission 2 2 4 8 22 12 11300 1775 0 40 30.65 0.00
mission 2 2 4 12 23 13 12550 1500 2 40 34.08 0.00
mission 3 3 2 1 37 0 0 3475 0 74 0.00 0.00
mission 3 3 2 4 43 0 0 3525 0 86 0.00 0.00
mission 3 3 2 8 64 0 0 2475 0 128 0.00 0.00
mission 3 3 2 12 71 0 0 975 0 142 0.00 0.00
mission 3 3 2 16 71 0 0 1100 0 142 0.00 0.00
mission 3 3 3 1 16 2 2450 4475 0 42 3.94 0.00
mission 3 3 3 4 18 3 3950 3475 0 45 6.30 0.00
mission 3 3 3 8 23 0 0 4875 0 69 0.00 0.00
mission 3 3 3 12 37 0 0 4150 0 111 0.00 0.00
mission 3 3 3 16 47 0 0 2900 0 141 0.00 0.00
mission 3 3 4 1 13 5 8050 4100 0 32 13.82 0.00
mission 3 3 4 4 15 7 11550 2950 1 32 19.80 0.00
mission 3 3 4 8 18 4 6600 4725 0 56 10.97 0.00
mission 3 3 4 12 21 3 4100 5025 2 72 4.02 0.00
mission 3 3 4 16 26 3 6150 4300 0 92 5.02 0.00
mission 4 4 3 4 30 1 2500 8100 0 87 1.69 0.00
mission 4 4 3 8 40 0 0 7875 0 120 0.00 0.00
mission 4 4 3 12 40 0 0 5550 0 120 0.00 0.00
mission 4 4 3 16 49 0 0 3400 0 147 0.00 0.00
mission 4 4 3 20 43 0 0 1700 0 129 0.00 0.00
mission 4 4 4 4 20 5 12150 7775 1 60 13.45 0.00
mission 4 4 4 8 22 2 3750 7150 1 80 4.45 0.00
mission 4 4 4 12 26 2 4350 5350 0 96 7.53 0.00
mission 4 4 4 16 29 2 4800 4550 0 108 4.28 0.00
mission 4 4 4 20 33 0 0 3725 0 132 0.00 0.00
mission 5 5 4 4 18 2 5850 10100 0 64 6.04 0.00
mission 5 5 4 8 26 0 0 11650 0 104 0.00 0.00
mission 5 5 4 12 34 1 3050 11700 0 132 3.43 0.00
mission 5 5 4 16 36 0 0 9150 0 144 0.00 0.00
mission 5 5 4 20 42 0 0 6775 0 168 0.00 0.00
]]

---@class MissionSide How a mission leaves the squad
---@field experience number What they share
---@field down number The chance each is down
---@field health number The share of their health each one still up has left

---@class MissionOdds
---@field win number The chance it is won
---@field won MissionSide
---@field lost MissionSide

---@class MeasuredCell : MissionOdds
---@field level integer

--- By size of incident, difficulty and squad, in order of level
---@type table<string, MeasuredCell[]>
local cells = {}

---@param played number Missions that ended this way
---@param experience number In all of them
---@param down number Heroes down in all of them
---@param health number Added up over those still up
---@param heroes integer
---@return MissionSide?
local function side(played, experience, down, health, heroes)
	if played == 0 then
		return nil
	end
	local up = played * heroes - down
	return { experience = experience / played, down = down / (played * heroes), health = up > 0 and health / up or 0 }
end

---@param small boolean
---@param difficulty integer
---@param heroes integer
---@return string
local function keyOf(small, difficulty, heroes)
	return tostring(small) .. " " .. difficulty .. " " .. heroes
end

for line in MEASURED:gmatch("[^\n]+") do
	local fields = {}
	for field in line:gmatch("[%d%.]+") do
		table.insert(fields, tonumber(field))
	end
	local size, difficulty, heroes, level, played, won, xpWon, xpLost, downWon, downLost, healthWon, healthLost =
		unpack(fields)
	local key = keyOf(size == 1 and difficulty == 1, difficulty, heroes)
	cells[key] = cells[key] or {}
	table.insert(cells[key], {
		level = level,
		win = won / played,
		won = side(won, xpWon, downWon, healthWon, heroes),
		lost = side(played - won, xpLost, downLost, healthLost, heroes),
	})
end
for _, list in pairs(cells) do
	table.sort(list, function(a, b)
		return a.level < b.level
	end)
end

---@param from number
---@param to number
---@param share number
---@return number
local function between(from, to, share)
	return from + (to - from) * share
end

--- A side between two levels, or the one there is
---@param from MissionSide?
---@param to MissionSide?
---@param share number
---@return MissionSide
local function sideBetween(from, to, share)
	local a, b = from or to, to or from
	if not a or not b then
		return { experience = 0, down = 1, health = 0 }
	end
	return {
		experience = math.floor(between(a.experience, b.experience, share)),
		down = between(a.down, b.down, share),
		health = between(a.health, b.health, share),
	}
end

--- The chances of a mission, going between the levels measured. There are none for a squad too
--- small to have been measured.
---@param building integer The agency's size
---@param difficulty integer
---@param heroes integer
---@param level integer The squad's average
---@return MissionOdds?
return function(building, difficulty, heroes, level)
	local list = cells[keyOf(building == 1 and difficulty == 1, difficulty, heroes)]
	if not list then
		return nil
	end

	local from, to = list[1], list[1]
	for _, cell in ipairs(list) do
		if cell.level <= level then
			from, to = cell, cell
		else
			to = cell
			break
		end
	end
	local share = to.level > from.level and math.max(0, (level - from.level) / (to.level - from.level)) or 0

	return {
		win = between(from.win, to.win, share),
		won = sideBetween(from.won, to.won, share),
		lost = sideBetween(from.lost, to.lost, share),
	}
end
