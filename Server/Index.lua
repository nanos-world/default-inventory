Package.Require("Layouts.lua")

DefaultInventory = {
	-- Current Layout
	layout = DEFAULT_LAYOUT,

	-- List of items per Character
	inventories = {},

	-- Data of each item in an inventory
	items_data = {},
}

-- Exposes DefaultInventory to other packages
Package.Export("DefaultInventory", DefaultInventory)

-- Checks if the item is in the Character's inventory
---@param character Character
---@param item Weapon|Melee|Grenade
---@return boolean
function DefaultInventory.HasItem(character, item)
	local item_data = DefaultInventory.items_data[item]
	return item_data ~= nil and item_data.character == character
end

local function IsHolstered(item)
	local item_data = DefaultInventory.items_data[item]
	return item_data ~= nil and item_data.is_holstered
end

-- Sends all the items to the player, separated by group
local function SendInventory(player)
	if (not player) then return end

	local groups = {}
	for index, group in ipairs(DefaultInventory.layout) do
		groups[index] = { label = group.label, items = {} }
	end

	local character = player:GetControlledCharacter()
	if (character) then
		for _, item in ipairs(DefaultInventory.GetItems(character)) do
			table.insert(groups[GetItemGroup(DefaultInventory.layout, item)].items, item)
		end
	end

	Events.CallRemote("InventoryUpdate", player, Reliability.Reliable, groups)
end

-- Restores a holstered item
local function UnholsterItem(item)
	if (not IsHolstered(item)) then return end

	local item_data = DefaultInventory.items_data[item]
	item_data.is_holstered = false

	item:SetPickable(true)
	item:SetCollision(item_data.collision)
	item:SetVisibility(true)

	for _, entity in ipairs(item_data.hidden_entities) do
		if (entity:IsValid()) then entity:SetVisibility(true) end
	end
end

local function RemoveItem(item)
	local item_data = DefaultInventory.items_data[item]
	if (not item_data) then return end

	DefaultInventory.items_data[item] = nil

	-- If the Character was destroyed, there is nothing to update
	local items = DefaultInventory.inventories[item_data.character]
	if (not items) then return end

	for index, other_item in ipairs(items) do
		if (other_item == item) then
			table.remove(items, index)
			break
		end
	end

	SendInventory(item_data.character:GetPlayer())
end

local function AddItem(character, item)
	if (DefaultInventory.HasItem(character, item)) then return end

	-- Removes from the previous Character
	UnholsterItem(item)
	RemoveItem(item)

	DefaultInventory.items_data[item] = { character = character, is_holstered = false }

	DefaultInventory.inventories[character] = DefaultInventory.inventories[character] or {}
	table.insert(DefaultInventory.inventories[character], item)

	SendInventory(character:GetPlayer())
end

-- Hides all entities attached to the item (e.g. the Tool Gun text)
local function HideAttachedEntities(item)
	local hidden_entities = {}

	for _, entity in pairs(item:GetAttachedEntities(true)) do
		if (entity:IsVisible()) then
			entity:SetVisibility(false)
			table.insert(hidden_entities, entity)
		end
	end

	return hidden_entities
end

local function HolsterItem(character, item)
	if (IsHolstered(item)) then return end

	-- Note: attaching a held item triggers Drop, which ignores holstered items
	local item_data = DefaultInventory.items_data[item]
	item_data.is_holstered = true

	if (not item:AttachTo(character, AttachmentRule.SnapToTarget, "", { lifespan_when_detached = 0 })) then
		RemoveItem(item)
		return
	end

	-- Stores the data to restore it later
	item_data.collision = item:GetCollision()
	item_data.hidden_entities = HideAttachedEntities(item)

	item:SetVisibility(false)
	item:SetCollision(CollisionType.NoCollision)
	item:SetPickable(false)
end

-- Changes the groups of all players
---@param layout table		List of groups, each one as { label, tab?, categories?, class? }
function DefaultInventory.SetLayout(layout)
	DefaultInventory.layout = layout

	for _, player in pairs(Player.GetPairs()) do
		SendInventory(player)
	end
end

-- Holsters the held item
---@param character Character
function DefaultInventory.Holster(character)
	local held_item = character:GetPicked()
	if (held_item) then HolsterItem(character, held_item) end
end

