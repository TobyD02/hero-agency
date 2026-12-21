local HeroPanel = require("game.incident.hero_panel")
local testHeroes = require("spec.heroes")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")

local WIDTH = 1280

describe("HeroPanel", function()
	local panel = HeroPanel.new(WIDTH)
	local abilities = testHeroes.profile(nil, { "basic_strike", "guard", "first_aid" }).abilities

	it("shows fighting abilities for fighting and the objective, and support ones for support", function()
		---@param priority UnitPriority
		---@return AbilityId[]
		local function ids(priority)
			local found = {}
			for _, ability in ipairs(HeroPanel.shown(abilities, priority)) do
				table.insert(found, ability.id)
			end
			return found
		end

		assert.are.same({ "basic_strike", "guard" }, ids("fight"))
		assert.are.same({ "basic_strike", "guard" }, ids("objective"))
		assert.are.same({ "first_aid" }, ids("support"))
	end)

	it("stacks the panels down the window and lays the abilities out in a row", function()
		local first, second = panel:arrange(1, abilities), panel:arrange(2, abilities)
		local _, firstTop = first.bounds:getValues()
		local _, secondTop = second.bounds:getValues()
		assert.is_true(secondTop > firstTop)
		assert.are.equal(3, #first.abilities)
		assert.is_true(first.abilities[2].bounds:getValues() > first.abilities[1].bounds:getValues())
	end)

	it("finds a hero by anywhere on their panel but the abilities, and an ability", function()
		local incident = Incident.new(Layout.new({ "@@" }), testHeroes.squad(2), "combat")
		local heroes = incident:getHeroes()
		local layout = panel:arrange(2, HeroPanel.shown(heroes[2]:getLoadout():getAll(), "fight"))

		local x, y = layout.portrait:getValues()
		local hit = assert(panel:hitAt(heroes, x + 1, y + 1))
		assert.are.equal(heroes[2], hit.hero)
		assert.is_nil(hit.ability)

		local ax, ay = layout.abilities[1].bounds:getValues()
		hit = assert(panel:hitAt(heroes, ax + 1, ay + 1))
		assert.are.equal(layout.abilities[1].ability, hit.ability)

		local hx, hy = layout.health:getValues()
		assert.are.equal(heroes[2], assert(panel:hitAt(heroes, hx + 1, hy + 1)).hero)
		local bx, by = layout.bounds:getValues()
		assert.are.equal(heroes[2], assert(panel:hitAt(heroes, bx + 1, by + 1)).hero)

		assert.is_nil(panel:hitAt(heroes, 10, 10))
		assert.is_true(panel:covers(2, x + 1, y + 1))
		assert.is_false(panel:covers(1, x + 1, y + 1))
	end)

	it("cuts an ability's name to its first word, and adds dots where it is cut", function()
		---@param limit integer
		---@return fun(text: string): boolean
		local function within(limit)
			return function(text)
				return #text <= limit
			end
		end

		assert.are.equal("Guard", HeroPanel.iconLabel("Guard", within(7)))
		assert.are.equal("First...", HeroPanel.iconLabel("First aid", within(8)))
		assert.are.equal("Mend...", HeroPanel.iconLabel("Mending touch", within(7)))
		assert.are.equal("Iro...", HeroPanel.iconLabel("Iron guard", within(6)))
	end)

	it("says what a hero is doing", function()
		local incident = Incident.new(Layout.new({ "@" }), testHeroes.squad(1), "combat")
		local hero = incident:getHeroes()[1]
		assert.are.equal("Fighting: Punch", HeroPanel.describeMode(hero))

		incident:chooseAbility(hero, "guard")
		assert.are.equal("Fighting: Guard", HeroPanel.describeMode(hero))

		incident:setPriority("support")
		assert.are.equal("Supporting: Field medicine", HeroPanel.describeMode(hero))

		incident:setPriority("objective")
		assert.are.equal("Objective", HeroPanel.describeMode(hero))
	end)
end)
