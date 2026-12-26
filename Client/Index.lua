-- Time to hide the UI after the last selection (ms)
HIDE_DELAY = 1500

-- List of keys, one per group
GROUP_KEYS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight" }

DefaultInventory = {
	-- List of groups received from the server
	groups = {},

	-- Current selected item (not equipped yet)
	selected_item = nil,

	hide_timer = nil,
}

-- Exposes DefaultInventory to other packages
Package.Export("DefaultInventory", DefaultInventory)

-- Spawns Inventory UI
InventoryUI = WebUI("Inventory", "file://UI/index.html", { visibility = WidgetVisibility.VisibleNotHitTestable })

-- Gets the local Character, ignoring the ones without items (e.g. CharacterSimple)
local function GetLocalCharacter()
	local character = Client.GetLocalPlayer():GetControlledCharacter()
	return character and character:IsA(Character) and character or nil
end

local function GetHeldItem()
	local character = GetLocalCharacter()
	return character and character:GetPicked()
end

-- Gets the group and index of an item
local function FindItem(item)
	for group_index, group in ipairs(DefaultInventory.groups) do
		for item_index, other_item in ipairs(group.items) do
			if (other_item == item) then return group_index, item_index end
		end
	end
end

-- Updates the UI with all groups
local function UpdateUI()
	local ui_groups = {}

	for group_index, group in ipairs(DefaultInventory.groups) do
		local ui_items = {}

		for item_index, item in ipairs(group.items) do
			local class = item:GetClass()

			ui_items[item_index] = {
				name = class.name or class.GetName(),
				image = class.image,
				is_selected = item == DefaultInventory.selected_item,
			}
		end

		ui_groups[group_index] = ui_items
	end

	InventoryUI:CallEvent("Show", ui_groups)
end

local function ClearHideTimer()
	local hide_timer = DefaultInventory.hide_timer
	if (hide_timer and Timer.IsValid(hide_timer)) then Timer.ClearTimeout(hide_timer) end
end

local function CloseInventory()
	ClearHideTimer()

	DefaultInventory.selected_item = nil
	InventoryUI:CallEvent("Hide")
end

local function SelectItem(item)
	DefaultInventory.selected_item = item
	UpdateUI()

	-- Resets the hide timer
	ClearHideTimer()
	DefaultInventory.hide_timer = Timer.SetTimeout(CloseInventory, HIDE_DELAY)
end

local function CanSwitchItem()
	local character = GetLocalCharacter()
	if (not character or character:IsDead() or character:GetVehicle() or character:IsInRagdollMode()) then return false end

	return not Input.IsMouseEnabled()
end

-- Checks if the wheel is being used for something else (aiming, grabbing or using a Tool Gun)
local function IsMouseWheelInUse()
	local character = GetLocalCharacter()
	if (not character or character:GetGrabbedProp() or Input.IsKeyDown("LeftMouseButton")) then return true end

	-- Note: in Shooter Mode the weapon is always aiming
	if (character:GetWeaponShooterMode()) then return Input.IsBindingDown("Aim") end

	return character:GetWeaponAimMode() ~= AimMode.None
end

-- Selects the first item of a group, or the next one if already in it
---@param group_index integer
function DefaultInventory.SelectGroup(group_index)
	if (not CanSwitchItem()) then return end

	local group = DefaultInventory.groups[group_index]
	if (not group or #group.items == 0) then return end

	local current_group, current_index = FindItem(DefaultInventory.selected_item or GetHeldItem())
	if (current_group == group_index) then
		SelectItem(group.items[current_index % #group.items + 1])
	else
		SelectItem(group.items[1])
	end
end

-- Selects the next item when scrolling
---@param direction integer		1 for down, -1 for up
function DefaultInventory.SelectNext(direction)
	if (not CanSwitchItem()) then return end

	local current_item = DefaultInventory.selected_item or GetHeldItem()
	local current_index = nil
	local items = {}

	-- Joins the items of all groups, from last to first group
	for group_index = #DefaultInventory.groups, 1, -1 do
		for _, item in ipairs(DefaultInventory.groups[group_index].items) do
			table.insert(items, item)
			if (item == current_item) then current_index = #items end
		end
	end

	if (#items == 0) then return end

	-- If nothing is selected or held, starts from the first or last item
	current_index = current_index or (direction > 0 and 0 or 1)
	SelectItem(items[(current_index - 1 + direction) % #items + 1])
end

-- Holsters the held item
function DefaultInventory.Holster()
	if (not GetHeldItem() or not CanSwitchItem()) then return end

	CloseInventory()
	Events.CallRemote("InventoryEquip", Reliability.Reliable)
end

-- Gets all groups, each one as { label, items }
---@return table
function DefaultInventory.GetGroups()
	return DefaultInventory.groups
end

-- Configures Keybindings Inputs
for group_index, key in ipairs(GROUP_KEYS) do
	local binding = "InventoryGroup" .. group_index

	Input.Register(binding, key, "selects the items of the inventory group " .. group_index)
	Input.Bind(binding, InputEvent.Pressed, function() DefaultInventory.SelectGroup(group_index) end)
end

Input.Register("InventoryHolster", "Zero", "puts the held item away")
Input.Bind("InventoryHolster", InputEvent.Pressed, DefaultInventory.Holster)

Input.Subscribe("MouseScroll", function(mouse_x, mouse_y, delta)
	if (delta == 0 or IsMouseWheelInUse()) then return end

	DefaultInventory.SelectNext(delta > 0 and -1 or 1)
end)

-- Equips the selected item when clicking
Input.Subscribe("MouseDown", function(key_name)
	local selected_item = DefaultInventory.selected_item
	if (key_name ~= "LeftMouseButton" or not selected_item or not CanSwitchItem()) then return end

	if (selected_item:IsValid() and selected_item ~= GetHeldItem()) then
		Events.CallRemote("InventoryEquip", Reliability.Reliable, selected_item)
	end

	CloseInventory()
	return false
end)

Events.SubscribeRemote("InventoryUpdate", function(groups)
	DefaultInventory.groups = groups

	if (not DefaultInventory.selected_item) then return end

	-- If the selected item was removed, closes it
	if (FindItem(DefaultInventory.selected_item)) then
		UpdateUI()
	else
		CloseInventory()
	end
end)
