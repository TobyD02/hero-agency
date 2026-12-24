--- The headquarters' upgrades: what each is called and what it does in words. What a level costs
--- and gives is in `game/config/headquarters.lua`, by the same ID.

---@alias UpgradeId "quarters"|"infirmary"|"training"|"radio"

---@class UpgradeDefinition
---@field id UpgradeId Saved, so never renamed
---@field name string
---@field describe fun(level: UpgradeLevel): string What it does at a level

---@type UpgradeDefinition[] In the order they are listed
return {
	{
		id = "quarters",
		name = "Quarters",
		describe = function(level)
			return "Room for " .. level.heroes .. " heroes"
		end,
	},
	{
		id = "infirmary",
		name = "Infirmary",
		describe = function(level)
			return "Injuries and healing take " .. level.timePercent .. "% of the time"
		end,
	},
	{
		id = "training",
		name = "Training room",
		describe = function(level)
			return "Missions give " .. level.experiencePercent .. "% experience"
		end,
	},
	{
		id = "radio",
		name = "Dispatch radio",
		describe = function(level)
			return "Calls last " .. level.lastsPercent .. "% as long, " .. level.calls .. " can be open"
		end,
	},
}
