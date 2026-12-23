local Cast = require("game.incident.cast")
local class = require("core.class")
local Log = require("core.log")
local Parts = require("game.incident.parts")
local UnitSetup = require("game.incident.unit_setup")

--- The rules of one incident, made of parts that each do one job. It sets them up, passes orders
--- and questions on to them and runs them as time passes. It draws nothing.
---@class Incident
---@field _layout Layout
---@field _squad Squad
---@field _heroes Unit[]
---@field _villains Unit[] Including the boss
---@field _boss Unit? Only the boss incident has one
---@field _civilians Civilian[] Only rescues have any
---@field _picker Picker
---@field _visibility Visibility
---@field _selection Selection
---@field _orders Orders
---@field _turns Turns
---@field _objective Objective
---@field _clock Clock
---@field _effects Effects
---@field _combatEvents CombatEvent[] Those not yet taken
local Incident = class()

--- The squad's members take the starting tiles in order. Those that are down stay down.
--- A rescue has the layout's civilians and a time limit. The boss incident has the boss as well as
--- the layout's villains, and it is the only villain that stays at its post.
---@param layout Layout Must have a hero starting tile for each member of the squad
---@param squad Squad Must have a member who is still up
---@param stopType MissionStopType
---@param rescueTime number? Seconds a rescue lasts. A rescue must have it.
---@param random (fun(m: integer?): number)? Used in place of math.random
---@param villainRandom RandomInteger? What the villains are generated with, in place of math.random
---@return Incident
function Incident.new(layout, squad, stopType, rescueTime, random, villainRandom)
	local cast = Cast.new(layout, squad, stopType, villainRandom or math.random)
	local heroes, villains, boss, civilians = cast.heroes, cast.villains, cast.boss, cast.civilians
	local timeLimit = stopType == "rescue" and assert(rescueTime, "rescue has no time limit") or nil

	local parts = Parts.new(layout, cast, timeLimit, random)

	local self = setmetatable({
		_layout = layout,
		_squad = squad,
		_heroes = heroes,
		_villains = villains,
		_boss = boss,
		_civilians = civilians,
		_picker = parts.picker,
		_visibility = parts.visibility,
		_selection = parts.selection,
		_orders = parts.orders,
		_turns = parts.turns,
		_objective = parts.objective,
		_clock = parts.clock,
		_effects = parts.effects,
		_combatEvents = {},
	}, Incident)
	for _, team in ipairs(cast.teams) do
		parts.patrol:settle(team)
	end
	if boss then
		parts.patrol:settle({ boss }, true)
	end
	Log.info("Incident started", { type = stopType, villains = #villains, civilians = #civilians })
	parts.selection:selectFirstStanding()

	return self --[[@as Incident]]
end

--- Writes back what carries into later incidents: each hero's health and Focus to the squad, and how they
--- are set up to the person, which lasts beyond the mission
---@param self Incident
function Incident:storeHeroes()
	for index, member in ipairs(self._squad:getMembers()) do
		member.health = self._heroes[index]:getHealth()
		member.focus = self._heroes[index]:getEnergy():getPool("focus"):get()
		member.profile.person.setup = UnitSetup.of(self._heroes[index])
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

--- Whether a unit is having to go for someone who taunted it
---@param self Incident
---@param unit Unit
---@return boolean
function Incident:isTaunted(unit)
	return self._effects.taunts:getTaunter(unit) ~= nil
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
	return self._objective:getTimeLeft()
end

---@param self Incident
---@return Unit[]
function Incident:getSelected()
	return self._selection:get()
end

--- The middle of the area the selected heroes are spread over, in tiles
---@param self Incident
---@return Vec2? centre Nil with none selected
function Incident:getSelectedCentre()
	return self._selection:getCentre()
end

--- Whether any hero sees a tile now
---@param self Incident
---@param x number Whole, as is y
---@param y number
---@return boolean
function Incident:isInSight(x, y)
	return self._visibility:isInSight(x, y)
end

--- Whether any hero has ever seen a tile, so that it stays shown
---@param self Incident
---@param x number Whole, as is y
---@param y number
---@return boolean
function Incident:isDiscovered(x, y)
	return self._visibility:isDiscovered(x, y)
end

--- Whether the player is shown a unit: a hero, or one a hero sees
---@param self Incident
---@param unit Unit
---@return boolean
function Incident:isShown(unit)
	return self._visibility:isShown(unit)
end

--- Whether a civilian has been seen, and so stays shown
---@param self Incident
---@param civilian Civilian
---@return boolean
function Incident:hasFound(civilian)
	return self._visibility:hasFound(civilian)
end

--- The hero still up covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:heroAt(x, y)
	return self._picker:heroAt(x, y)
end

--- The villain still up and in sight covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:villainAt(x, y)
	return self._picker:villainAt(x, y)
end

--- The civilian still waiting, once seen, who covers a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Civilian?
function Incident:civilianAt(x, y)
	return self._picker:civilianAt(x, y)
end

---@param self Incident
---@param hero Unit
function Incident:select(hero)
	self._selection:select(hero)
end

---@param self Incident
function Incident:clearSelection()
	self._selection:clear()
end

--- Selects every hero still up, or none if they are all selected already
---@param self Incident
function Incident:toggleSelectAll()
	self._selection:toggleAll()
end

--- Adds a hero who is still up to the selection, or takes them out of it
---@param self Incident
---@param hero Unit
function Incident:toggleSelected(hero)
	self._selection:toggle(hero)
end

--- Selects the heroes still up inside a box, given in tiles by two opposite corners. A box with
--- none in it leaves the selection as it was.
---@param self Incident
---@param x number
---@param y number
---@param otherX number
---@param otherY number
function Incident:selectWithin(x, y, otherX, otherY)
	self._selection:selectWithin(x, y, otherX, otherY)
end

--- Orders the selected heroes to a tile and, when there are several, the free tiles around it.
--- Refused if the tile is undiscovered, a wall or one another unit in sight is bound for.
---@param self Incident
---@param tile Vec2
---@return boolean ordered Whether any hero was sent
function Incident:orderMove(tile)
	return self._orders:move(tile)
end

---@param self Incident
---@param hero Unit
---@return boolean
function Incident:isSelected(hero)
	return self._selection:contains(hero)
end

--- Sets the priority of one of a hero's actions, selected or not
---@param self Incident
---@param hero Unit
---@param action ActionId
---@param priority integer? Nil to turn it off
function Incident:setActionPriority(hero, action, priority)
	self._orders:setActionPriority(hero, action, priority)
end

---@param self Incident
---@param hero Unit
---@param reaction Reaction What they are to do when attacked
function Incident:setReaction(hero, reaction)
	self._orders:setReaction(hero, reaction)
end

--- What a unit under attack is doing about it, if anything
---@param self Incident
---@param unit Unit
---@return "flee"|"fight"?
function Incident:getResponse(unit)
	return self._effects.threats:getResponse(unit)
end

--- Changes which ability a hero uses for its job
---@param self Incident
---@param hero Unit
---@param id AbilityId
function Incident:chooseAbility(hero, id)
	self._orders:chooseAbility(hero, id)
end

--- Orders the selected heroes to attack a villain
---@param self Incident
---@param villain Unit
function Incident:orderAttack(villain)
	self._orders:attack(villain)
end

--- Orders the selected heroes to save a civilian
---@param self Incident
---@param civilian Civilian
function Incident:orderSave(civilian)
	self._orders:save(civilian)
end

--- How many were saved in a decided rescue. There is nothing for other incidents, or once the
--- squad is down.
---@param self Incident
---@return integer? saved
---@return integer? total
function Incident:getRescueResult()
	return self._objective:getRescueResult()
end

--- What has happened so far, for scoring
---@param self Incident
---@return IncidentEvent[]
function Incident:getEvents()
	return self._objective:getEvents()
end

--- Lost once every hero is down. A rescue is otherwise decided when everyone is saved or time runs
--- out, by the share saved; any other incident is won once every villain is down. Once decided,
--- nothing more happens.
---@param self Incident
---@return IncidentOutcome? outcome Nil while undecided
function Incident:getOutcome()
	return self._objective:getOutcome()
end

--- What units have done to each other since this was last asked, oldest first
---@param self Incident
---@return CombatEvent[]
function Incident:takeCombatEvents()
	local events = self._combatEvents
	self._combatEvents = {}
	return events
end

---@param self Incident
function Incident:togglePause()
	self._clock:togglePause()
end

--- Stops time while the player looks something over, until releaseTime
---@param self Incident
function Incident:holdTime()
	self._clock:hold()
end

--- Lets time go on again, if holdTime was what stopped it
---@param self Incident
function Incident:releaseTime()
	self._clock:release()
end

---@param self Incident
function Incident:toggleSlow()
	self._clock:toggleSlow()
end

---@param self Incident
---@return boolean
function Incident:isPaused()
	return self._clock:isPaused()
end

---@param self Incident
---@return boolean
function Incident:isSlowed()
	return self._clock:isSlowed()
end

--- How fast time passes compared with real time. Everything in an incident goes by this.
---@param self Incident
---@return number
function Incident:getTimeScale()
	return self._clock:getTimeScale()
end

---@param self Incident
---@param dt number Real seconds
function Incident:update(dt)
	self:_advance(dt)
	self._objective:logOutcome()
end

---@param self Incident
---@param dt number Real seconds
function Incident:_advance(dt)
	local scaled = dt * self:getTimeScale()
	if scaled == 0 or self:getOutcome() or not self._objective:passTime(scaled) then
		return
	end

	self._turns:take(scaled, self._combatEvents)
	self._effects:update(scaled)
	self._turns:look(scaled, self._combatEvents)
	self._orders:giveWay(self._heroes, self._villains)
	self._selection:dropDowned()
end

return Incident
