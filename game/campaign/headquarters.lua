local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.headquarters")
local upgrades = require("game.content.upgrades")
local buildings = require("game.content.buildings")

--- Work on the headquarters that takes money and time. Each upgrade has one at a most, and there is
--- one move at a time. Plain data, so that it is saved.
---@class JobKey What tells the jobs under way apart, as a `Job` does
---@field kind "upgrade"|"move" What is done when it is finished
---@field upgrade UpgradeId? Of an upgrade

---@class Job : JobKey
---@field level integer What it takes the upgrade to, or the building
---@field doneAt number In the agency's minutes

---@class HeadquartersHooks
---@field now fun(): number The agency's time, in minutes
---@field finishAt fun(job: Job) Has `finishJob` called for the job when it is due

--- The player's building, its upgrades and the jobs under way. It works on the player's organisation,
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
	move = function(organisation, job)
		organisation.building = job.level
	end,
}

--- The level of the quarters it takes to hold a team, or the most there is
---@param heroes integer
---@return integer
local function quartersFor(heroes)
	local level = 0
	while level < #config.levels.quarters and config.levels.quarters[level].heroes < heroes do
		level = level + 1
	end

	return level
end

--- Gives an organisation the building and upgrade levels it has none of, as a new one has, or one
--- saved before there were any. It gets the smallest building whose quarters can hold its team, the
--- quarters at the level that takes and the other upgrades one level below the building's size. A job
--- saved when there was one at a time goes into the list.
---@param organisation Organisation
---@param heroes integer How many are on its team
function Headquarters.fillIn(organisation, heroes)
	local quarters = quartersFor(heroes)
	organisation.building = organisation.building
		or math.min(#buildings, math.max(config.startBuilding, quarters))
	organisation.upgrades = organisation.upgrades or {}
	organisation.jobs = organisation.jobs or { organisation.job }
	organisation.job = nil
	for _, upgrade in ipairs(upgrades) do
		local level = upgrade.id == "quarters" and quarters or organisation.building - 1
		organisation.upgrades[upgrade.id] = organisation.upgrades[upgrade.id] or level
	end
end

---@param organisation Organisation Filled in
---@param hooks HeadquartersHooks
---@return Headquarters
function Headquarters.new(organisation, hooks)
	local self = setmetatable({ _organisation = organisation, _hooks = hooks }, Headquarters)
	return self --[[@as Headquarters]]
end

--- A job in words, such as "Quarters level 1" or "Move to the office"
---@param job Job
---@return string
function Headquarters.jobName(job)
	if job.kind == "move" then
		return "Move to the " .. buildings[job.level].name:lower()
	end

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
---@return string
function Headquarters:getBuildingName()
	return buildings[self:getBuilding()].name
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

--- The levels of all the upgrades together
---@param self Headquarters
---@return integer
function Headquarters:getUpgradeLevels()
	local total = 0
	for _, upgrade in ipairs(upgrades) do
		total = total + self:getLevel(upgrade.id)
	end

	return total
end

--- The building after this one, with what it takes to move there, or nil in the biggest
---@param self Headquarters
---@return Move?
---@return string? name
function Headquarters:getNextMove()
	local size = self:getBuilding() + 1
	local move = config.moves[size]
	if move then
		return move, buildings[size].name
	end
end

--- The jobs under way, soonest first, and in the order started for the same time
---@param self Headquarters
---@return Job[] jobs A list of its own, which stays as it is when jobs start and finish
function Headquarters:getJobs()
	local jobs = {}
	for _, job in ipairs(self._organisation.jobs) do
		local place = #jobs + 1
		while place > 1 and jobs[place - 1].doneAt > job.doneAt do
			place = place - 1
		end
		table.insert(jobs, place, job)
	end

	return jobs
end

--- The move under way, or the job under way for an upgrade, if there is one
---@param self Headquarters
---@param kind "upgrade"|"move"
---@param upgrade UpgradeId? Of an upgrade
---@return Job? job
---@return integer? place In the organisation's list
function Headquarters:findJob(kind, upgrade)
	for place, job in ipairs(self._organisation.jobs) do
		if job.kind == kind and job.upgrade == upgrade then
			return job, place
		end
	end
end

--- Minutes until a job is done
---@param self Headquarters
---@param job Job
---@return number
function Headquarters:getTimeLeft(job)
	return math.max(0, job.doneAt - self._hooks.now())
end

--- Why an upgrade can't be started now, or nil if it can
---@param self Headquarters
---@param id UpgradeId
---@return string?
function Headquarters:problemWith(id)
	if self:findJob("upgrade", id) then
		return "Under way"
	end
	local next = self:getNext(id)
	if not next then
		return "At the most level"
	end
	if self:getLevel(id) >= self:getBuilding() then
		return "At the most for this building"
	end
	return self:_problemStarting(next.cost)
end

--- Why the agency can't move now, or nil if it can
---@param self Headquarters
---@return string?
function Headquarters:problemWithMove()
	if self:findJob("move") then
		return "Under way"
	end
	local move = self:getNextMove()
	if not move then
		return "In the biggest building"
	end
	if self:getUpgradeLevels() < move.levels then
		return "Not enough upgrade levels"
	end

	return self:_problemStarting(move.cost)
end

--- Why a cost can't be paid, or nil if it can
---@param self Headquarters
---@param cost integer
---@return string?
function Headquarters:_problemStarting(cost)
	if self._organisation.money < cost then
		return "Not enough money"
	end
end

--- Pays for a job and starts the work on it
---@param self Headquarters
---@param kind "upgrade"|"move"
---@param level integer What it takes the upgrade or the building to
---@param cost integer
---@param hours integer
---@param upgrade UpgradeId?
function Headquarters:_start(kind, level, cost, hours, upgrade)
	local doneAt = self._hooks.now() + hours * MINUTES_PER_HOUR
	self._organisation.money = self._organisation.money - cost
	local job = { kind = kind, upgrade = upgrade, level = level, doneAt = doneAt }
	table.insert(self._organisation.jobs, job)
	self._hooks.finishAt(job)
	Log.info("Job started", { kind = kind, upgrade = upgrade, level = level, doneAt = doneAt,
		money = self._organisation.money })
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
	self:_start("upgrade", self:getLevel(id) + 1, next.cost, next.hours, id)
	return true
end

--- Pays for the move to the next building and starts it
---@param self Headquarters
---@return boolean started
function Headquarters:move()
	local problem = self:problemWithMove()
	if problem then
		Log.debug("Move refused", { problem = problem })
		return false
	end

	local move = self:getNextMove() --[[@as Move]]
	self:_start("move", self:getBuilding() + 1, move.cost, move.hours)
	return true
end

--- Moves up a building at once, for nothing and however few the upgrades, for testing. With no
--- bigger one it does nothing.
---@param self Headquarters
function Headquarters:moveUpNow()
	if self:getNextMove() then
		self._organisation.building = self:getBuilding() + 1
		Log.info("Moved up", { building = self._organisation.building })
	end
end

--- Does what a job under way was for
---@param self Headquarters
---@param which JobKey
---@return Job? finished Nil with no such job
function Headquarters:finishJob(which)
	local job, place = self:findJob(which.kind, which.upgrade)
	if not job then
		return nil
	end

	finishers[job.kind](self._organisation, job)
	table.remove(self._organisation.jobs, place)
	Log.info("Job done", { kind = job.kind, upgrade = job.upgrade, level = job.level })
	return job
end

return Headquarters
