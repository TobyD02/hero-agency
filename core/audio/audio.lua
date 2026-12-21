local class = require("core.class")
local Log = require("core.log")

--- One sound or music track
---@class SoundDefinition
---@field file string
---@field volume number From 0 to 1
---@field voices integer? How many of a sound may be heard at once. Music takes no notice.

---@class SoundSet
---@field effectsVolume number From 0 to 1, on top of each sound's own
---@field musicVolume number From 0 to 1, on top of each track's own
---@field effects table<string, SoundDefinition>
---@field music table<string, SoundDefinition>

--- What the audio is played with, such as love.audio
---@class AudioBackend
---@field newSource fun(file: string, type: "static"|"stream"): love.Source
---@field setVolume fun(volume: number)

--- Plays sounds and music by name. A file that cannot be loaded is warned of once and then silent.
---@class Audio
---@field _backend AudioBackend
---@field _sounds table<string, love.Source[]> Each sound's sources, the first made on loading
---@field _voices table<string, integer> The most sources each sound may have
---@field _music table<string, love.Source>
---@field _track love.Source? The music playing
---@field _muted boolean
local Audio = class()

--- For a sound that does not say
local DEFAULT_VOICES = 4

---@param backend AudioBackend
---@param definition SoundDefinition
---@param type "static"|"stream"
---@param volume number
---@return love.Source?
local function load(backend, definition, type, volume)
	local loaded, source = pcall(backend.newSource, definition.file, type)
	if not loaded then
		Log.warning("Sound not loaded", { file = definition.file, error = source })
		return
	end

	source:setVolume(definition.volume * volume)
	return source
end

---@param backend AudioBackend
---@param set SoundSet
---@return Audio
function Audio.new(backend, set)
	local sounds, voices, music = {}, {}, {}
	for name, definition in pairs(set.effects) do
		sounds[name] = { load(backend, definition, "static", set.effectsVolume) }
		voices[name] = definition.voices or DEFAULT_VOICES
	end
	for name, definition in pairs(set.music) do
		local source = load(backend, definition, "stream", set.musicVolume)
		if source then
			source:setLooping(true)
			music[name] = source
		end
	end

	local self = { _backend = backend, _sounds = sounds, _voices = voices, _music = music, _muted = false }
	return setmetatable(self, Audio) --[[@as Audio]]
end

--- Plays a sound over any already playing, unless it has all its voices in use
---@param self Audio
---@param name string
function Audio:play(name)
	local sources = self._sounds[name]
	if not sources then
		Log.warning("Unknown sound", { name = name })
		return
	end
	if not sources[1] then
		return
	end

	for _, source in ipairs(sources) do
		if not source:isPlaying() then
			source:play()
			return
		end
	end

	if #sources < self._voices[name] then
		local source = sources[1]:clone()
		table.insert(sources, source)
		source:play()
	end
end

--- Loops a track in place of any other. Asking for the one playing does not restart it.
---@param self Audio
---@param name string
function Audio:playMusic(name)
	local track = self._music[name]
	if track == self._track then
		return
	end

	if self._track then
		self._track:stop()
	end
	self._track = track
	if track then
		track:play()
	end
end

--- Silences everything, or lets it be heard again. Music carries on while silent.
---@param self Audio
function Audio:toggleMute()
	self._muted = not self._muted
	self._backend.setVolume(self._muted and 0 or 1)
	Log.info("Mute", { on = self._muted })
end

return Audio
