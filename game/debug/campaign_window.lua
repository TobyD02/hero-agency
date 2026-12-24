local class = require("core.class")

local SMALL_MONEY, LARGE_MONEY = 100, 1000
--- How far a press moves Hope or Chaos
local STANDING_STEP = 10

--- The debug window that puts the campaign into a state worth testing. It changes the campaign only,
--- never a mission in play.
---@class CampaignWindow
---@field _getCampaign fun(): Campaign Asked each time, as a new campaign replaces the old one
---@field _onChange fun() Called after each change, to save it
local CampaignWindow = class()

---@param getCampaign fun(): Campaign
---@param onChange fun()
---@return CampaignWindow
function CampaignWindow.new(getCampaign, onChange)
	local self = setmetatable({ _getCampaign = getCampaign, _onChange = onChange }, CampaignWindow)
	return self --[[@as CampaignWindow]]
end

--- How many of the team are too hurt to go on a mission
---@param self CampaignWindow
---@return integer
function CampaignWindow:getInjuredCount()
	local campaign = self._getCampaign()
	return #campaign:getPlayerPeople() - #campaign:getFitPeople()
end

---@param self CampaignWindow
---@param amount integer
function CampaignWindow:addMoney(amount)
	self._getCampaign():getStandings():addMoney(amount)
	self._onChange()
end

---@param self CampaignWindow
function CampaignWindow:recoverEveryone()
	self._getCampaign():getRoster():recoverEveryone()
	self._onChange()
end

---@param self CampaignWindow
---@param amount integer
function CampaignWindow:changeHope(amount)
	self._getCampaign():getStandings():shift(amount, 0)
	self._onChange()
end

---@param self CampaignWindow
---@param amount integer
function CampaignWindow:changeChaos(amount)
	self._getCampaign():getStandings():shift(0, amount)
	self._onChange()
end

---@param self CampaignWindow
function CampaignWindow:addHero()
	self._getCampaign():getRoster():addFreeHero()
	self._onChange()
end

---@param self CampaignWindow
function CampaignWindow:finishJobs()
	self._getCampaign():finishJobsNow()
	self._onChange()
end

---@param self CampaignWindow
function CampaignWindow:moveUp()
	self._getCampaign():moveUpNow()
	self._onChange()
end

--- Adds the window's contents
---@param gui OverlayGui
function CampaignWindow:draw(gui)
	local standings = self._getCampaign():getStandings()
	gui.Text(string.format("Money: %d", standings:getMoney()))
	gui.Text(string.format("Hope: %d    Chaos: %d", standings:getHope(), standings:getChaos()))
	gui.Text(string.format("Injured: %d of %d", self:getInjuredCount(), #self._getCampaign():getPlayerPeople()))

	if gui.Button("Money +" .. SMALL_MONEY) then
		self:addMoney(SMALL_MONEY)
	end
	gui.SameLine()
	if gui.Button("Money +" .. LARGE_MONEY) then
		self:addMoney(LARGE_MONEY)
	end
	if gui.Button("Hope +" .. STANDING_STEP) then
		self:changeHope(STANDING_STEP)
	end
	gui.SameLine()
	if gui.Button("Hope -" .. STANDING_STEP) then
		self:changeHope(-STANDING_STEP)
	end
	if gui.Button("Chaos +" .. STANDING_STEP) then
		self:changeChaos(STANDING_STEP)
	end
	gui.SameLine()
	if gui.Button("Chaos -" .. STANDING_STEP) then
		self:changeChaos(-STANDING_STEP)
	end
	if gui.Button("Recover everyone") then
		self:recoverEveryone()
	end
	gui.SameLine()
	if gui.Button("Add a free hero") then
		self:addHero()
	end

	if gui.Button("Finish all jobs") then
		self:finishJobs()
	end
	gui.SameLine()
	if gui.Button("Move up a building") then
		self:moveUp()
	end

	gui.Text("During a mission these change the campaign, not the incident.")
end

return CampaignWindow
