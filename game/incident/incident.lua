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
---@field _groups Groups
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
		_groups = parts.groups,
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
	parts.groups:restore(squad:getMembers())
	Log.info("Incident started", { type = stopType, villains = #villains, civilians = #civilians })
	parts.selection:selectFirstStanding()

	return self --[[@as Incident]]
end

--- Writes back what carries into later incidents: each hero's health and Focus to the squad, and how
--- they are set up, their group included, to the person, which lasts beyond the mission
---@param self Incident
function Incident:storeHeroes()
	for index, member in ipairs(self._squad:getMembers()) do
		member.health = self._heroes[index]:getHealth()
		member.focus = self._heroes[index]:getEnergy():getPool("focus"):get()
		member.profile.person.setup = self._groups:store(self._heroes[index], UnitSetup.of(self._heroes[index]))
	end
end

---@param self Incident
---@return Layout
function Incident:getLayout()
	return self._layout
end

---@param self Incident
---@return Unit[] heroes Including those that are down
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

--- What the heroes see and have discovered
---@param self Incident
---@return Visibility
function Incident:getVisibility()
	return self._visibility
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

--- The hero covering a point given in tiles, up or down, preferring one who is up
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:friendAt(x, y)
	return self._picker:friendAt(x, y)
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

--- Who is in which group and whom each is led by, which can be changed at any time
---@param self Incident
---@return Groups
function Incident:getGroups()
	return self._groups
end

--- Selects everyone still up in a group, if there is anyone
---@param self Incident
---@param number integer
function Incident:selectGroup(number)
	self._selection:selectStanding(self._groups:membersIn(number))
end

--- Orders the selected heroes to a tile and, when there are several, the free tiles around it.
--- Refused if the tile is undiscovered or a wall, or, unless queued, one another unit in sight is
--- bound for.
---@param self Incident
---@param tile Vec2
---@param add boolean? Whether to queue it rather than replace what they have, as for any order
---@return boolean ordered Whether any hero was sent
function Incident:orderMove(tile, add)
	return self._orders:move(tile, add)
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
---@param add boolean?
function Incident:orderAttack(villain, add)
	self._orders:attack(villain, add)
end

--- Orders the selected heroes to save a civilian
---@param self Incident
---@param civilian Civilian
---@param add boolean?
function Incident:orderSave(civilian, add)
	self._orders:save(civilian, add)
end

--- Orders the selected heroes to treat a friend, who may be down, or themselves
---@param self Incident
---@param friend Unit
---@param add boolean?
function Incident:orderTreat(friend, add)
	self._orders:treat(friend, add)
end

--- Turns Auto for a hero, or for the selected ones: off if any of them has it on, or else on. With
--- it off a hero does only what they are told.
---@param self Incident
---@param hero Unit?
function Incident:toggleAuto(hero)
	self._orders:toggleAuto(hero)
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

--- Pausing, slowing and holding time. Everything in an incident goes by it.
---@param self Incident
---@return Clock
function Incident:getClock()
	return self._clock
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
---@param dt number Real seconds
function Incident:update(dt)
	self:_advance(dt)
	self._objective:logOutcome()
end

---@param self Incident
---@param dt number Real seconds
function Incident:_advance(dt)
	local scaled = dt * self._clock:getTimeScale()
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
