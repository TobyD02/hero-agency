local Agency = require("game.agency.agency")
local Polygon = require("core.math.polygon")
local Save = require("core.save")

local area = {
	name = "Test",
	layers = {},
	width = 100,
	height = 100,
	land = { { { x = 0, y = 0 }, { x = 100, y = 0 }, { x = 100, y = 100 }, { x = 0, y = 100 } } },
}

---@type table
local config = {
	minutesPerSecond = 1,
	speeds = { 1, 2, 5 },
	callIntervals = { { min = 60, max = 60 }, { min = 60, max = 60 } },
	newcomerIntervalMin = 100000,
	newcomerIntervalMax = 100000,
	wageIntervalMinutes = 100000,
	callsAtOnceWeights = { 1 },
	chaoticIntervalShare = 0.5,
	comebackPercent = 0,
	comebackDelayMin = 10,
	comebackDelayMax = 10,
	difficulties = { { hours = 1 }, { hours = 2 } },
	sizes = { { calm = { 1, 0 }, chaotic = { 0, 1 } }, { calm = { 1, 0 }, chaotic = { 0, 1 } } },
}

---@param data AgencyData?
---@param ignored Call[]? Filled with the calls that ran out
---@param chaos number? From 0 to 1
---@return Agency, AgencyData
local function makeAgency(data, ignored, chaos)
	data = data or Agency.newData(5)
	local nextId = 0
	local agency = Agency.new(data, config, {
		takeId = function()
			nextId = nextId + 1
			return nextId
		end,
		callIgnored = function(call)
			table.insert(ignored or {}, call)
		end,
		chaos = function()
			return chaos or 0
		end,
		addNewcomer = function() end,
		payWages = function()
			return 0
		end,
		mostCalls = function()
			return 2
		end,
		callLastsPercent = function()
			return 100
		end,
		finishJob = function() end,
		area = function()
			return area
		end,
		size = function()
			return 2
		end,
	})
	return agency, data
end

--- Runs the clock for a stretch of game minutes at speed 1
---@param agency Agency
---@param minutes number
local function run(agency, minutes)
	agency:setSpeed(1)
	agency:update(minutes)
end