-- Equips an item from the inventory
---@param character Character
---@param item Weapon|Melee|Grenade
---@return boolean		If the item was equipped
function DefaultInventory.Equip(character, item)
	if (not DefaultInventory.HasItem(character, item) or character:IsDead()) then return false end
	if (character:GetPicked() == item) then return true end

	DefaultInventory.Holster(character)
	UnholsterItem(item)
	character:PickUp(item)

	return character:GetPicked() == item
end

-- Adds an item to the inventory
---@param character Character
---@param item Weapon|Melee|Grenade
---@param options? table		{ equip = true } to equip it
---@return boolean				If the item was added
function DefaultInventory.Give(character, item, options)
	if (character:IsDead()) then return false end

	-- If someone else is holding it, ignores it
	local handler = item:GetHandler()
	if (handler and handler ~= character) then return false end

	-- Moves the item to the Character's dimension
	item:SetDimension(character:GetDimension())

	AddItem(character, item)

	if (options and options.equip) then return DefaultInventory.Equip(character, item) end

	if (character:GetPicked() ~= item) then HolsterItem(character, item) end

	return DefaultInventory.HasItem(character, item)
end

-- Removes an item from the inventory and drops it
---@param character Character
---@param item Weapon|Melee|Grenade
function DefaultInventory.Remove(character, item)
	if (not DefaultInventory.HasItem(character, item)) then return end

	-- If it's being held, just drops it (Drop event will remove it)
	if (character:GetPicked() == item) then
		character:Drop()
		return
	end

	UnholsterItem(item)
	RemoveItem(item)
	item:Detach()
end

-- Gets all items, in pick up order
---@param character Character
---@return table
function DefaultInventory.GetItems(character)
	return { table.unpack(DefaultInventory.inventories[character] or {}) }
end

-- Moves all items to another Character, keeping the held one equipped
---@param character Character
---@param new_character Character
function DefaultInventory.Transfer(character, new_character)
	-- Note: not all Characters have GetPicked
	local held_item = character.GetPicked and character:GetPicked()

	for _, item in ipairs(DefaultInventory.GetItems(character)) do
		DefaultInventory.Remove(character, item)

		-- If the new one can't have items, leaves them on the ground
		if (new_character:IsA(Character)) then
			DefaultInventory.Give(new_character, item, { equip = item == held_item })
		end
	end
end

local function OnCharacterInteract(character, object)
	-- Prevents picking up holstered items
	if (IsHolstered(object)) then return false end
end

local function OnCharacterDrop(character, item, triggered_by_player, is_picking_up)
	if (IsHolstered(item)) then return end

	-- If dropped to pick up another item, holsters it
	if (is_picking_up) then
		HolsterItem(character, item)
	else
		RemoveItem(item)
	end
end

-- Called by Client to equip an item, or to holster the held one if nil
local function OnInventoryEquip(player, item)
	local character = player:GetControlledCharacter()
	if (not character or not character:IsA(Character)) then return end
	if (character:GetVehicle() or character:IsInRagdollMode()) then return end

	if (item) then
		DefaultInventory.Equip(character, item)
	else
		DefaultInventory.Holster(character)
	end
end

Character.Subscribe("Interact", OnCharacterInteract)
Character.Subscribe("Drop", OnCharacterDrop)

-- Adds any picked up item to the inventory
Character.Subscribe("PickUp", function(character, item)
	UnholsterItem(item)
	AddItem(character, item)
end)

-- Destroys the remaining items (the held one was already dropped)
Character.Subscribe("Death", function(character)
	for _, item in ipairs(DefaultInventory.GetItems(character)) do
		item:Destroy()
	end
end)

-- Clears the Character data
Character.Subscribe("Destroy", function(character)
	DefaultInventory.inventories[character] = nil
end)

Weapon.Subscribe("Destroy", RemoveItem)
Melee.Subscribe("Destroy", RemoveItem)
Grenade.Subscribe("Destroy", RemoveItem)

Player.Subscribe("Possess", SendInventory)
Player.Subscribe("Ready", SendInventory)

Events.SubscribeRemote("InventoryEquip", OnInventoryEquip)

-- Adds the items already being held
Package.Subscribe("Load", function()
	for _, character in pairs(Character.GetPairs()) do
		local held_item = character:GetPicked()
		if (held_item) then AddItem(character, held_item) end
	end
end)

-- Drops all holstered items
Package.Subscribe("Unload", function()
	for item in pairs(DefaultInventory.items_data) do
		if (IsHolstered(item)) then
			UnholsterItem(item)
			item:Detach()
		end
	end
end)

-- Integration with other packages
Package.Require("Sandbox.lua")
