local HeroColumn = require("game.incident.hero_column")
local Controls = require("game.incident.controls")
local HeroPanel = require("game.incident.hero_panel")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local PortraitDrag = require("game.incident.portrait_drag")
local PortraitDragView = require("game.incident.portrait_drag_view")
local Squad = require("game.squad")
local testHeroes = require("spec.heroes")

--- A scout, a tank and a damage dealer
---@return Squad
local function mixedSquad()
	local squad = Squad.new({ testHeroes.profile(), testHeroes.profile(), testHeroes.profile() })
	for index, role in ipairs({ "dps", "tank", "scout" }) do
		squad:getMembers()[index].profile.role = role
	end

	return squad
end

---@param squad Squad?
---@return Incident
---@return Unit[] heroes
---@return Groups
local function newIncident(squad)
	local incident = Incident.new(Layout.new({ "@@@.....v" }), squad or mixedSquad(), "combat")
	return incident, incident:getHeroes(), incident:getGroups()
end

---@param groups Groups
---@return integer[][] numbers Each group's number and how many are in it
local function sizes(groups)
	local found = {}
	for index, group in ipairs(groups:getAll()) do
		found[index] = { group.number, #group.members }
	end

	return found
end

describe("Groups", function()
	it("starts everyone in group 1", function()
		local incident, heroes, groups = newIncident()

		assert.are.same({ { 1, 3 } }, sizes(groups))
		assert.are.same(heroes, groups:membersOf(heroes[2]))
		assert.are.same({}, groups:membersOf(incident:getVillains()[1]))
	end)

	it("moves heroes between groups, and gives the lowest free number", function()
		local _, heroes, groups = newIncident()

		assert.are.equal(2, groups:getFreeNumber())
		groups:move(heroes[1], 2)
		groups:move(heroes[2], 3)
		assert.are.same({ { 1, 1 }, { 2, 1 }, { 3, 1 } }, sizes(groups))

		groups:move(heroes[1], 3)
		assert.are.equal(2, groups:getFreeNumber())
		assert.are.same({ heroes[1], heroes[2] }, groups:membersOf(heroes[2]))
	end)

	it("leads by role unless one is chosen, and goes back on a second click", function()
		local _, heroes, groups = newIncident()

		assert.are.equal(heroes[3], groups:getLeader(1))
		groups:toggleLeader(heroes[1])
		assert.are.equal(heroes[1], groups:getChosen(1))
		assert.are.equal(heroes[1], groups:getLeader(1))
		groups:toggleLeader(heroes[1])
		assert.is_nil(groups:getChosen(1))
		assert.are.equal(heroes[3], groups:getLeader(1))
	end)

	it("goes by role while the chosen one is not exploring by themselves", function()
		local incident, heroes, groups = newIncident()
		groups:toggleLeader(heroes[1])

		incident:toggleAuto(heroes[1])
		assert.are.equal(heroes[3], groups:getLeader(1))
		assert.are.equal(heroes[1], groups:getChosen(1))
		incident:toggleAuto(heroes[1])
		assert.are.equal(heroes[1], groups:getLeader(1))

		heroes[1]:getTactics():set("explore", nil)
		assert.are.equal(heroes[3], groups:getLeader(1))
	end)

	it("drops the choice of one who moves to another group", function()
		local _, heroes, groups = newIncident()
		groups:toggleLeader(heroes[1])

		groups:move(heroes[1], 2)
		assert.is_nil(groups:getChosen(1))
		assert.is_nil(groups:getChosen(2))
		groups:move(heroes[1], 1)
		assert.is_nil(groups:getChosen(1))
	end)

	it("counts a chosen leader only while there is one group", function()
		local _, heroes, groups = newIncident()
		groups:toggleLeader(heroes[1])
		assert.are.equal(heroes[1], groups:getSoleChosen())

		groups:move(heroes[2], 2)
		assert.is_nil(groups:getSoleChosen())
	end)

	it("keeps groups and chosen leaders in each person's setup", function()
		local squad = mixedSquad()
		local incident, heroes, groups = newIncident(squad)
		groups:move(heroes[2], 2)
		groups:move(heroes[3], 2)
		groups:toggleLeader(heroes[2])
		incident:storeHeroes()

		local setup = assert(squad:getMembers()[2].profile.person.setup)
		assert.are.equal(2, setup.group)
		assert.is_true(setup.leads)

		local _, again, restored = newIncident(squad)
		assert.are.same({ { 1, 1 }, { 2, 2 } }, sizes(restored))
		assert.are.equal(again[2], restored:getChosen(2))
		assert.is_nil(restored:getChosen(1))
	end)

	it("loads a save without groups with everyone in group 1", function()
		local squad = mixedSquad()
		for _, member in ipairs(squad:getMembers()) do
			member.profile.person.setup = { priorities = { attack = 3 } }
		end

		local _, _, groups = newIncident(squad)

		assert.are.same({ { 1, 3 } }, sizes(groups))
		assert.is_nil(groups:getChosen(1))
	end)

	it("takes the first of two who were both chosen to lead one group", function()
		local squad = mixedSquad()
		for _, member in ipairs(squad:getMembers()) do
			member.profile.person.setup = { group = 2, leads = true }
		end

		local _, heroes, groups = newIncident(squad)

		assert.are.equal(heroes[1], groups:getChosen(2))
	end)

	it("selects everyone up in a group", function()
		local incident, heroes, groups = newIncident()
		groups:move(heroes[2], 2)
		groups:move(heroes[3], 2)

		incident:selectGroup(2)
		assert.are.same({ heroes[2], heroes[3] }, incident:getSelected())
		incident:selectGroup(5)
		assert.are.same({ heroes[2], heroes[3] }, incident:getSelected())

		heroes[1]:takeDamage(heroes[1]:getMaxHealth())
		incident:selectGroup(1)
		assert.are.same({ heroes[2], heroes[3] }, incident:getSelected())
	end)
end)

describe("Dragging a portrait", function()
	---@param rect Rect
	---@return number x Just inside its top left
	---@return number y
	local function inside(rect)
		local x, y = rect:getValues()
		return x + 1, y + 1
	end

	---@param groups Groups
	---@return HeroColumn
	local function columnOf(groups)
		return HeroColumn.new(1280, groups:getAll())
	end

	it("joins the group it is let go on, and makes a new one clear of the panels", function()
		local _, heroes, groups = newIncident()

		local column = columnOf(groups)
		local own = assert(column:layoutOf(heroes[2])).bounds
		assert.is_nil(PortraitDrag.into(column, groups, heroes[1], inside(own)))
		assert.are.equal(2, PortraitDrag.into(column, groups, heroes[1], 100, 100))

		groups:move(heroes[1], 2)
		column = columnOf(groups)
		assert.are.equal(1, PortraitDrag.into(column, groups, heroes[1], inside(column:getBlocks()[1].heading)))
		-- Alone already, so there is no new group to give them
		assert.is_nil(PortraitDrag.into(column, groups, heroes[1], 100, 100))
		-- The gap between two groups is not clear of the panels
		local x, top, _, height = column:getBlocks()[1].bounds:getValues()
		assert.is_nil(PortraitDrag.into(column, groups, heroes[2], x + 1, top + height + 2))
	end)

	it("moves the hero, also while paused, and only for a drag begun on a portrait", function()
		local incident, heroes, groups = newIncident()
		incident:getClock():togglePause()
		local controls = Controls.new(incident, 1280, 720, {}, mixedSquad():getMembers())
		local layout = assert(columnOf(groups):layoutOf(heroes[1]))
		local fromX, fromY = inside(layout.portrait)

		assert.is_false(controls:drop(100, 100, fromX, fromY))
		assert.is_false(controls:drop(layout.health:getValues()))
		assert.is_true(controls:drop(fromX, fromY, 100, 100))
		assert.are.equal(2, groups:numberOf(heroes[1]))
	end)

	it("says what will happen", function()
		local _, heroes, groups = newIncident()
		groups:move(heroes[1], 2)
		local column = columnOf(groups)

		assert.are.equal("Stays in group 1", PortraitDragView.describe(column, 1, nil))
		assert.are.equal("Join group 2", PortraitDragView.describe(column, 1, 2))
		assert.are.equal("New group 3", PortraitDragView.describe(column, 1, 3))
	end)

	it("is not started by a click on the leader mark, which chooses", function()
		local incident, heroes, groups = newIncident()
		local controls = Controls.new(incident, 1280, 720, {}, mixedSquad():getMembers())
		local x, y = inside(assert(columnOf(groups):layoutOf(heroes[2])).leader)

		assert.is_true(controls:click(x, y))
		assert.are.equal(heroes[2], groups:getChosen(1))
		assert.are.equal(heroes[1], incident:getSelected()[1])
	end)

	it("describes the leader mark", function()
		assert.is_truthy(HeroPanel.describeLeader("role", true):find("by role"))
		assert.is_truthy(HeroPanel.describeLeader("chosen", false):find("while they are not"))
	end)
end)
