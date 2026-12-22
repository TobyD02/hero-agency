local SquadChoice = require("game.team.squad_choice")

---@param count integer
---@return Person[]
local function people(count)
	local list = {}
	for id = 1, count do
		---@diagnostic disable-next-line: missing-fields -- Only the ID matters here
		list[id] = { id = id }
	end
	return list
end

---@param choice SquadChoice
---@return integer[]
local function ids(choice)
	local chosen = {}
	for _, person in ipairs(choice:getChosen()) do
		table.insert(chosen, person.id)
	end
	return chosen
end

describe("SquadChoice", function()
	it("starts with as many as there is room for", function()
		assert.are.same({ 1, 2 }, ids(SquadChoice.new(people(3), 2)))
		assert.are.same({ 1 }, ids(SquadChoice.new(people(1), 2)))
	end)

	it("swaps one for another, and adds none while full", function()
		local choice = SquadChoice.new(people(3), 2)

		choice:toggle(3)
		assert.are.same({ 1, 2 }, ids(choice))

		choice:toggle(1)
		choice:toggle(3)
		assert.are.same({ 2, 3 }, ids(choice))
	end)

	it("takes nobody who is not fit to go", function()
		local choice = SquadChoice.new(people(1), 2)

		choice:toggle(9)

		assert.are.same({ 1 }, ids(choice))
	end)
end)
