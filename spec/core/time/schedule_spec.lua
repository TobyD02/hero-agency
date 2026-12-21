local Schedule = require("core.time.schedule")

describe("Schedule", function()
	it("gives events earliest first, and in order added when at the same time", function()
		local schedule = Schedule.new(Schedule.emptyData())
		schedule:add(30, "c")
		schedule:add(10, "a")
		schedule:add(30, "d")
		schedule:add(20, "b")

		local kinds = {}
		while schedule:peek() do
			table.insert(kinds, (schedule:pop() --[[@as ScheduledEvent]]).kind)
		end

		assert.are.same({ "a", "b", "c", "d" }, kinds)
	end)

	it("peeks without removing, and has nothing when empty", function()
		local schedule = Schedule.new(Schedule.emptyData())
		assert.is_nil(schedule:peek())
		assert.is_nil(schedule:pop())

		schedule:add(5, "x", { id = 1 })
		assert.are.equal("x", (schedule:peek() --[[@as ScheduledEvent]]).kind)
		assert.is_not_nil(schedule:peek())
	end)

	it("knows whether a kind is waiting", function()
		local schedule = Schedule.new(Schedule.emptyData())
		schedule:add(5, "x")

		assert.is_true(schedule:has("x"))
		assert.is_false(schedule:has("y"))
	end)

	it("keeps its order in data that is read back", function()
		local data = Schedule.emptyData()
		local schedule = Schedule.new(data)
		schedule:add(9, "late")
		schedule:add(1, "early")

		local again = Schedule.new(data)
		again:add(1, "early too")

		assert.are.equal("early", (again:pop() --[[@as ScheduledEvent]]).kind)
		assert.are.equal("early too", (again:pop() --[[@as ScheduledEvent]]).kind)
	end)
end)
