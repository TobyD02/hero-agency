local characters = require("game.config.characters")
local Civilian = require("game.incident.civilian")
local class = require("core.class")
local config = require("game.config.incident")
local Log = require("core.log")
local Pathfinding = require("core.math.pathfinding")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

--- The rules of one incident: who is where, orders, fighting and the passing of time. It draws
--- nothing.
---@class Incident
---@field _layout Layout
---@field _squad Squad
---@field _heroes Unit[]
---@field _villains Unit[] Including the boss
---@field _boss Unit? Only the boss incident has one
---@field _civilians Civilian[] Only rescues have any
---@field _timeLeft number? Seconds left, in a rescue
---@field _revealed table<integer, boolean> The rooms a hero has entered
---@field _glimpsed table<integer, boolean> The rooms next to one of those, entered or not
---@field _selected Unit[] The heroes that orders go to
---@field _paused boolean
---@field _slowed boolean
---@field _decided boolean Whether the outcome has been logged
---@field _random fun(m: integer?): number Like math.random, for where and when villains patrol
local Incident = class()

--- Far enough to hit any of the eight neighbouring tiles
local REACH = 1.5

---@param tiles Vec2[]
---@param character Character
---@param kind string Numbered to name each unit
---@return Unit[]
local function unitsAt(tiles, character, kind)
	local units = {}
	for index, tile in ipairs(tiles) do
		table.insert(units, Unit.new(tile, character, nil, kind .. " " .. index))
	end
	return units
end

---@param units Unit[]
---@return string[]
local function namesOf(units)
	local names = {}
	for index, unit in ipairs(units) do
		names[index] = unit:getName()
	end
	return names
end

---@param units Unit[]
---@param x number
---@param y number
---@return Unit? unit The living one covering the point
local function unitAt(units, x, y)
	for _, unit in ipairs(units) do
		local unitX, unitY = unit:getPosition():xy()
		if unit:isAlive() and math.abs(x - unitX) <= 0.5 and math.abs(y - unitY) <= 0.5 then
			return unit
		end
	end
end

---@param units Unit[]
---@return boolean
local function anyAlive(units)
	for _, unit in ipairs(units) do
		if unit:isAlive() then
			return true
		end
	end

	return false
end

