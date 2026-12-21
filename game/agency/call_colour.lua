--- How a call's dot is coloured by the share of its time that is left: yellow when new, through
--- orange to red when about to expire
---@class CallColour
local CallColour = {}

--- From the end of the time to the start, as a share left
---@type { left: number, colour: Colour }[]
local STOPS = {
	{ left = 0, colour = { 0.9, 0.1, 0.1 } },
	{ left = 0.5, colour = { 1, 0.55, 0.1 } },
	{ left = 1, colour = { 1, 0.9, 0.2 } },
}

---@param call Call
---@param now number Minutes
---@return number left From 0 to 1
function CallColour.shareLeft(call, now)
	local lasts = call.expiresAt - call.arrivedAt
	if lasts <= 0 then
		return 0
	end

	return math.max(0, math.min(1, (call.expiresAt - now) / lasts))
end

---@param left number From 0 to 1, how much of its time a call has left
---@return Colour
function CallColour.forShare(left)
	left = math.max(0, math.min(1, left))
	for index = 2, #STOPS do
		local upper = STOPS[index]
		if left <= upper.left then
			local lower = STOPS[index - 1]
			local mix = (left - lower.left) / (upper.left - lower.left)
			return {
				lower.colour[1] + (upper.colour[1] - lower.colour[1]) * mix,
				lower.colour[2] + (upper.colour[2] - lower.colour[2]) * mix,
				lower.colour[3] + (upper.colour[3] - lower.colour[3]) * mix,
			}
		end
	end

	return STOPS[#STOPS].colour
end

return CallColour
