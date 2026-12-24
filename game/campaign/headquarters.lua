local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.headquarters")
local upgrades = require("game.content.upgrades")

--- Work on the headquarters that takes money and time, one at a time. Plain data, so that it is saved.
---@class Job
---@field kind "upgrade" What is done when it is finished
---@field upgrade UpgradeId
---@field level integer The level it takes the upgrade to
---@field doneAt number In the agency's minutes

---@class HeadquartersHooks
---@field now fun(): number The agency's time, in minutes
---@field finishAt fun(at: number) Has `finishJob` called at that time

--- The player's building, its upgrades and the job under way. It works on the player's organisation,
--- which is what is saved.
---@class Headquarters
---@field _organisation Organisation
---@field _hooks HeadquartersHooks
local Headquarters = class()

local MINUTES_PER_HOUR = 60

--- What each kind of job does to the organisation when it is finished
---@type table<string, fun(organisation: Organisation, job: Job)>
local finishers = {
	upgrade = function(organisation, job)
		organisation.upgrades[job.upgrade] = job.level
	end,
}

--- Gives an organisation the building and upgrade levels it starts with, where it has none, as one
--- saved before there were any has
---@param organisation Organisation
function Headquarters.fillIn(organisation)
	organisation.building = organisation.building or config.startBuilding
	organisation.upgrades = organisation.upgrades or {}
	for _, upgrade in ipairs(upgrades) do
		organisation.upgrades[upgrade.id] = organisation.upgrades[upgrade.id] or 0
	end
end

---@param organisation Organisation Filled in
---@param hooks HeadquartersHooks
---@return Headquarters
function Headquarters.new(organisation, hooks)
	local self = setmetatable({ _organisation = organisation, _hooks = hooks }, Headquarters)
	return self --[[@as Headquarters]]
end

--- A job in words, such as "Quarters level 1"
---@param job Job
---@return string
function Headquarters.jobName(job)
	for _, upgrade in ipairs(upgrades) do
		if upgrade.id == job.upgrade then
			return upgrade.name .. " level " .. job.level
		end
	end

	return "Work"
end

---@param self Headquarters
---@return integer
function Headquarters:getBuilding()
	return self._organisation.building
end

---@param self Headquarters
---@param id UpgradeId
---@return integer
function Headquarters:getLevel(id)
	return self._organisation.upgrades[id]
end

--- What an upgrade does now
---@param self Headquarters
---@param id UpgradeId
---@return UpgradeLevel
function Headquarters:getEffects(id)
	return config.levels[id][self:getLevel(id)]
end

--- The level after this one, with what it takes, or nil at the last there is
---@param self Headquarters
---@param id UpgradeId
---@return UpgradeLevel?
function Headquarters:getNext(id)
	return config.levels[id][self:getLevel(id) + 1]
end

--- The job under way, if there is one
---@param self Headquarters
---@return Job?
function Headquarters:getJob()
	return self._organisation.job
end

--- Minutes until the job under way is done, or nil with none
---@param self Headquarters
---@return number?
function Headquarters:getTimeLeft()
	local job = self:getJob()
	return job and math.max(0, job.doneAt - self._hooks.now())
end

--- Why an upgrade can't be started now, or nil if it can
---@param self Headquarters
---@param id UpgradeId
---@return string?
function Headquarters:problemWith(id)
	local next = self:getNext(id)
	if not next then
		return "At the most level"
	end
	if self:getLevel(id) >= self:getBuilding() then
		return "At the most for this building"
	end
	if self:getJob() then
		return "Another job is under way"
	end
	if self._organisation.money < next.cost then
		return "Not enough money"
	end
end

--- Pays for an upgrade's next level and starts the work on it
---@param self Headquarters
---@param id UpgradeId
---@return boolean started
function Headquarters:upgrade(id)
	local problem = self:problemWith(id)
	if problem then
		Log.debug("Upgrade refused", { upgrade = id, problem = problem })
		return false
	end

	local next = self:getNext(id) --[[@as UpgradeLevel]]
	local doneAt = self._hooks.now() + next.hours * MINUTES_PER_HOUR
	self._organisation.money = self._organisation.money - next.cost
	self._organisation.job = { kind = "upgrade", upgrade = id, level = self:getLevel(id) + 1, doneAt = doneAt }
	self._hooks.finishAt(doneAt)
	Log.info("Job started", { upgrade = id, doneAt = doneAt, money = self._organisation.money })
	return true
end

--- Does what the job under way was for
---@param self Headquarters
---@return Job? finished Nil with no job
function Headquarters:finishJob()
	local job = self:getJob()
	if not job then
		return nil
	end

	finishers[job.kind](self._organisation, job)
	self._organisation.job = nil
	Log.info("Job done", { upgrade = job.upgrade, level = job.level })
	return job
end

return Headquarters
