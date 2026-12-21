--- The game's sounds and music. A file that is missing is silent (`assets/audio/README.md`).

---@type SoundSet
return {
	effectsVolume = 0.8,
	musicVolume = 0.4,
	effects = {
		hit = { file = "assets/audio/hit.wav", volume = 0.6 },
		--- Healing goes on for a while, so one voice keeps it from piling up
		heal = { file = "assets/audio/heal.wav", volume = 0.5, voices = 1 },
		down = { file = "assets/audio/down.wav", volume = 1 },
		saved = { file = "assets/audio/saved.wav", volume = 1 },
		click = { file = "assets/audio/click.wav", volume = 0.7 },
		win = { file = "assets/audio/win.wav", volume = 1, voices = 1 },
		lose = { file = "assets/audio/lose.wav", volume = 1, voices = 1 },
	},
	music = {
		theme = { file = "assets/audio/ExplorationLoop.wav", volume = 1 },
	},
}
