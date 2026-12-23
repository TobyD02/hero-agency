local class = require("core.class")
local config = require("game.config.incident")
local Log = require("core.log")

---@class NoticeRoll
---@field age number Seconds since it
---@field distance number How far apart they were, in tiles

---@class Notice What a team knows of one enemy
---@field noticed boolean
---@field unseen number Seconds since anyone had a line of sight to them
---@field rolls table<Unit, NoticeRoll> The last one each member made

--- Which of the enemies in a team's line of sight it has noticed. One who is not sneaking is noticed
--- at once. Against one who is, each member with a line of sight rolls their perception, as it
--- starts, then after a while or on coming much closer. A team that has noticed someone goes on
--- knowing them until they have been out of its sight for a few seconds.
---@class Noticing
---@field _vision Vision
---@field _visibility Visibility The team's, which is told whom it cannot make out
---@field _members Unit[]
---@field _random fun(): number
---@field _notices table<Unit, Notice>
local Noticing = class()

---@param vision Vision
---@param visibility Visibility
---@param members Unit[]
---@param random fun(): number From 0 up to 1, as math.random gives
---@return Noticing
function Noticing.new(vision, visibility, members, random)
	local self = { _vision = vision, _visibility = visibility, _members = members, _random = random, _notices = {} }
	return setmetatable(self, Noticing) --[[@as Noticing]]
end

--- The chance that one roll notices someone sneaking
---@param perception number Of the one looking
---@param stealth number Of the one sneaking
---@param distance number In tiles
---@return number chance From 0 to 1
function Noticing.chance(perception, stealth, distance)
	local notice = config.notice
	local near = notice.nearChance + (perception - stealth) * notice.chancePerPoint
	near = math.max(notice.leastChance, math.min(notice.mostChance, near))
	local closeness = (config.sightRange - distance) / (config.sightRange - notice.nearDistance)

	return near * math.max(0, math.min(1, closeness)) ^ notice.falloff
end

---@param unit Unit
---@return integer x
---@return integer y
local function tileOf(unit)
	local x, y = unit:getPosition():xy()
	return math.floor(x + 0.5), math.floor(y + 0.5)
end

--- The members still up with a line of sight to an enemy
---@param self Noticing
---@param enemy Unit
---@return Unit[]
function Noticing:_watching(enemy)
	local watching = {}
	local x, y = tileOf(enemy)
	for _, member in ipairs(self._members) do
		if member:isAlive() then
			local fromX, fromY = tileOf(member)
			if self._vision:canSee(fromX, fromY, x, y) then
				table.insert(watching, member)
			end
		end
	end

	return watching
end

---@param self Noticing
---@param enemy Unit
---@return Notice
function Noticing:_noticeOf(enemy)
	local notice = self._notices[enemy]
	if not notice then
		notice = { noticed = false, unseen = 0, rolls = {} }
		self._notices[enemy] = notice
	end

	return notice
end

--- Whether any of those watching, who are due a roll, notices a sneaking enemy
---@param self Noticing
---@param notice Notice
---@param watching Unit[]
---@param enemy Unit
---@return boolean
function Noticing:_spots(notice, watching, enemy)
	local x, y = enemy:getPosition():xy()
	for _, member in ipairs(watching) do
		local fromX, fromY = member:getPosition():xy()
		local distance = math.sqrt((x - fromX) ^ 2 + (y - fromY) ^ 2)
		local roll = notice.rolls[member]
		if not roll or roll.age >= config.notice.interval or distance <= roll.distance - config.notice.closer then
			notice.rolls[member] = { age = 0, distance = distance }
			local perception = member:getAttributes():getPerception()
			local chance = Noticing.chance(perception, enemy:getAttributes():getStealth(), distance)
			if self._random() < chance then
				Log.debug("Noticed", { unit = enemy:getName(), by = member:getName(), distance = distance })
				return true
			end
		end
	end

	return false
end

--- Passes on where things stand with an enemy
---@param self Noticing
---@param enemy Unit
---@param notice Notice
---@param watched boolean
function Noticing:_tell(enemy, notice, watched)
	enemy:getCover():set(self, watched, notice.noticed)
	self._visibility:setHidden(enemy, not notice.noticed and enemy:getAttributes():isSneaking())
end

--- Looks at each enemy again
---@param self Noticing
---@param dt number
---@param enemies Unit[]
---@return Unit[] found Those sneaking whom this has given away, having been noticed by no team
function Noticing:update(dt, enemies)
	local found = {}
	for _, enemy in ipairs(enemies) do
		local notice = self:_noticeOf(enemy)
		for _, roll in pairs(notice.rolls) do
			roll.age = roll.age + dt
		end

		local watching = self:_watching(enemy)
		if watching[1] then
			notice.unseen = 0
			local sneaking = enemy:getAttributes():isSneaking()
			if not notice.noticed and (not sneaking or self:_spots(notice, watching, enemy)) then
				if enemy:getCover():isHidden() and sneaking then
					table.insert(found, enemy)
				end
				notice.noticed = true
			end
		else
			notice.unseen = notice.unseen + dt
			if notice.unseen >= config.notice.forgetAfter then
				notice.noticed, notice.rolls = false, {}
			end
		end
		self:_tell(enemy, notice, watching[1] ~= nil)
	end

	return found
end

--- Has the team notice an enemy who has done something to draw its eye, if it has a line of sight
---@param self Noticing
---@param enemy Unit
---@return boolean found Whether this gave away one who was hidden
function Noticing:giveAway(enemy)
	if not self:_watching(enemy)[1] then
		return false
	end

	local found = enemy:getCover():isHidden()
	local notice = self:_noticeOf(enemy)
	notice.noticed, notice.unseen = true, 0
	self:_tell(enemy, notice, true)

	return found
end

return Noticing
