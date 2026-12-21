local IncidentSounds = require("game.incident.incident_sounds")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")
local characters = require("game.config.characters")

describe("IncidentSounds", function()
	local hero, outcome, civilian, played, sounds

	before_each(function()
		hero = Unit.new(Vec2.new(1, 1), characters.hero)
		outcome, played = nil, {}
		civilian = { saved = false }
		---@return boolean
		function civilian:isSaved()
			return self.saved
		end
		local incident = {
			getHeroes = function()
				return { hero }
			end,
			getVillains = function()
				return {}
			end,
			getCivilians = function()
				return { civilian }
			end,
			getOutcome = function()
				return outcome
			end,
		}
		local audio = {
			play = function(_, name)
				table.insert(played, name)
			end,
		}
		sounds = IncidentSounds.new(incident --[[@as Incident]], audio --[[@as Audio]])
	end)

	it("is quiet while nothing changes", function()
		sounds:update()

		assert.are.same({}, played)
	end)

	it("sounds a hit, a heal and a unit going down", function()
		hero:takeDamage(10)
		sounds:update()
		hero:heal(5)
		sounds:update()
		hero:takeDamage(1000)
		sounds:update()

		assert.are.same({ "hit", "heal", "down" }, played)
	end)

	it("sounds a save and the outcome once each", function()
		civilian.saved, outcome = true, "won"
		sounds:update()
		sounds:update()

		assert.are.same({ "saved", "win" }, played)
	end)
end)
