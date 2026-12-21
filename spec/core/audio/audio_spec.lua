local Audio = require("core.audio.audio")

--- Stands in for love.Source, staying "playing" until stopped
---@param made table[] Each source is added to it
---@return table
local function newSource(made)
	local source = { playing = false, plays = 0 }
	---@param volume number
	function source:setVolume(volume)
		self.volume = volume
	end
	---@param looping boolean
	function source:setLooping(looping)
		self.looping = looping
	end
	---@return boolean
	function source:isPlaying()
		return self.playing
	end
	function source:play()
		self.playing = true
		self.plays = self.plays + 1
	end
	function source:stop()
		self.playing = false
	end
	---@return table
	function source:clone()
		return newSource(made)
	end
	table.insert(made, source)
	return source
end

describe("Audio", function()
	local made, volume, audio

	before_each(function()
		made, volume = {}, 1
		local backend = {
			---@param file string
			---@return table
			newSource = function(file)
				assert(file ~= "missing", "no such file")
				local source = newSource(made)
				source.file = file
				return source
			end,
			setVolume = function(value)
				volume = value
			end,
		}
		audio = Audio.new(backend --[[@as any]], -- Not real sources
		{
			effectsVolume = 0.5,
			musicVolume = 0.25,
			effects = { hit = { file = "hit", volume = 0.5, voices = 2 }, gone = { file = "missing", volume = 1 } },
			music = { calm = { file = "calm", volume = 1 }, tense = { file = "tense", volume = 1 } },
		})
	end)

	---@param file string
	---@return table?
	local function source(file)
		for _, each in ipairs(made) do
			if each.file == file then
				return each
			end
		end
	end

	it("sets each volume by its group's", function()
		assert.are.equal(0.25, source("hit").volume)
		assert.are.equal(0.25, source("calm").volume)
	end)

	it("overlaps a sound up to its voices", function()
		local before = #made

		audio:play("hit")
		audio:play("hit")
		audio:play("hit")

		assert.are.equal(before + 1, #made)
	end)

	it("reuses a voice that has finished", function()
		local before = #made

		audio:play("hit")
		source("hit"):stop()
		audio:play("hit")

		assert.are.equal(before, #made)
		assert.are.equal(2, source("hit").plays)
	end)

	it("is silent for a file that would not load, or an unknown name", function()
		assert.has_no_error(function()
			audio:play("gone")
			audio:play("nothing")
			audio:playMusic("nothing")
		end)
	end)

	it("loops one track at a time without restarting it", function()
		audio:playMusic("calm")
		audio:playMusic("calm")

		assert.is_true(source("calm").looping)
		assert.are.equal(1, source("calm").plays)

		audio:playMusic("tense")

		assert.is_false(source("calm").playing)
		assert.is_true(source("tense").playing)
	end)

	it("mutes and unmutes", function()
		audio:toggleMute()
		assert.are.equal(0, volume)

		audio:toggleMute()
		assert.are.equal(1, volume)
	end)
end)
