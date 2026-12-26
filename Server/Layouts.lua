-- Default groups, each one is a number key (Half-Life / Garry's Mod style)
DEFAULT_LAYOUT = {
	{ label = "melee",		categories = { "melees" },									class = Melee },
	{ label = "pistols",	categories = { "pistols" } },
	{ label = "smgs",		categories = { "smgs" } },
	{ label = "rifles",		categories = { "rifles", "sniper-rifles", "vintage" } },
	{ label = "shotguns",	categories = { "shotguns" } },
	{ label = "grenades",	categories = { "grenades" },								class = Grenade },
	{ label = "special",	categories = { "special" },									class = Weapon },
	{ label = "tools",		tab = "tools" },
}

-- Gets the group of an item, by tab, category or parent class
---@param layout table
---@param item Weapon|Melee|Grenade
---@return integer
function GetItemGroup(layout, item)
	local class = item:GetClass()

	for index, group in ipairs(layout) do
		if (group.tab and group.tab == class.tab) then return index end
	end

	for index, group in ipairs(layout) do
		for _, category in ipairs(group.categories or {}) do
			if (category == class.category) then return index end
		end
	end

	for index, group in ipairs(layout) do
		if (group.class and item:IsA(group.class)) then return index end
	end

	return #layout
end
