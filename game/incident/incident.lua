local Behaviour = require("game.incident.behaviour")
local characters = require("game.config.characters")
local Civilian = require("game.incident.civilian")
local class = require("core.class")
local Clock = require("game.incident.clock")
local Healing = require("game.incident.healing")
local Log = require("core.log")
local Navigator = require("game.incident.navigator")
local Objective = require("game.incident.objective")
local Occupancy = require("game.incident.occupancy")
local Orders = require("game.incident.orders")
local Patrol = require("game.incident.patrol")
local Picker = require("game.incident.picker")
local Selection = require("game.incident.selection")
local Unit = require("game.incident.unit")
local Visibility = require("game.incident.visibility")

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
---@field _behaviour Behaviour
---@field _objective Objective
---@field _clock Clock
local Incident = class()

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
		heroes[index] = Unit.new(starts[index], member.profile, member.health, member.profile.person.firstName)
	end

	local civilians, timeLimit = {}, nil
	if stopType == "rescue" then
		for index, tile in ipairs(layout:getCivilianStarts()) do
			civilians[index] = Civilian.new(tile, "civilian " .. index)
		end
		assert(#civilians > 0, "rescue layout has no civilians")
		timeLimit = assert(rescueTime, "rescue has no time limit")
	end

	local villainStarts, boss = layout:getVillainStarts(), nil
	if stopType == "boss" then
		local bossStart = assert(layout:getBossStart(), "boss layout has no boss starting tile")
		boss = Unit.new(bossStart, characters.boss, nil, "boss")
	end
	local villains = unitsAt(villainStarts, characters.villain, "villain")
	table.insert(villains, boss)

	local visibility = Visibility.new(layout)
	local selection = Selection.new(heroes)
	local occupancy = Occupancy.new(heroes, villains, civilians)
	local navigator = Navigator.new(layout, occupancy)
	local patrol = Patrol.new(layout, occupancy, random or math.random)

	local self = setmetatable({
		_layout = layout,
		_squad = squad,
		_heroes = heroes,
		_villains = villains,
		_boss = boss,
		_civilians = civilians,
		_picker = Picker.new(heroes, villains, civilians, visibility),
		_visibility = visibility,
		_selection = selection,
		_orders = Orders.new(layout, occupancy, selection),
		_behaviour = Behaviour.new(navigator, visibility, Healing.new(navigator), patrol, random or math.random),
		_objective = Objective.new(heroes, villains, civilians, timeLimit),
		_clock = Clock.new(),
	}, Incident)
	for _, villain in ipairs(villains) do
		if villain ~= boss then
			patrol:settle(villain)
		end
	end
	Log.info("Incident started", { type = stopType, villains = #villains, civilians = #civilians })
	visibility:reveal(heroes)
	selection:selectFirstStanding()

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

--- Whether a hero has entered the room that a point given in tiles is in. Whoever is in any other
--- room is not shown, does nothing and cannot be picked out.
---@param self Incident
---@param x number
---@param y number
---@return boolean
function Incident:isRevealed(x, y)
	return self._visibility:isRevealed(x, y)
end

--- Whether the room at a point given in tiles can be walked into from a revealed one but has not
--- been entered, so only its walls and floor are shown
---@param self Incident
---@param x number
---@param y number
---@return boolean
function Incident:isGlimpsed(x, y)
	return self._visibility:isGlimpsed(x, y)
end

--- The hero still up covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:heroAt(x, y)
	return self._picker:heroAt(x, y)
end

--- The villain still up and in a revealed room covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:villainAt(x, y)
	return self._picker:villainAt(x, y)
end

--- The civilian still waiting, in a revealed room, who covers a point given in tiles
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

--- How many of the selected heroes are doing each action. Actions none are doing are left out.
---@param self Incident
---@return table<UnitAction, integer>
function Incident:countSelectedActions()
	return self._selection:countActions()
end

--- The actions that at least one of the selected heroes can do
---@param self Incident
---@return table<UnitAction, boolean>
function Incident:availableSelectedActions()
	return self._selection:availableActions()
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
--- Refused if the tile is a wall or another unit is bound for it.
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

--- Sets what the selected heroes do until told otherwise
---@param self Incident
---@param action UnitAction
function Incident:setAction(action)
	self._orders:setAction(action)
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
--- out, by the share saved; any other incident is won once every villain is down.
---@param self Incident
---@return IncidentOutcome? outcome Nil while undecided
function Incident:getOutcome()
	return self._objective:getOutcome()
end

---@param self Incident
function Incident:togglePause()
	self._clock:togglePause()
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
	if scaled == 0 or not self._objective:passTime(scaled) then
		return
	end

	for _, hero in ipairs(self._heroes) do
		self._behaviour:act(hero, self._heroes, self._villains, scaled)
	end
	for _, villain in ipairs(self._villains) do
		if self:isRevealed(villain:getPosition():xy()) then
			self._behaviour:act(villain, self._villains, self._heroes, scaled)
		end
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, unit in ipairs(units) do
			if unit:isAlive() then
				unit:update(scaled)
			end
		end
	end

	self._visibility:reveal(self._heroes)
	self._selection:dropDowned()
end

return Incident
