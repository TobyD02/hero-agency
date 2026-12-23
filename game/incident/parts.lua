local Behaviour = require("game.incident.behaviour")
local Buffing = require("game.incident.buffing")
local Clock = require("game.incident.clock")
local Effects = require("game.incident.effects")
local Engaging = require("game.incident.engaging")
local Healing = require("game.incident.healing")
local Navigator = require("game.incident.navigator")
local Objective = require("game.incident.objective")
local Occupancy = require("game.incident.occupancy")
local Orders = require("game.incident.orders")
local Patrol = require("game.incident.patrol")
local Picker = require("game.incident.picker")
local Rescuing = require("game.incident.rescuing")
local SafeSide = require("game.incident.safe_side")
local Selection = require("game.incident.selection")
local Supporting = require("game.incident.supporting")
local Targeting = require("game.incident.targeting")
local Taunting = require("game.incident.taunting")
local Turns = require("game.incident.turns")
local Vision = require("game.incident.vision")
local config = require("game.config.incident")
local Visibility = require("game.incident.visibility")

--- The parts an incident runs, wired to each other
---@class Parts
---@field picker Picker
---@field visibility Visibility
---@field selection Selection
---@field orders Orders
---@field turns Turns
---@field patrol Patrol
---@field objective Objective
---@field clock Clock
---@field effects Effects

local Parts = {}

---@param layout Layout
---@param cast Cast
---@param timeLimit number? Seconds, for a rescue
---@param random (fun(m: integer?): number)? Used in place of math.random
---@return Parts
function Parts.new(layout, cast, timeLimit, random)
	local heroes, villains, civilians = cast.heroes, cast.villains, cast.civilians
	local randomly = random or math.random

	local visibility = Visibility.new(layout, Vision.new(layout, config.sightRange), heroes)
	local selection = Selection.new(heroes)
	local occupancy = Occupancy.new(heroes, villains, civilians)
	local navigator = Navigator.new(layout, occupancy, visibility)
	local patrol = Patrol.new(layout, occupancy, randomly)
	local safeSide = SafeSide.new(navigator)
	local heal = Healing.new(navigator, safeSide, false)
	local effects = Effects.new()
	local taunts, boosts = effects.taunts, effects.boosts
	local targeting = Targeting.new(navigator)
	local actions = {
		revive = Healing.new(navigator, safeSide, true),
		heal = heal,
		support = Supporting.new({
			support = Taunting.new(navigator, visibility, taunts),
			buff = Buffing.new(navigator, boosts),
		}),
		block = Engaging.new(navigator, randomly, taunts, targeting, false),
		attack = Engaging.new(navigator, randomly, taunts, targeting, true),
		save = Rescuing.new(civilians, navigator, visibility),
	}

	local behaviour = Behaviour.new(actions, navigator, heal, patrol, taunts, randomly)

	return {
		picker = Picker.new(heroes, villains, civilians, visibility),
		visibility = visibility,
		selection = selection,
		orders = Orders.new(layout, occupancy, selection, visibility),
		turns = Turns.new(behaviour, visibility, heroes, villains),
		patrol = patrol,
		objective = Objective.new(heroes, villains, civilians, timeLimit),
		clock = Clock.new(),
		effects = effects,
	}
end

return Parts
