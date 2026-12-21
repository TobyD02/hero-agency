local SimClock = require("core.time.sim_clock")

describe("SimClock", function()
	it("starts paused, so no time is worth anything", function()
		local clock = SimClock.new(5, 1)

		assert.is_true(clock:isPaused())
		assert.are.equal(0, clock:minutesIn(10))
		assert.are.equal(5, clock:getTime())
	end)

	it("counts minutes by speed and the base rate", function()
		local clock = SimClock.new(0, 1)
		clock:setSpeed(5)

		assert.are.equal(10, clock:minutesIn(2))
		clock:advance(10)
		assert.are.equal(10, clock:getTime())
	end)

	it("pauses again with a speed of 0, and never runs backwards", function()
		local clock = SimClock.new(0, 2)
		clock:setSpeed(2)
		assert.are.equal(4, clock:minutesIn(1))

		clock:setSpeed(0)
		assert.is_true(clock:isPaused())
		clock:setSpeed(-3)
		assert.are.equal(0, clock:getSpeed())
	end)
end)
