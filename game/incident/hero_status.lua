--- What is written in words about what a hero is up to
local HeroStatus = {}

--- What an action is called in a hero's panel. One with an ability is followed by its name.
---@type table<ActionId, string>
local DOING = { revive = "Reviving", heal = "Healing", support = "Taunting", block = "Blocking", attack = "Attacking", save = "Saving", explore = "Exploring" }
--- What a hero is doing, written in their panel
---@param hero Unit
---@param response "flee"|"fight"? What they are doing about being attacked
---@return string
function HeroStatus.describeMode(hero, response)
	if not hero:isAlive() then
		return "Down"
	end
	if response and hero:isAuto() then
		return response == "flee" and "Fleeing" or "Fighting back"
	end

	local doing = hero:getDoing()
	local order = hero:getInstructions():getCurrent()
	if not doing then
		if order then
			return order.kind == "move" and "Moving" or "On an order"
		end
		return "Waiting"
	end
	if doing == "treat" and order then
		local friend = order.friend --[[@as Unit]]
		return "Treating " .. (friend == hero and "self" or friend:getName())
	end
	local sought = hero:getChase():getSought()
	if doing == "attack" and sought then
		return "Looking for " .. sought:getName()
	end

	local active = hero:getLoadout():getAbility(doing)
	if not active then
		return DOING[doing]
	end

	local verb = active.kind == "buff" and "Buffing" or DOING[doing]
	local slot = (doing == "revive" or doing == "heal") and "heal" or doing --[[@as AbilitySlot]]
	local usable = hero:getEnergy():getUsable(slot)
	-- Out of Focus, another ability is doing the job
	if usable and usable ~= active then
		return verb .. ": " .. usable.name .. " (no Focus)"
	end
	return verb .. ": " .. active.name
end

--- What is said of a sneaking hero
---@param hero Unit
---@return string? text Nil unless they are sneaking
---@return boolean? noticed Whether an enemy has noticed them
function HeroStatus.describeCover(hero)
	if not hero:isAlive() or not hero:getAttributes():isSneaking() then
		return
	end

	local noticed = hero:getCover():isNoticed()
	return noticed and "Sneaking: noticed" or "Sneaking: hidden", noticed
end

--- Said of a hero set to heal who no longer can, as Focus does not come back during a mission
---@param hero Unit
---@return string? text Nil if they can, never could or are not to
function HeroStatus.describeLack(hero)
	local ability = hero:getLoadout():getActive("heal")
	if not hero:isAlive() or not hero:getTactics():lists("heal") or not ability or ability.strength <= 0 then
		return
	end

	local usable = hero:getEnergy():getUsable("heal")
	local short = ability.resource == "focus" and not hero:getEnergy():getPool("focus"):has(ability.cost)
	if short and (not usable or usable.strength <= 0) then
		return "No Focus to heal"
	end
end

return HeroStatus
