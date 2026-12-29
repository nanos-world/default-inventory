Inventory in the style of Half-Life and Garry's Mod. You keep all the weapons you pick up, and each number key is a group (melee, pistols, smgs, rifles, shotguns, grenades, special and tools).

Works with any Weapon, Melee or Grenade. If you are using https://nanos-world.com/store/packages/sandbox, the Spawn Menu weapons and tools go to the inventory too.

## Controls

- `1` to `8`: selects a group, press again for the next weapon
- Mouse wheel: next / previous weapon
- Left click: equips the selected weapon
- `0`: puts the weapon away

You can rebind the keys in the game settings.

## How to use

Add it to your `Package.toml`:

```toml
packages_requirements = [
    "default-inventory",
]
```

To give a weapon by script (this one is from https://nanos-world.com/store/packages/default-weapons):

```lua
-- Server side
DefaultInventory.Give(character, AK47(Vector(), Rotator()), { equip = true })
```

You can also change the groups with `DefaultInventory.SetLayout`. Check the README for all the functions.
