local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local GameTime = require("game.agency.game_time")
local Headquarters = require("game.campaign.headquarters")

--- The strip along the top of the agency screen: the time, the speed buttons and what has just happened
---@class ClockBar
---@field _bounds Rect
---@field _startHour number
---@field _speeds number[] What the buttons set, with 0 first
---@field _buttons Button[] One for each speed
---@field _boxes Rect[] Where each button is
local ClockBar = class()

local BUTTON_WIDTH = 64
local GAP = 8
local PADDING = 8
local TIME_WIDTH = 150

--- Size of the symbols on the buttons
local ICON_HEIGHT = 14
local ICON_WIDTH = 10
local ICON_GAP = 2
local BAR_WIDTH = 4

--- Draws a symbol in the middle of a button: two bars for pause, and for each speed a play
--- triangle more than the one before it (play, fast, faster)
---@param box Rect
---@param triangles integer How many triangles, or 0 for the pause bars
local function drawIcon(box, triangles)
	local x, y, width, height = box:getValues()
	local top = y + (height - ICON_HEIGHT) / 2
	love.graphics.setColor(look.textColour)

	if triangles == 0 then
		local left = x + (width - (BAR_WIDTH * 2 + ICON_GAP * 2)) / 2
		love.graphics.rectangle("fill", left, top, BAR_WIDTH, ICON_HEIGHT)
		love.graphics.rectangle("fill", left + BAR_WIDTH + ICON_GAP * 2, top, BAR_WIDTH, ICON_HEIGHT)
		return
	end

	local left = x + (width - (ICON_WIDTH * triangles + ICON_GAP * (triangles - 1))) / 2
	for index = 0, triangles - 1 do
		local at = left + index * (ICON_WIDTH + ICON_GAP)
		love.graphics.polygon("fill", at, top, at, top + ICON_HEIGHT, at + ICON_WIDTH, top + ICON_HEIGHT / 2)
	end
end

---@param bounds Rect
---@param speeds number[] The speeds to choose from, besides paused
---@param startHour number The hour of the day the clock starts at
---@return ClockBar
function ClockBar.new(bounds, speeds, startHour)
	local all = { 0 }
	for _, speed in ipairs(speeds) do
		table.insert(all, speed)
	end

	local self = setmetatable({ _bounds = bounds, _startHour = startHour, _speeds = all, _buttons = {}, _boxes = {} }, ClockBar)
	self:setBounds(bounds)
	return self --[[@as ClockBar]]
end

---@param self ClockBar
---@param bounds Rect
function ClockBar:setBounds(bounds)
	self._bounds = bounds
	local x, y, _, height = bounds:getValues()
	self._buttons, self._boxes = {}, {}
	local left = x + PADDING + TIME_WIDTH
	for index = 1, #self._speeds do
		local box = Rect.new(left + (index - 1) * (BUTTON_WIDTH + GAP), y + PADDING / 2, BUTTON_WIDTH, height - PADDING)
		self._boxes[index] = box
		self._buttons[index] = Button.new(box, "", look.buttonColours)
	end
end

--- The speed whose button is at a point, if one is
---@param self ClockBar
---@param x number
---@param y number
---@return number? speed
function ClockBar:speedAt(x, y)
	for index, button in ipairs(self._buttons) do
		if button:contains(x, y) then
			return self._speeds[index]
		end
	end
end

--- What the player is told of the last event
---@param notice AgencyNotice
---@return string
local function wordsFor(notice)
	if notice.kind == "call_arrives" then
		return notice.count > 1 and notice.count .. " new calls have come in" or "A new call has come in"
	end
	if notice.kind == "call_returns" then
		return "A call has come back, worse"
	end
	if notice.kind == "wages_due" then
		return "Wages paid: " .. notice.amount
	end
	if notice.kind == "job_done" then
		return "Work done: " .. Headquarters.jobName(notice.job)
	end
	if notice.kind == "newcomer_arrives" then
		return "Someone new is for hire"
	end
	return "A call has expired"
end

---@param self ClockBar
---@param agency Agency
---@param mouseX number In the UI's coordinates
---@param mouseY number
function ClockBar:draw(agency, mouseX, mouseY)
	local x, y, width, height = self._bounds:getValues()
	love.graphics.setColor(look.buttonColours.fill)
	love.graphics.rectangle("fill", x, y, width, height)

	local textY = y + (height - love.graphics.getFont():getHeight()) / 2
	love.graphics.setColor(look.textColour)
	love.graphics.print(GameTime.clock(agency:getTime(), self._startHour), x + PADDING, textY)

	for index, button in ipairs(self._buttons) do
		local active = self._speeds[index] == agency:getSpeed()
		button:draw(active or button:contains(mouseX, mouseY))
		-- The pause symbol is for 0, and the others have as many triangles as their place in the list
		drawIcon(self._boxes[index], index - 1)
	end

	local notice = agency:getNotice()
	if notice then
		local noticeLeft = x + PADDING + TIME_WIDTH + #self._buttons * (BUTTON_WIDTH + GAP) + PADDING
		love.graphics.setColor(look.highlightColour)
		love.graphics.print(wordsFor(notice), noticeLeft, textY)
	end
end

return ClockBar
