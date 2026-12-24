local Threats = require("game.incident.threats")
local Turns = require("game.incident.turns")
local testHeroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

describe("Turns", function()
	local hero, seen, hidden, given, events

	before_each(function()
		hero = Unit.new(Vec2.new(1, 1), testHeroes.profile())
		seen = Unit.new(Vec2.new(2, 1), testHeroes.villain("dps"))
		hidden = Unit.new(Vec2.new(3, 1), testHeroes.villain("healer"))
		given, events = {}, {}

		local visibility = {
			isShown = function(_, unit)
				return unit ~= hidden
			end,
		}
		---@param members Unit[]
		---@param sight Unit[]
		---@return table
		local function team(members, sight)
			return {
				getMembers = function()
					return members
				end,
				getSeen = function()
					return sight
				end,
				giveAway = function()
					return false
				end,
				sees = function()
					return true
				end,
			}
		end
		-- Each villain heals the other, and the hero hits the one it sees
		local behaviour = {
			act = function(_, unit, _, enemies)
				given[unit] = enemies
				if unit == hero then
					return { kind = "hit", by = hero, target = seen }
				end
				return { kind = "heal", by = unit, target = unit == seen and hidden or seen }
			end,
		}
		---@type any
		local makingRoom = { make = function() end }
		---@type any
		local groupSight = {
			narrow = function(_, _, enemies)
				return enemies
			end,
		}
		local turns = Turns.new(behaviour --[[@as Behaviour]], visibility --[[@as Visibility]], {
			team({ hero }, { seen }) --[[@as Sightings]],
			team({ seen, hidden }, { hero }) --[[@as Sightings]],
		}, Threats.new(), makingRoom, groupSight)

		turns:take(0.1, events)
	end)

	it("gives each unit only the enemies its team can see", function()
		assert.are.same({ seen }, given[hero])
		assert.are.same({ hero }, given[seen])
	end)

	it("reports nothing that would give away a unit out of sight", function()
		assert.are.equal(1, #events)
		assert.are.equal("hit", events[1].kind)
	end)
end)
