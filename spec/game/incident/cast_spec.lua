local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")

testHeroes.plainVillains()

---@param rows string[]
---@return Unit[]
local function villainsOf(rows)
	return Incident.new(Layout.new(rows), testHeroes.squad(1), "combat", nil, testHeroes.noLuck):getVillains()
end

describe("An incident's villains", function()
	it("are DPS in a team of one or two", function()
		for _, villain in ipairs(villainsOf({ "@.vv" })) do
			assert.are.equal("dps", villain:getAttributes():getCharacter().role)
		end
	end)

	it("include a tank, a scout and a healer in a bigger team", function()
		local roles = {}
		for index, villain in ipairs(villainsOf({ "@.vvvvv" })) do
			roles[index] = villain:getAttributes():getCharacter().role
		end

		assert.are.same({ "dps", "dps", "tank", "scout", "healer" }, roles)
	end)

	it("are about as tough at level 1 as their role's numbers", function()
		local villain = villainsOf({ "@.v" })[1]

		assert.are.equal(50, villain:getMaxHealth())
		assert.are.equal(1, (villain:getAttributes():getCharacter() --[[@as Profile]]).person.level)
	end)

	it("go by first names that differ from each other's and the squad's", function()
		local seen = { Test = true }
		for _, villain in ipairs(villainsOf({ "@.vvvvv" })) do
			assert.is_nil(seen[villain:getName()])
			seen[villain:getName()] = true
		end
	end)

	it("never save civilians or get each other up", function()
		for _, villain in ipairs(villainsOf({ "@.vvvvv" })) do
			assert.is_nil(villain:getTactics():get("save"))
			assert.is_nil(villain:getTactics():get("revive"))
		end
	end)

	it("include a boss much tougher than the rest at the same level", function()
		local incident = Incident.new(Layout.new({ "@.B.v" }), testHeroes.squad(1), "boss", nil, testHeroes.noLuck)
		local boss, villain = incident:getBoss(), incident:getVillains()[1]

		assert.are.equal(300, assert(boss):getMaxHealth())
		assert.are.equal(50, villain:getMaxHealth())
	end)
end)