describe("Agency", function()
	it("stands still while paused", function()
		local agency = makeAgency()
		agency:update(1000)

		assert.are.equal(0, agency:getTime())
		assert.are.equal(0, #agency:getCalls())
	end)

	it("brings in a call when its time comes, and stops the clock there", function()
		local agency = makeAgency()
		run(agency, 500)

		assert.are.equal(1, #agency:getCalls())
		assert.are.equal(60, agency:getTime())
		assert.is_true(agency:getSpeed() == 0)
		assert.are.equal("call_arrives", (agency:getNotice() --[[@as AgencyNotice]]).kind)
	end)

	it("puts calls on land, with a lifetime from their difficulty", function()
		local agency = makeAgency()
		run(agency, 60)

		local call = agency:getCalls()[1]
		assert.is_true(Polygon.contains(area.land[1], call.x, call.y))
		assert.are.equal(1, call.difficulty)
		assert.are.equal(60, call.arrivedAt)
		assert.are.equal(120, call.expiresAt)
	end)

	it("expires a call without stopping the clock", function()
		local agency = makeAgency()
		run(agency, 60) -- Arrives, and pauses
		run(agency, 60) -- Expires at 120

		assert.are.equal(120, agency:getTime())
		assert.are.equal(0, #agency:getCalls())
		assert.are.equal(1, agency:getSpeed())
		assert.are.equal("call_expires", (agency:getNotice() --[[@as AgencyNotice]]).kind)
	end)

	it("reports a call that expires as ignored, but not one that is closed first", function()
		local ignored = {}
		local agency = makeAgency(nil, ignored)
		run(agency, 60)
		agency:closeCall(agency:getCalls()[1].id)
		run(agency, 60) -- Up to 120, when the closed call would have expired
		run(agency, 60) -- The next arrives, at 120, and pauses
		run(agency, 60) -- And expires, at 180

		assert.are.equal(1, #ignored)
		assert.are.equal(120, ignored[1].arrivedAt)
	end)

	it("can bring in several calls at once, up to the most open", function()
		config.callsAtOnceWeights = { 0, 0, 1 }
		finally(function()
			config.callsAtOnceWeights = { 1 }
		end)
		local agency = makeAgency()
		run(agency, 60)

		assert.are.equal(2, #agency:getCalls())
		assert.are.equal(2, (agency:getNotice() --[[@as AgencyNotice]]).count)
	end)

	it("brings harder calls sooner with more Chaos", function()
		local agency = makeAgency(nil, nil, 1)
		run(agency, 500)

		local call = agency:getCalls()[1]
		assert.are.equal(30, agency:getTime())
		assert.are.equal(2, call.difficulty)
	end)

	it("brings a call back once, harder, at the same spot", function()
		config.comebackPercent = 100
		finally(function()
			config.comebackPercent = 0
		end)
		local agency = makeAgency()
		run(agency, 60)
		local first = agency:getCalls()[1]
		agency:closeCall(first.id)

		agency:followUp(first)
		run(agency, 10)

		local back = agency:getCalls()[1]
		assert.are.equal(2, back.difficulty)
		assert.are.same({ first.x, first.y }, { back.x, back.y })
		assert.are.equal("call_returns", (agency:getNotice() --[[@as AgencyNotice]]).kind)

		agency:closeCall(back.id)
		agency:followUp(back)
		run(agency, 30)
		assert.are.equal(0, #agency:getCalls())
	end)

	it("lets more than one event fall due in a single update", function()
		local agency = makeAgency()
		agency:setSpeed(5)
		agency:update(0.0001)
		assert.are.equal(0, #agency:getCalls())

		-- 300 minutes at once: the first arrival pauses, dropping the rest
		agency:setSpeed(5)
		agency:update(60)
		assert.are.equal(60, agency:getTime())
	end)

	it("misses calls beyond the most open at once", function()
		local agency = makeAgency()
		for _ = 1, 5 do
			run(agency, 60)
		end
		-- Lifetimes are 60 minutes and calls come every 60, so only one stays open
		assert.is_true(#agency:getCalls() <= 2)
	end)

	it("carries on exactly after saving and loading mid-clock", function()
		local first, data = makeAgency()
		run(first, 60)
		run(first, 30)

		local copy = assert(Save.parse(Save.serialise(data)))
		local second = makeAgency(copy --[[@as AgencyData]])
		run(first, 200)
		run(second, 200)

		assert.are.equal(first:getTime(), second:getTime())
		local firstCalls, secondCalls = first:getCalls(), second:getCalls()
		assert.are.equal(#firstCalls, #secondCalls)
		for index, call in ipairs(firstCalls) do
			assert.are.same(call.x, secondCalls[index].x)
			assert.are.same(call.expiresAt, secondCalls[index].expiresAt)
		end
	end)

	it("starts paused after loading, and schedules a first call if there is none", function()
		local agency, data = makeAgency()
		assert.is_true(agency:getSpeed() == 0)
		assert.are.equal(3, #data.schedule.entries) -- The first call, newcomer and payday
	end)

	it("drops saved calls that have no kind or seed to answer them with", function()
		local data = Agency.newData(5)
		---@diagnostic disable-next-line: missing-fields -- As an older save has it
		data.calls[1] = { id = 1, difficulty = 1, x = 1, y = 1, arrivedAt = 0, expiresAt = 60 }
		local agency = makeAgency(data)

		assert.are.equal(0, #agency:getCalls())
	end)

	it("recognises data that can't be played", function()
		assert.is_nil(Agency.problemWith(Agency.newData(1)))
		assert.is_not_nil(Agency.problemWith(nil))
		assert.is_not_nil(Agency.problemWith({ time = 0 }))
	end)
end)
