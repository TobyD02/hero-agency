local Civilian = require("game.incident.civilian")
local config = require("game.config.villains")
local Log = require("core.log")
local Unit = require("game.incident.unit")
local UnitSetup = require("game.incident.unit_setup")
local VillainProfile = require("game.people.villain_profile")
local Villains = require("game.people.villains")

--- Everyone in an incident as it starts
---@class Cast
---@field heroes Unit[]
---@field villains Unit[] Including the boss
---@field teams Unit[][] The villains who are together. The boss is in none.
---@field boss Unit? Only the boss incident has one
---@field civilians Civilian[] Only rescues have any

local Cast = {}

--- The villain starting tiles, those in the same room together, in the order their rooms are met
---@param layout Layout
---@return Vec2[][]
local function teamTiles(layout)
	local teams, byRoom = {}, {}
	for _, tile in ipairs(layout:getVillainStarts()) do
		local room = assert(layout:getRoom(tile:xy()))
		if not byRoom[room] then
			byRoom[room] = {}
			table.insert(teams, byRoom[room])
		end
		table.insert(byRoom[room], tile)
	end

	return teams
end

--- A generated villain on each tile, their roles going by the mix within each team, and the boss on
--- its own
---@param layout Layout
---@param squad Squad
---@param bossStart Vec2?
---@param random RandomInteger
---@return Unit[] villains
---@return Unit[][] teams
---@return Unit? boss
local function villainsOf(layout, squad, bossStart, random)
	local tiles, roles = teamTiles(layout), {}
	for _, team in ipairs(tiles) do
		for index = 1, #team do
			table.insert(roles, config.mix[(index - 1) % #config.mix + 1])
		end
	end
	if bossStart then
		table.insert(roles, config.boss.role)
	end

	local taken = {}
	for _, member in ipairs(squad:getMembers()) do
		taken[member.profile.person.firstName] = true
	end
	local people = Villains.generate(roles, squad:getLevel(), random, taken)
	if bossStart then
		people[#people].look = config.boss.look
	end

	local villains = {}

	---@param tile Vec2
	---@param isBoss boolean?
	---@return Unit
	local function add(tile, isBoss)
		local index = #villains + 1
		local person, role = people[index], roles[index]
		local unit = Unit.new(tile, VillainProfile.derive(person, role, isBoss), nil, person.firstName)
		villains[index] = unit
		Log.debug("Villain", { name = person.firstName, role = role, level = person.level, boss = isBoss })
		return unit
	end

	local teams = {}
	for index, team in ipairs(tiles) do
		teams[index] = {}
		for member, tile in ipairs(team) do
			teams[index][member] = add(tile)
		end
	end
	local boss = bossStart and add(bossStart, true)

	return villains, teams, boss
end

--- The squad's members take the starting tiles in order, set up as they were last left. Those that are
--- down stay down. Villains are made to match the squad's level. A rescue has the layout's civilians,
--- and the boss incident has the boss as well as the layout's villains.
---@param layout Layout Must have a hero starting tile for each member of the squad
---@param squad Squad
---@param stopType MissionStopType
---@param random RandomInteger What the villains are generated with
---@return Cast
function Cast.new(layout, squad, stopType, random)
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

	local bossStart = stopType == "boss" and assert(layout:getBossStart(), "boss layout has no boss starting tile") or nil
	local villains, teams, boss = villainsOf(layout, squad, bossStart, random)

	return { heroes = heroes, villains = villains, teams = teams, boss = boss, civilians = civilians }
end

return Cast
