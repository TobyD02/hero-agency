local HeroColumn = require("game.incident.hero_column")
local HeroPanel = require("game.incident.hero_panel")
local testHeroes = require("spec.heroes")
local HeroStatus = require("game.incident.hero_status")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")

local WIDTH = 1280
--- The smallest window, and where the Centre button starts in it
local MIN_HEIGHT = 540
local CENTRE_TOP = MIN_HEIGHT - 56

---@return Incident
local function fourHeroes()
	return Incident.new(Layout.new({ "@@@@" }), testHeroes.squad(4), "combat")
end

---@param rect Rect
---@return number x Just inside its top left
---@return number y
local function inside(rect)
	local x, y = rect:getValues()
	return x + 1, y + 1
end

describe("HeroPanel", function()
	local abilities = testHeroes.profile(nil, { "basic_strike", "guard", "first_aid" }).abilities

	it("shows attacks, then guards, then healing", function()
		local mixed = testHeroes.profile(nil, { "first_aid", "guard", "basic_strike" }).abilities
		local found = {}
		for _, ability in ipairs(HeroPanel.shown(mixed)) do
			table.insert(found, ability.id)
		end

		assert.are.same({ "basic_strike", "guard", "first_aid" }, found)
	end)

	it("lays the abilities out in a row", function()
		local layout = HeroPanel.arrange(0, 0, abilities)

		assert.are.equal(3, #layout.abilities)
		assert.is_true(layout.abilities[2].bounds:getValues() > layout.abilities[1].bounds:getValues())
	end)

	it("lists the panels by group, apart from each other, and finds what is on one", function()
		local incident = fourHeroes()
		local heroes, groups = incident:getHeroes(), incident:getGroups()
		groups:move(heroes[1], 2)
		local column = HeroColumn.new(WIDTH, groups:getAll())
		local blocks = column:getBlocks()

		assert.are.same({ 1, 2 }, { blocks[1].number, blocks[2].number })
		assert.are.equal(heroes[2], blocks[1].panels[1].hero)
		assert.are.equal(heroes[1], blocks[2].panels[1].hero)
		local _, firstTop, _, firstHeight = blocks[1].bounds:getValues()
		local _, secondTop = blocks[2].bounds:getValues()
		assert.is_true(secondTop > firstTop + firstHeight)

		local layout = assert(column:layoutOf(heroes[1]))
		local hit = assert(column:hitAt(inside(layout.portrait)))
		assert.are.equal(heroes[1], hit.hero)
		assert.is_nil(hit.ability)
		assert.are.equal(heroes[1], column:portraitAt(inside(layout.portrait)))
		assert.is_nil(column:portraitAt(inside(layout.health)))
		assert.is_true(assert(column:hitAt(inside(layout.leader))).leader)
		assert.are.equal(layout.abilities[1].ability, assert(column:hitAt(inside(layout.abilities[1].bounds))).ability)
		assert.is_true(column:covers(inside(blocks[2].heading)))

		assert.is_nil(column:hitAt(10, 10))
		assert.is_false(column:covers(10, 10))
	end)

	it("fits four groups of one above the Centre button in the smallest window", function()
		local incident = fourHeroes()
		local heroes, groups = incident:getHeroes(), incident:getGroups()
		for number, hero in ipairs(heroes) do
			groups:move(hero, number)
		end

		local blocks = HeroColumn.new(WIDTH, groups:getAll()):getBlocks()
		local _, top, _, height = blocks[4].bounds:getValues()

		assert.is_true(top + height <= CENTRE_TOP)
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
		assert.are.equal("Waiting", HeroStatus.describeMode(hero))

		hero:setDoing("attack")
		assert.are.equal("Attacking: Punch", HeroStatus.describeMode(hero))
		hero:setDoing("block")
		assert.are.equal("Blocking: Guard", HeroStatus.describeMode(hero))
		hero:setDoing("heal")
		assert.are.equal("Healing: Field medicine", HeroStatus.describeMode(hero))
		hero:getEnergy():getPool("focus"):set(0)
		assert.are.equal("Healing: First aid (no Focus)", HeroStatus.describeMode(hero))
		hero:setDoing("save")
		assert.are.equal("Saving", HeroStatus.describeMode(hero))
	end)
end)
