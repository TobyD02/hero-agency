local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")

---@param rows string[]
---@return Unit[]
local function villainsOf(rows)
	return Incident.new(Layout.new(rows), testHeroes.squad(1), "combat", nil, testHeroes.noLuck):getVillains()
end

describe("An incident's villains", function()
	it("are DPS where there are few", function()
		for _, villain in ipairs(villainsOf({ "@.vv" })) do
			assert.are.equal("dps", villain:getAttributes():getCharacter().role)
		end
	end)

	it("include a tank and a healer where there are more, each named by role", function()
		local names = {}
		for index, villain in ipairs(villainsOf({ "@.vvvvv" })) do
			names[index] = villain:getName()
		end

		assert.are.same({ "DPS 1", "DPS 2", "Tank 1", "DPS 3", "Healer 1" }, names)
	end)

	it("never save civilians or get each other up", function()
		for _, villain in ipairs(villainsOf({ "@.vvvvv" })) do
			assert.is_nil(villain:getTactics():get("save"))
			assert.is_nil(villain:getTactics():get("revive"))
		end
	end)
end)
