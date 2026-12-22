local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")

---@param rows string[]
---@return Unit[]
local function villainsOf(rows)
	return Incident.new(Layout.new(rows), testHeroes.squad(1), "combat", nil, testHeroes.noLuck):getVillains()
end

describe("An incident's villains", function()
	it("are thugs where there are few", function()
		for _, villain in ipairs(villainsOf({ "@.vv" })) do
			assert.are.equal("thug", villain:getType())
		end
	end)

	it("include a brute and a medic where there are more, each named by type", function()
		local names = {}
		for index, villain in ipairs(villainsOf({ "@.vvvvv" })) do
			names[index] = villain:getName()
		end

		assert.are.same({ "thug 1", "thug 2", "brute 1", "thug 3", "medic 1" }, names)
	end)

	it("never save civilians or get each other up", function()
		for _, villain in ipairs(villainsOf({ "@.vvvvv" })) do
			assert.is_nil(villain:getTactics():get("save"))
			assert.is_nil(villain:getTactics():get("revive"))
		end
	end)
end)