--- The squad's members take the starting tiles in order. Those that are down stay down.
--- A rescue has the layout's civilians and a time limit. The boss incident has the boss as well as
--- the layout's villains, and it is the only villain that does not patrol its room.
---@param layout Layout Must have a hero starting tile for each member of the squad
---@param squad Squad Must have a member who is still up
---@param stopType MissionStopType
---@param rescueTime number? Seconds a rescue lasts. A rescue must have it.
---@param random (fun(m: integer?): number)? Used in place of math.random
---@return Incident
function Incident.new(layout, squad, stopType, rescueTime, random)
	local starts = layout:getStarts()
	local members = squad:getMembers()
	assert(#members <= #starts, "layout has too few hero starting tiles")

	local heroes = {}
	for index, member in ipairs(members) do
		heroes[index] = Unit.new(starts[index], characters.hero, member.health, "hero " .. index)
	end

	local civilians, timeLeft = {}, nil
	if stopType == "rescue" then
		for index, tile in ipairs(layout:getCivilianStarts()) do
			civilians[index] = Civilian.new(tile, "civilian " .. index)
		end
		assert(#civilians > 0, "rescue layout has no civilians")
		timeLeft = assert(rescueTime, "rescue has no time limit")
	end

	local villainStarts, boss = layout:getVillainStarts(), nil
	if stopType == "boss" then
		local bossStart = assert(layout:getBossStart(), "boss layout has no boss starting tile")
		boss = Unit.new(bossStart, characters.boss, nil, "boss")
	end
	local villains = unitsAt(villainStarts, characters.villain, "villain")
	table.insert(villains, boss)

	local self = setmetatable({
		_layout = layout,
		_squad = squad,
		_heroes = heroes,
		_villains = villains,
		_boss = boss,
		_civilians = civilians,
		_timeLeft = timeLeft,
		_revealed = {},
		_glimpsed = {},
		_selected = {},
		_paused = false,
		_slowed = false,
		_decided = false,
		_random = random or math.random,
	}, Incident)
	for _, villain in ipairs(villains) do
		if villain ~= boss then
			local x, y = villain:getPosition():xy()
			villain:setHome(assert(layout:getRoom(x, y)), self:_restTime())
		end
	end
	Log.info("Incident started", { type = stopType, villains = #villains, civilians = #civilians })
	self:_revealRooms()
	self:_selectFirstStanding()

	return self --[[@as Incident]]
end

--- Writes the heroes' health back to the squad, to carry into the next incident
---@param self Incident
function Incident:storeHealth()
	for index, member in ipairs(self._squad:getMembers()) do
		member.health = self._heroes[index]:getHealth()
	end
end

---@param self Incident
---@return Layout
function Incident:getLayout()
	return self._layout
end

--- Including those that are down
---@param self Incident
---@return Unit[]
function Incident:getHeroes()
	return self._heroes
end

--- Including those that are down
---@param self Incident
---@return Unit[]
function Incident:getVillains()
	return self._villains
end

---@param self Incident
---@return Unit?
function Incident:getBoss()
	return self._boss
end

--- Including those already saved
---@param self Incident
---@return Civilian[]
function Incident:getCivilians()
	return self._civilians
end

--- Seconds left in a rescue, nil for other incidents
---@param self Incident
---@return number?
function Incident:getTimeLeft()
	return self._timeLeft
end

---@param self Incident
---@return Unit[]
function Incident:getSelected()
	return self._selected
end

--- The middle of the area the selected heroes are spread over, in tiles
---@param self Incident
---@return Vec2? centre Nil with none selected
function Incident:getSelectedCentre()
	local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
	for _, hero in ipairs(self._selected) do
		local x, y = hero:getPosition():xy()
		left, top = math.min(left, x), math.min(top, y)
		right, bottom = math.max(right, x), math.max(bottom, y)
	end

	if #self._selected > 0 then
		return Vec2.new((left + right) / 2, (top + bottom) / 2)
	end
end

--- Whether a hero has entered the room that a point given in tiles is in. Whoever is in any other
--- room is not shown, does nothing and cannot be picked out.
---@param self Incident
---@param x number
---@param y number
---@return boolean
function Incident:isRevealed(x, y)
	local room = self._layout:getRoom(math.floor(x + 0.5), math.floor(y + 0.5))
	return room ~= nil and self._revealed[room] == true
end

--- Whether the room at a point given in tiles can be walked into from a revealed one but has not
--- been entered, so only its walls and floor are shown
---@param self Incident
---@param x number
---@param y number
---@return boolean
function Incident:isGlimpsed(x, y)
	local room = self._layout:getRoom(math.floor(x + 0.5), math.floor(y + 0.5))
	return room ~= nil and self._glimpsed[room] == true and not self._revealed[room]
end

--- Reveals the rooms the heroes are in
---@param self Incident
function Incident:_revealRooms()
	for _, hero in ipairs(self._heroes) do
		local x, y = hero:getPosition():xy()
		local room = self._layout:getRoom(math.floor(x + 0.5), math.floor(y + 0.5))

		if room and not self._revealed[room] then
			self._revealed[room] = true
			for neighbour in pairs(self._layout:getNeighbours(room)) do
				self._glimpsed[neighbour] = true
			end
			Log.debug("Room revealed", { room = room, by = hero:getName() })
		end
	end
end

--- The hero still up covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:heroAt(x, y)
	return unitAt(self._heroes, x, y)
end

--- The villain still up and in a revealed room covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:villainAt(x, y)
	local villain = unitAt(self._villains, x, y)
	if villain and self:isRevealed(villain:getPosition():xy()) then
		return villain
	end
end

--- The civilian still waiting, in a revealed room, who covers a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Civilian?
function Incident:civilianAt(x, y)
	for _, civilian in ipairs(self._civilians) do
		local civilianX, civilianY = civilian:getPosition():xy()
		local covers = math.abs(x - civilianX) <= 0.5 and math.abs(y - civilianY) <= 0.5
		if covers and not civilian:isSaved() and self:isRevealed(civilianX, civilianY) then
			return civilian
		end
	end
end

---@param self Incident
---@param hero Unit
function Incident:select(hero)
	self._selected = { hero }
	self:_logSelection()
end

---@param self Incident
function Incident:_logSelection()
	Log.debug("Selection", namesOf(self._selected))
end

---@param self Incident
function Incident:clearSelection()
	self._selected = {}
	self:_logSelection()
end

--- Selects every hero still up, or none if they are all selected already
---@param self Incident
function Incident:toggleSelectAll()
	local standing = {}
	for _, hero in ipairs(self._heroes) do
		if hero:isAlive() then
			table.insert(standing, hero)
		end
	end

	-- Only heroes still up are ever selected, so the same number means the same heroes
	if #self._selected == #standing then
		self:clearSelection()
		return
	end

	self._selected = standing
	self:_logSelection()
end

--- How many of the selected heroes are doing each action. Actions none are doing are left out.
---@param self Incident
---@return table<UnitAction, integer>
function Incident:countSelectedActions()
	local counts = {}
	for _, hero in ipairs(self._selected) do
		if hero:isAlive() then
			local action = hero:getAction()
			counts[action] = (counts[action] or 0) + 1
		end
	end

	return counts
end

--- Adds a hero who is still up to the selection, or takes them out of it
---@param self Incident
---@param hero Unit
function Incident:toggleSelected(hero)
	for index, selected in ipairs(self._selected) do
		if selected == hero then
			table.remove(self._selected, index)
			self:_logSelection()
			return
		end
	end

	if hero:isAlive() then
		table.insert(self._selected, hero)
		self:_logSelection()
	end
end

--- Selects the heroes still up inside a box, given in tiles by two opposite corners. A box with
--- none in it leaves the selection as it was.
---@param self Incident
---@param x number
---@param y number
---@param otherX number
---@param otherY number
function Incident:selectWithin(x, y, otherX, otherY)
	local found = {}

	for _, hero in ipairs(self._heroes) do
		local heroX, heroY = hero:getPosition():xy()
		local inside = heroX >= math.min(x, otherX)
			and heroX <= math.max(x, otherX)
			and heroY >= math.min(y, otherY)
			and heroY <= math.max(y, otherY)

		if hero:isAlive() and inside then
			table.insert(found, hero)
		end
	end

	if #found > 0 then
		self._selected = found
		self:_logSelection()
	end
end

--- Whether a civilian still waiting is on the tile
---@param self Incident
---@param tile Vec2
---@return boolean
function Incident:_hasCivilianOn(tile)
	for _, civilian in ipairs(self._civilians) do
		if not civilian:isSaved() and civilian:getPosition() == tile then
			return true
		end
	end

	return false
end

--- Whether a unit that is not selected is on its way to the tile, or standing on it
---@param self Incident
---@param tile Vec2
---@return boolean
function Incident:_isTaken(tile)
	if self:_hasCivilianOn(tile) then
		return true
	end

	local selected = {}
	for _, hero in ipairs(self._selected) do
		selected[hero] = true
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, unit in ipairs(units) do
			if not selected[unit] and unit:isAlive() and unit:getDestination() == tile then
				return true
			end
		end
	end

	return false
end

--- Up to `count` free tiles, the nearest to `tile` by walking first, starting with itself
---@param self Incident
---@param tile Vec2
---@param count integer
---@return Vec2[]
function Incident:_freeTilesAround(tile, count)
	local free = {}
	local queue = { tile }
	local seen = {}
	local next = 1

	while queue[next] and #free < count do
		local current = queue[next] --[[@as Vec2]]
		local x, y = current:xy()
		next = next + 1

		if not self:_isTaken(current) then
			table.insert(free, current)
		end

		for _, step in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
			local stepX, stepY = x + step[1], y + step[2]
			local key = stepX .. "," .. stepY

			if not seen[key] and self._layout:isWalkable(stepX, stepY) and Vec2.new(stepX, stepY) ~= tile then
				seen[key] = true
				table.insert(queue, Vec2.new(stepX, stepY))
			end
		end
	end

	return free
end

--- Orders the selected heroes to a tile and, when there are several, the free tiles around it.
--- Refused if the tile is a wall or another unit is bound for it.
---@param self Incident
---@param tile Vec2
---@return boolean ordered Whether any hero was sent
function Incident:orderMove(tile)
	local x, y = tile:xy()
	if not self._layout:isWalkable(x, y) or self:_isTaken(tile) then
		Log.debug("Move refused", { x = x, y = y })
		return false
	end

	---@param walkX number
	---@param walkY number
	---@return boolean
	local function isWalkable(walkX, walkY)
		return self._layout:isWalkable(walkX, walkY)
	end

	local waiting = {}
	for _, hero in ipairs(self._selected) do
		if hero:isAlive() then
			table.insert(waiting, hero)
		end
	end

	local ordered = false

	-- Each tile goes to whichever hero is closest to it, so they cross each other less
	for _, destination in ipairs(self:_freeTilesAround(tile, #waiting)) do
		local destinationX, destinationY = destination:xy()
		local best, bestDistance = nil, math.huge

		for index, hero in ipairs(waiting) do
			local heroX, heroY = hero:getPosition():xy()
			local distance = (destinationX - heroX) ^ 2 + (destinationY - heroY) ^ 2
			if distance < bestDistance then
				best, bestDistance = index, distance
			end
		end

		local hero = table.remove(waiting, best) --[[@as Unit]]
		local path = Pathfinding.find(hero:getNextTile(), destination, isWalkable)

		if path then
			hero:orderMove(path)
			ordered = true
			Log.debug("Move ordered", { unit = hero:getName(), x = destinationX, y = destinationY })
		end
	end

	return ordered
end

---@param self Incident
---@param hero Unit
---@return boolean
function Incident:isSelected(hero)
	for _, selected in ipairs(self._selected) do
		if selected == hero then
			return true
		end
	end

	return false
end

--- Sets what the selected heroes do until told otherwise
---@param self Incident
---@param action UnitAction
function Incident:setAction(action)
	for _, hero in ipairs(self._selected) do
		if hero:isAlive() then
			hero:setAction(action)
			Log.debug("Action set", { unit = hero:getName(), action = action })
		end
	end
end

--- Orders the selected heroes to attack a villain
---@param self Incident
---@param villain Unit
function Incident:orderAttack(villain)
	if not villain:isAlive() then
		return
	end

	for _, hero in ipairs(self._selected) do
		if hero:isAlive() then
			hero:orderAttack(villain)
			Log.debug("Attack ordered", { unit = hero:getName(), target = villain:getName() })
		end
	end
end

--- Orders the selected heroes to save a civilian
---@param self Incident
---@param civilian Civilian
function Incident:orderSave(civilian)
	if civilian:isSaved() then
		return
	end

	for _, hero in ipairs(self._selected) do
		if hero:isAlive() then
			hero:orderSave(civilian)
			Log.debug("Save ordered", { unit = hero:getName(), civilian = civilian:getName() })
		end
	end
end

--- Whether the two are close enough to hit each other, with no wall corner in the way
---@param self Incident
---@param unit Unit
---@param target Unit|Civilian
---@return boolean
function Incident:_inReach(unit, target)
	local x, y = unit:getPosition():xy()
	local targetX, targetY = target:getPosition():xy()
	local dx, dy = targetX - x, targetY - y

	return dx * dx + dy * dy <= REACH * REACH
		and self._layout:isWalkable(math.floor(x + 0.5), math.floor(targetY + 0.5))
		and self._layout:isWalkable(math.floor(targetX + 0.5), math.floor(y + 0.5))
end

--- How far it is to walk from one unit to another, ignoring units in the way
---@param self Incident
---@param unit Unit
---@param other Unit
---@param limit number
---@return number? distance Nil if there is no way there within the limit
function Incident:_walkingDistance(unit, other, limit)
	local x, y = unit:getNextTile():xy()
	local otherX, otherY = other:getNextTile():xy()

	-- The straight line check saves searching for paths that could not be short enough
	if (otherX - x) ^ 2 + (otherY - y) ^ 2 > limit * limit then
		return
	end

	local path = Pathfinding.find(unit:getNextTile(), other:getNextTile(), function(tileX, tileY)
		return self._layout:isWalkable(tileX, tileY)
	end)
	if not path then
		return
	end

	local length = 0
	for _, tile in ipairs(path) do
		local tileX, tileY = tile:xy()
		length = length + math.sqrt((tileX - x) ^ 2 + (tileY - y) ^ 2)
		x, y = tileX, tileY
	end

	if length <= limit then
		return length
	end
end

--- The enemy with the shortest walk to it, if any is within sight and in a revealed room
---@param self Incident
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Incident:_nearestInSight(unit, enemies)
	local best, bestLength = nil, unit:getSight()

	for _, enemy in ipairs(enemies) do
		local seen = enemy:isAlive() and self:isRevealed(enemy:getPosition():xy())
		local length = seen and self:_walkingDistance(unit, enemy, bestLength)
		if length then
			best, bestLength = enemy, length
		end
	end

	return best
end

--- The most damaged friend within sight, itself included, or the nearest of those equally
--- damaged. The one already being seen to is kept unless another is much worse off.
---@param self Incident
---@param healer Unit
---@param friends Unit[]
---@return Unit?
function Incident:_choosePatient(healer, friends)
	local current = healer:getPatient()
	local best, bestMissing, bestLength = nil, 0, math.huge
	local currentMissing

	for _, friend in ipairs(friends) do
		local missing = friend:getMaxHealth() - friend:getHealth()

		if friend:isAlive() and missing > 0 then
			local length = self:_walkingDistance(healer, friend, healer:getSight())

			if length then
				if friend == current then
					currentMissing = missing
				end
				if missing > bestMissing or (missing == bestMissing and length < bestLength) then
					best, bestMissing, bestLength = friend, missing, length
				end
			end
		end
	end

	if currentMissing and bestMissing - currentMissing < config.healerSwitchMargin then
		return current
	end

	return best
end

--- The nearest friend who is not healing, however far, for a healer with nobody to see to
---@param self Incident
---@param healer Unit
---@param friends Unit[]
---@return Unit?
function Incident:_nearestToFollow(healer, friends)
	local best, bestLength = nil, math.huge

	for _, friend in ipairs(friends) do
		if friend ~= healer and friend:isAlive() and friend:getAction() ~= "heal" then
			local length = self:_walkingDistance(healer, friend, math.huge)
			if length and length < bestLength then
				best, bestLength = friend, length
			end
		end
	end

	return best
end

--- Whether no unit other than these two is on the tile or bound for it
---@param self Incident
---@param tile Vec2
---@param unit Unit
---@param target (Unit|Civilian)?
---@return boolean
function Incident:_isFree(tile, unit, target)
	-- The civilian being saved is the goal, so their tile stays open to the search
	if not (target and tile == target:getNextTile()) and self:_hasCivilianOn(tile) then
		return false
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, other in ipairs(units) do
			if other ~= unit and other ~= target and other:isAlive() then
				if other:getNextTile() == tile or other:getDestination() == tile then
					return false
				end
			end
		end
	end

	return true
end

--- Starts one step towards the target, going round other units. The unit waits if it is shut out.
---@param self Incident
---@param unit Unit
---@param target Unit|Civilian
function Incident:_stepTowards(unit, target)
	local goal = target:getNextTile()

	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self._layout:isWalkable(x, y) and self:_isFree(Vec2.new(x, y), unit, target)
	end

	local path = Pathfinding.find(unit:getNextTile(), goal, isOpen)

	if path and path[1] and path[1] ~= goal then
		unit:follow({ path[1] })
	end
end

---@param self Incident
---@return number seconds How long a patrolling villain rests this time
function Incident:_restTime()
	local spread = config.patrolLongestRest - config.patrolShortestRest
	return config.patrolShortestRest + self._random() * spread
end

--- Walks a unit with a home a step towards a random tile of it, resting on arrival. A unit that is
--- elsewhere heads back. One that is shut out rests and then picks another tile.
---@param self Incident
---@param unit Unit
---@param dt number
function Incident:_patrol(unit, dt)
	local home = unit:getHome()
	if not home or unit:waitOut(dt) then
		return
	end

	local goal = unit:getPatrolTile()
	if not goal then
		local floor = self._layout:getFloor(home)
		goal = floor[self._random(#floor)] --[[@as Vec2]]
		unit:setPatrolTile(goal)
	end

	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self._layout:isWalkable(x, y) and self:_isFree(Vec2.new(x, y), unit)
	end

	local path = goal ~= unit:getNextTile() and Pathfinding.find(unit:getNextTile(), goal, isOpen)
	local step = path and path[1]

	-- The search may end on a goal that someone else holds
	if step and self:_isFree(step, unit) then
		unit:stroll(step)
	else
		unit:rest(self:_restTime())
	end
end

--- Heals the patient if next to them, or else goes to them. With no patient, stays near a friend.
---@param self Incident
---@param healer Unit
---@param friends Unit[]
---@param dt number
function Incident:_tend(healer, friends, dt)
	local patient = self:_choosePatient(healer, friends)
	healer:setPatient(patient)
	local target = patient or self:_nearestToFollow(healer, friends)

	-- A step under way is finished before anything else
	if not target or healer:getPath()[1] then
		return
	end

	if target ~= healer and not self:_inReach(healer, target) then
		self:_stepTowards(healer, target)
	elseif patient then
		patient:heal(config.healRate * dt)
	end
end

--- Goes to the civilian, then saves them
---@param self Incident
---@param hero Unit
---@param civilian Civilian
---@param dt number
function Incident:_rescue(hero, civilian, dt)
	-- A step under way is finished before anything else
	if hero:getPath()[1] then
		return
	end

	if self:_inReach(hero, civilian) then
		civilian:save(hero, dt)
	else
		self:_stepTowards(hero, civilian)
	end
end

--- What a unit does by itself or under an attack or save order. A move order comes before both.
---@param self Incident
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
function Incident:_act(unit, friends, enemies, dt)
	if not unit:isAlive() or unit:isUnderMoveOrder() then
		return
	end

	local civilian = unit:getRescue()
	if civilian then
		self:_rescue(unit, civilian, dt)
		return
	end

	if unit:getAction() == "heal" then
		self:_tend(unit, friends, dt)
		return
	end

	local target = unit:getOrderedTarget() or self:_nearestInSight(unit, enemies)

	-- A unit that has chased someone sets off home without resting first
	if target then
		unit:rest(0)
	end

	-- A step under way is finished before anything else
	if unit:getPath()[1] then
		return
	end

	if not target then
		self:_patrol(unit, dt)
	elseif not self:_inReach(unit, target) then
		self:_stepTowards(unit, target)
	elseif unit:getAction() == "attack" then
		unit:attack(target)
	end
end

---@param self Incident
---@return integer
function Incident:_countSaved()
	local saved = 0
	for _, civilian in ipairs(self._civilians) do
		if civilian:isSaved() then
			saved = saved + 1
		end
	end

	return saved
end

--- How many were saved in a decided rescue. There is nothing for other incidents, or once the
--- squad is down.
---@param self Incident
---@return integer? saved
---@return integer? total
function Incident:getRescueResult()
	if not self._timeLeft or not self:getOutcome() or not anyAlive(self._heroes) then
		return
	end

	return self:_countSaved(), #self._civilians
end

--- What has happened so far, for scoring
---@param self Incident
---@return IncidentEvent[]
function Incident:getEvents()
	---@type IncidentEvent[]
	local events = {}

	for _, villain in ipairs(self._villains) do
		if not villain:isAlive() then
			table.insert(events, { type = "villain_defeated" })
		end
	end
	for _ = 1, self:_countSaved() do
		table.insert(events, { type = "civilian_saved" })
	end

	local saved, total = self:getRescueResult()
	if saved and total then
		table.insert(events, { type = "rescue_finished", saved = saved, total = total })
	end

	return events
end

--- Lost once every hero is down. A rescue is otherwise decided when everyone is saved or time runs
--- out, by the share saved; any other incident is won once every villain is down.
---@param self Incident
---@return IncidentOutcome? outcome Nil while undecided
function Incident:getOutcome()
	if not anyAlive(self._heroes) then
		return "lost"
	end

	if self._timeLeft then
		local saved = self:_countSaved()
		if saved < #self._civilians and self._timeLeft > 0 then
			return
		end

		return saved / #self._civilians >= config.rescuePassShare and "won" or "lost"
	end

	if not anyAlive(self._villains) then
		return "won"
	end
end

---@param self Incident
function Incident:togglePause()
	self._paused = not self._paused
	Log.debug("Pause", { on = self._paused })
end

---@param self Incident
function Incident:toggleSlow()
	self._slowed = not self._slowed
	Log.debug("Slow motion", { on = self._slowed })
end

---@param self Incident
---@return boolean
function Incident:isPaused()
	return self._paused
end

---@param self Incident
---@return boolean
function Incident:isSlowed()
	return self._slowed
end

--- How fast time passes compared with real time. Everything in an incident goes by this.
---@param self Incident
---@return number
function Incident:getTimeScale()
	if self._paused then
		return 0
	end

	return self._slowed and config.slowTimeScale or 1
end

--- Takes heroes that are down out of the selection, moving it to another if that leaves none.
--- A selection the player cleared stays empty.
---@param self Incident
function Incident:_dropDownedFromSelection()
	local count = #self._selected

	for index = #self._selected, 1, -1 do
		if not self._selected[index]:isAlive() then
			table.remove(self._selected, index)
		end
	end

	if #self._selected == count or #self._selected > 0 then
		return
	end

	self:_selectFirstStanding()
end

---@param self Incident
function Incident:_selectFirstStanding()

	for _, hero in ipairs(self._heroes) do
		if hero:isAlive() then
			self._selected = { hero }
			self:_logSelection()
			return
		end
	end
end

--- Logs the outcome the first time there is one
---@param self Incident
function Incident:_logOutcome()
	local outcome = not self._decided and self:getOutcome()
	if not outcome then
		return
	end

	self._decided = true
	local saved, total = self:getRescueResult()
	Log.info("Incident decided", { outcome = outcome, saved = saved, total = total })
end

---@param self Incident
---@param dt number Real seconds
function Incident:update(dt)
	self:_advance(dt)
	self:_logOutcome()
end

---@param self Incident
---@param dt number Real seconds
function Incident:_advance(dt)
	local scaled = dt * self:getTimeScale()
	if scaled == 0 then
		return
	end

	if self._timeLeft then
		-- Nothing more happens in a decided rescue, so nobody is saved after time is up
		if self:getOutcome() then
			return
		end

		self._timeLeft = math.max(0, self._timeLeft - scaled)
		if self._timeLeft == 0 then
			return
		end
	end

	for _, hero in ipairs(self._heroes) do
		self:_act(hero, self._heroes, self._villains, scaled)
	end
	for _, villain in ipairs(self._villains) do
		if self:isRevealed(villain:getPosition():xy()) then
			self:_act(villain, self._villains, self._heroes, scaled)
		end
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, unit in ipairs(units) do
			if unit:isAlive() then
				unit:update(scaled)
			end
		end
	end

	self:_revealRooms()
	self:_dropDownedFromSelection()
end

return Incident
