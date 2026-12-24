--- The campaign a new game starts with
return {
	--- The player's organisation
	organisationName = "Hero Agency",
	--- Heroes it starts with
	startingHeroes = 1,
	--- The roles its first heroes can be in, so that one on their own is not hopeless: the others run
	--- when attacked, and leave fighting until last
	---@type table<RoleId, boolean>
	startingRoles = { dps = true, tank = true },
	--- Where the save is kept, and what it is called. A later game converts an older version.
	savePath = "campaign.lua",
	saveVersion = 5,
}
