local Save = require("core.save")

---@return SaveFiles, table<string, string>
local function memoryFiles()
	local stored = {}
	return {
		read = function(path)
			return stored[path]
		end,
		write = function(path, text)
			stored[path] = text
			return true
		end,
	}, stored
end

describe("Save", function()
	it("reads back what it wrote, including nested tables, odd strings and fractions", function()
		local files = memoryFiles()
		local data = {
			version = 1,
			name = 'Quote " and \\ and\nnewline',
			ratio = 0.1,
			big = 2147483646,
			flag = false,
			list = { "a", "b" },
			byId = { [3] = { x = 1 }, [12] = { x = 2 } },
			empty = {},
		}

		assert.is_true(Save.write(files, "save.lua", data))

		assert.are.same(data, Save.read(files, "save.lua"))
	end)

	it("writes the same text for the same table", function()
		local one = Save.serialise({ b = 1, a = 2, [2] = "x", [1] = "y" })
		local other = Save.serialise({ [1] = "y", a = 2, [2] = "x", b = 1 })

		assert.are.equal(one, other)
	end)

	it("gives nothing for a missing file", function()
		assert.is_nil(Save.read(memoryFiles(), "none.lua"))
	end)

	it("gives nothing for a damaged file", function()
		local files, stored = memoryFiles()
		stored["save.lua"] = "return { version = "

		assert.is_nil(Save.read(files, "save.lua"))
	end)

	it("gives nothing for a file that is not a table", function()
		local files, stored = memoryFiles()
		stored["save.lua"] = "return 5"

		assert.is_nil(Save.read(files, "save.lua"))
	end)

	it("runs a file with no access to the game", function()
		local files, stored = memoryFiles()
		stored["save.lua"] = 'return { x = os.getenv("HOME") }'

		assert.is_nil(Save.read(files, "save.lua"))
	end)

	it("refuses compiled code", function()
		local files, stored = memoryFiles()
		stored["save.lua"] = string.dump(function()
			return {}
		end)

		assert.is_nil(Save.read(files, "save.lua"))
	end)

	it("refuses to save what it cannot write out, and reports it", function()
		local files = memoryFiles()

		assert.is_false(Save.write(files, "save.lua", { f = print }))
		assert.is_nil(Save.read(files, "save.lua"))
	end)

	it("reports a file that could not be written", function()
		local files = {
			read = function() end,
			write = function()
				return false, "disk full"
			end,
		}

		assert.is_false(Save.write(files, "save.lua", {}))
	end)
end)
