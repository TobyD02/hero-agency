local Constants = require("constants")
local look = require("game.config.look")
local Outline = require("core.graphics.outline")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Vec2 = require("core.math.vec2")

--- Makes the sprites of an incident's characters, those in the world outlined in their side's colour
local CharacterSprites = {
	UNIT_SCALE = 2,
	BOSS_SCALE = 3,
}

local PORTRAIT_SCALE = 3
local CIVILIAN_SPRITE = 2

---@class IncidentSprites
---@field heroes table<Unit, Sprite>
---@field portraits table<Unit, Sprite> Bigger copies for the hero panels, without outlines
---@field villains table<Unit, Sprite> Shared by all with the same look
---@field civilian Sprite Shared by all civilians

---@param incident Incident
---@param squad Squad The one the incident was made with
---@return IncidentSprites
function CharacterSprites.new(incident, squad)
	local sheet = look.characterSheet
	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. sheet.file, sheet.tileWidth, sheet.tileHeight, sheet.margin, sheet.spacing)
	local shader = Outline.compile(love.graphics.newShader)

	---@param number integer Which look on the sheet
	---@param scale number
	---@param side MinimapMarkKind? Whose colour to outline it in, if any
	---@return Sprite
	local function make(number, scale, side)
		local region = spriteSheet:getRegion(number)
		local sprite = Sprite.new(region)
		sprite:setScale(Vec2.ONE * scale)
		if side and shader then
			sprite:setOutline(Outline.new(shader, region, look.sideColours[side]))
		end
		return sprite
	end

	local heroes, portraits = {}, {}
	for index, member in ipairs(squad:getMembers()) do
		local hero = incident:getHeroes()[index]
		heroes[hero] = make(member.profile.person.look, CharacterSprites.UNIT_SCALE, "hero")
		portraits[hero] = make(member.profile.person.look, PORTRAIT_SCALE)
	end

	local villains, byLook = {}, {}
	for _, villain in ipairs(incident:getVillains()) do
		local number = (villain:getAttributes():getCharacter() --[[@as Profile]]).person.look
		if not byLook[number] then
			local scale = villain == incident:getBoss() and CharacterSprites.BOSS_SCALE or CharacterSprites.UNIT_SCALE
			byLook[number] = make(number, scale, "villain")
		end
		villains[villain] = byLook[number]
	end

	return {
		heroes = heroes,
		portraits = portraits,
		villains = villains,
		civilian = make(CIVILIAN_SPRITE, CharacterSprites.UNIT_SCALE, "civilian"),
	}
end

return CharacterSprites
