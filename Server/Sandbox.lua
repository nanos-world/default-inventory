-- Functions used by the Sandbox
local SandboxInventory = {
	HasItem = DefaultInventory.HasItem,
	Transfer = DefaultInventory.Transfer,
}

-- Original Sandbox.Inventory
local original_inventory = nil

-- Gives an item from the Spawn Menu, replacing the same one
function SandboxInventory.Give(character, item)
	for _, other_item in ipairs(DefaultInventory.GetItems(character)) do
		if (other_item:GetClass() == item:GetClass()) then other_item:Destroy() end
	end

	DefaultInventory.Give(character, item, { equip = true })
end

-- Overrides the Sandbox inventory with this one
local function OverrideSandboxInventory()
	if (not Sandbox or Sandbox.Inventory == SandboxInventory) then return end

	original_inventory = Sandbox.Inventory
	Sandbox.Inventory = SandboxInventory
end

Package.Subscribe("Load", OverrideSandboxInventory)

-- Overrides it again if Sandbox is reloaded
Server.Subscribe("PackageLoad", function(package_name)
	if (package_name == "sandbox") then OverrideSandboxInventory() end
end)

-- Restores the Sandbox inventory
Package.Subscribe("Unload", function()
	if (Sandbox and Sandbox.Inventory == SandboxInventory) then Sandbox.Inventory = original_inventory end
end)
