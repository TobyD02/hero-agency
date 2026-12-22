local characters = require("game.config.characters")
local Civilian = require("game.incident.civilian")
local Unit = require("game.incident.unit")
local UnitSetup = require("game.incident.unit_setup")

--- Everyone in an incident as it starts
---@class Cast
---@field heroes Unit[]
---@field villains Unit[] Including the boss
---@field boss Unit? Only the boss incident has one
---@field civilians Civilian[] Only rescues have any

local Cast = {}

--- A villain on each tile, their types going by the mix. Each is named by its type and numbered.
---@param tiles Vec2[]
---@return Unit[]
local function villainsAt(tiles)
	local units, counts = {}, {}
	for index, tile in ipairs(tiles) do
		local kind = characters.mix[(index - 1) % #characters.mix + 1]
		counts[kind] = (counts[kind] or 0) + 1
		table.insert(units, Unit.new(tile, characters.villains[kind], nil, kind .. " " .. counts[kind]))
	end
	return units
end

--- The squad's members take the starting tiles in order, set up as they were last left. Those that are
--- down stay down. A rescue has the layout's civilians, and the boss incident has the boss as well as the layout's villains.
---@param layout Layout Must have a hero starting tile for each member of the squad
---@param squad Squad
---@param stopType MissionStopType
---@return Cast
function Cast.new(layout, squad, stopType)
	local starts = layout:getStarts()
	local members = squad:getMembers()
	assert(#members <= #starts, "layout has too few hero starting tiles")

	local heroes = {}
	for index, member in ipairs(members) do
		local person = member.profile.person
		heroes[index] = Unit.new(starts[index], member.profile, member.health, person.firstName)
		heroes[index]:getEnergy():getPool("focus"):set(member.focus)
		if person.setup then
			UnitSetup.apply(heroes[index], person.setup)
		end
	end

	local civilians = {}
	if stopType == "rescue" then
		for index, tile in ipairs(layout:getCivilianStarts()) do
			civilians[index] = Civilian.new(tile, "civilian " .. index)
		end
		assert(#civilians > 0, "rescue layout has no civilians")
	end

	local villainStarts, boss = layout:getVillainStarts(), nil
	if stopType == "boss" then
		local bossStart = assert(layout:getBossStart(), "boss layout has no boss starting tile")
		boss = Unit.new(bossStart, characters.boss, nil, "boss")
	end
	local villains = villainsAt(villainStarts)
	table.insert(villains, boss)

	return { heroes = heroes, villains = villains, boss = boss, civilians = civilians }
end

return Cast
