local Log = require("core.log")

describe("Log", function()
	local lines
	local time = os.time({ year = 2026, month = 1, day = 2, hour = 3, min = 4, sec = 5 })

	before_each(function()
		Log.reset()
		lines = {}
		Log.configure({
			output = function(line)
				lines[#lines + 1] = line
			end,
			clock = function()
				return time
			end,
		})
	end)

	after_each(Log.reset)

	it("writes the time, level, message and data", function()
		Log.info("Villain defeated", { points = 50, name = "boss" })
		Log.warning("No data")

		assert.are.same({
			'03:04:05 INFO    Villain defeated  {name="boss", points=50}',
			"03:04:05 WARNING No data",
		}, lines)
	end)

	it("formats lists, nesting, single values and line breaks", function()
		Log.debug("list", { 3, 1, { x = true } })
		Log.debug("number", 12)
		Log.debug("text", "a\nb")

		assert.are.equal("03:04:05 DEBUG   list  {3, 1, {x=true}}", lines[1])
		assert.are.equal("03:04:05 DEBUG   number  12", lines[2])
		assert.are.equal('03:04:05 DEBUG   text  "a\\nb"', lines[3])
	end)

	it("stops at a table that contains itself", function()
		local loop = {}
		loop.self = loop

		Log.info("loop", loop)

		assert.are.equal("03:04:05 INFO    loop  {self={self={self={...}}}}", lines[1])
	end)

	it("keeps the data as it was when logged", function()
		local data = { health = 10 }

		Log.info("hit", data)
		data.health = 0

		assert.are.equal("{health=10}", Log.getEntries()[1].data)
	end)

	it("outputs only the level and above, but keeps everything", function()
		Log.setLevel("WARNING")

		Log.debug("a")
		Log.info("b")
		Log.warning("c")
		Log.error("d")

		assert.are.same({ "03:04:05 WARNING c", "03:04:05 ERROR   d" }, lines)
		assert.are.equal(4, #Log.getEntries())
		assert.is_false(Log.isShown("INFO"))
		assert.is_true(Log.isShown("ERROR"))
	end)

	it("drops the oldest entries once the history is full", function()
		for i = 1, 1002 do
			Log.debug(tostring(i))
		end

		local entries = Log.getEntries()
		assert.are.equal(1000, #entries)
		assert.are.equal("3", entries[1].message)
		assert.are.equal("1002", entries[#entries].message)
	end)

	it("rejects an unknown level", function()
		---@type string
		local level = "WARN"

		assert.has_error(function()
			Log.setLevel(level --[[@as LogLevel]])
		end)
	end)
end)
