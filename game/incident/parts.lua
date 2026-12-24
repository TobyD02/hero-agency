local Behaviour = require("game.incident.behaviour")
local Buffing = require("game.incident.buffing")
local Clock = require("game.incident.clock")
local Effects = require("game.incident.effects")
local Engaging = require("game.incident.engaging")
local Exploring = require("game.incident.exploring")
local FreeTiles = require("game.incident.free_tiles")
local GroupSight = require("game.incident.group_sight")
local Groups = require("game.incident.groups")
local Healing = require("game.incident.healing")
local MakingRoom = require("game.incident.making_room")
local Navigator = require("game.incident.navigator")
local Noticing = require("game.incident.noticing")
local Obeying = require("game.incident.obeying")
local Objective = require("game.incident.objective")
local Occupancy = require("game.incident.occupancy")
local Orders = require("game.incident.orders")
local Patrol = require("game.incident.patrol")
local Picker = require("game.incident.picker")
local Pursuit = require("game.incident.pursuit")
local Reacting = require("game.incident.reacting")
local Rescuing = require("game.incident.rescuing")
local SafeSide = require("game.incident.safe_side")
local Selection = require("game.incident.selection")
local Sightings = require("game.incident.sightings")
local Sneaking = require("game.incident.sneaking")
local Supporting = require("game.incident.supporting")
local Targeting = require("game.incident.targeting")
local Taunting = require("game.incident.taunting")
local Treating = require("game.incident.treating")
local Turns = require("game.incident.turns")
local Vision = require("game.incident.vision")
local config = require("game.config.incident")
local Visibility = require("game.incident.visibility")

--- The parts an incident runs, wired to each other
---@class Parts
---@field picker Picker
---@field visibility Visibility
---@field selection Selection
---@field groups Groups
---@field orders Orders
---@field turns Turns
---@field patrol Patrol
---@field objective Objective
---@field clock Clock
---@field effects Effects

local Parts = {}

--- What each team sees and remembers: the heroes first, then each villain team and the boss on its own
---@param layout Layout
---@param vision Vision Shared by all of them
---@param cast Cast
---@param visibility Visibility The heroes'
---@param random fun(): number Decides who is noticed
---@return Sightings[]
local function teamsOf(layout, vision, cast, visibility, random)
	---@param own Visibility
	---@param members Unit[]
	---@param enemies Unit[]
	---@return Sightings
	local function sightingsOf(own, members, enemies)
		return Sightings.new(own, members, enemies, Noticing.new(vision, own, members, random))
	end

	local teams = { sightingsOf(visibility, cast.heroes, cast.villains) }
	local others = { unpack(cast.teams) }
	table.insert(others, cast.boss and { cast.boss } or nil)
	for _, members in ipairs(others) do
		table.insert(teams, sightingsOf(Visibility.new(layout, vision, members), members, cast.heroes))
	end

	for _, team in ipairs(teams) do
		for _, unit in ipairs(team:getMembers()) do
			unit:getChase():join(team)
		end
	end

	return teams
end

---@param layout Layout
---@param cast Cast
---@param timeLimit number? Seconds, for a rescue
---@param random (fun(m: integer?): number)? Used in place of math.random
---@return Parts
function Parts.new(layout, cast, timeLimit, random)
	local heroes, villains, civilians = cast.heroes, cast.villains, cast.civilians
	local randomly = random or math.random

	local vision = Vision.new(layout, config.sightRange)
	local visibility = Visibility.new(layout, vision, heroes)
	local selection = Selection.new(heroes)
	local groups = Groups.new(heroes)
	local occupancy = Occupancy.new(heroes, villains, civilians)
	local navigator = Navigator.new(layout, occupancy, visibility)
	local patrol = Patrol.new(layout, occupancy, randomly)
	local safeSide = SafeSide.new(navigator)
	local heal = Healing.new(navigator, safeSide, false, groups)
	local effects = Effects.new()
	local taunts, boosts = effects.taunts, effects.boosts
	local targeting = Targeting.new(navigator)
	local pursuit = Pursuit.new(navigator, occupancy)
	local actions = {
		revive = Healing.new(navigator, safeSide, true, groups),
		heal = heal,
		support = Supporting.new({
			support = Taunting.new(navigator, taunts),
			buff = Buffing.new(navigator, boosts),
		}),
		block = Engaging.new(navigator, randomly, taunts, targeting, pursuit, false),
		attack = Engaging.new(navigator, randomly, taunts, targeting, pursuit, true),
		save = Rescuing.new(civilians, navigator, visibility),
		explore = Exploring.new(navigator, visibility, villains, groups),
		treat = Treating.new(heal),
	}

	local sneaking = Sneaking.new(effects.sneaks)
	local reacting = Reacting.new(effects.threats, navigator, occupancy, taunts)
	local freeTiles = FreeTiles.new(layout, occupancy, visibility)
	local obeying = Obeying.new(freeTiles, navigator, pursuit)
	local makingRoom = MakingRoom.new(navigator, occupancy, effects.threats)
	local behaviour = Behaviour.new(
		actions,
		navigator,
		heal,
		patrol,
		taunts,
		pursuit,
		sneaking,
		reacting,
		obeying,
		randomly,
		makingRoom
	)
	local teams = teamsOf(layout, vision, cast, visibility, randomly)

	return {
		picker = Picker.new(heroes, villains, civilians, visibility),
		visibility = visibility,
		selection = selection,
		groups = groups,
		orders = Orders.new(freeTiles, obeying, selection, visibility),
		turns = Turns.new(
			behaviour,
			visibility,
			teams,
			effects.threats,
			makingRoom,
			GroupSight.new(groups, vision, effects.threats, taunts)
		),
		patrol = patrol,
		objective = Objective.new(heroes, villains, civilians, timeLimit),
		clock = Clock.new(),
		effects = effects,
	}
end

return Parts
