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
