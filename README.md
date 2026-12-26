# Default Inventory

A Half-Life / Garry's Mod style inventory. Everything you pick up is kept, separated in groups, and you switch between the items with the number keys or the mouse wheel.

It works with any Weapon, Melee or Grenade. When loaded together with [Sandbox](https://nanos-world.com/store/packages/sandbox), what you get from the Spawn Menu goes to the inventory too.


## Controls

| Key | Action |
|---|---|
| `1` to `8` | Selects the first item of a group, press it again for the next one |
| Mouse wheel | Selects the item below or above |
| Left click | Equips the selected item |
| `0` | Puts the held item away |

If you don't click, the selection closes after 1.5 seconds. Each player can rebind the keys in the game settings.


## How it works

- Picking up an item from the ground puts the one in your hands away, instead of dropping it
- Dropping an item removes it from the inventory
- Getting from the Spawn Menu a weapon you already have replaces the old one
- When you die, the item in your hands drops and all the others are destroyed


## Installation

Add it to the `packages_requirements` of your game-mode or package `Package.toml`:

```toml
packages_requirements = [
    "default-inventory",
]
```


## Usage

The package exports the `DefaultInventory` table, with different functions on each side.

### Server

| Function | Description |
|---|---|
| `DefaultInventory.Give(character, item, options?)` | Adds an item, `{ equip = true }` to hold it right away. Returns `false` if it couldn't |
| `DefaultInventory.Equip(character, item)` | Holds an item from the inventory. Returns `false` if it couldn't |
| `DefaultInventory.Holster(character)` | Puts the held item away |
| `DefaultInventory.Remove(character, item)` | Removes an item and drops it on the ground |
| `DefaultInventory.HasItem(character, item)` | Returns `true` if the item is in the inventory |
| `DefaultInventory.GetItems(character)` | Returns the list of items, in the order they were picked up |
| `DefaultInventory.Transfer(character, new_character)` | Moves all items to another Character, keeping the held one equipped |
| `DefaultInventory.SetLayout(layout)` | Changes the groups of all players, see [Changing the groups](#changing-the-groups) |

### Client

| Function | Description |
|---|---|
| `DefaultInventory.SelectGroup(group_index)` | Selects the first item of a group, or the next one |
| `DefaultInventory.SelectNext(direction)` | Selects the item below (`1`) or above (`-1`) |
| `DefaultInventory.Holster()` | Puts the held item away |
| `DefaultInventory.GetGroups()` | Returns the list of groups, each one as `{ label, items }` |


## Examples

Give two weapons from [Default Weapons](https://nanos-world.com/store/packages/default-weapons), holding the first one:

```lua
-- Server side
local character = player:GetControlledCharacter()

DefaultInventory.Give(character, AK47(Vector(), Rotator()), { equip = true })
DefaultInventory.Give(character, Glock(Vector(), Rotator()))
```

Clear the inventory of a player (e.g. at the end of a round):

```lua
-- Server side
for _, item in ipairs(DefaultInventory.GetItems(character)) do
	item:Destroy()
end
```


## Choosing the group of your weapons

Each number key is a group: melee, pistols, smgs, rifles, shotguns, grenades, special and tools. They are defined in `Server/Layouts.lua`.

The group comes from the `tab` or the `category` of the class, the same ones used by the Sandbox Spawn Menu. If none of them match, Melees go to melee, Grenades to grenades and Weapons to special:

```lua
GoldenDeagle = DesertEagle.Inherit("GoldenDeagle", {
	name = "Golden Deagle",
	category = "pistols",
})
```

The `name` and the `image` of the class are what shows up on the screen.


## Changing the groups

Use `DefaultInventory.SetLayout` with your own list of groups. The position in the list is the number key, up to 8:

```lua
-- Server side
Package.Subscribe("Load", function()
	DefaultInventory.SetLayout({
		{ label = "primary",	categories = { "rifles", "sniper-rifles", "smgs", "shotguns" } },
		{ label = "secondary",	categories = { "pistols" } },
		{ label = "melee",		class = Melee },
		{ label = "grenades",	class = Grenade },
		{ label = "others",		class = Weapon },
	})
end)
```

Each group has at least one of these, checked in this order for all groups:

| Field | Description |
|---|---|
| `tab` | Spawn Menu tab of the class (e.g. `"tools"`) |
| `categories` | List of categories of the class |
| `class` | `Weapon`, `Melee` or `Grenade` |

An item that doesn't match any group goes to the last one. A group can hold any number of items.

Reloading `default-inventory` brings the original groups back, so call it again if you do.
