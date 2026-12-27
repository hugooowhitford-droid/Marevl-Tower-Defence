# Brick Heroes TD (Roblox)

The Roblox version of Brick Heroes Tower Defence.

## Play it in Roblox Studio
1. Download `BrickHeroesTD.rbxlx` from this folder.
2. Double-click it (or in Studio: **File > Open from File**).
3. Press **Play**. The map builds itself when the game starts, so the editor looks empty until you press Play.

## Saving
Saving uses Roblox DataStores. In Studio it only works after you publish the game once and turn on
**Game Settings > Security > Enable Studio Access to API Services**. Without it, progress lasts for the session only.

## How it plays
- Lobby: walk to the **Hero Portal** (west) to summon, the **Hall of Heroes** (north) to see every hero and manage your team, and the green **Play pad** (east) to start a battle. Friends standing on the pad join the same battle.
- Battle: pick a hero from the bar at the bottom, tap the grass to place them, tap your hero to upgrade or sell. Survive 20 waves.

## Editing the code
The scripts live in `src/` and are built into the place file with [Rojo](https://rojo.space):
`rojo build default.project.json -o BrickHeroesTD.rbxlx`

- `src/shared/Config.luau`: heroes, rarities, enemies, waves, prices
- `src/shared/Rig.luau`: how heroes and enemies look
- `src/server/World.luau`: the lobby and battle map
- `src/server/Match.luau`: battle rules
- `src/server/Main.server.luau`: summoning, teams, players
- `src/client/Main.client.luau`: menus, hero bar, placing heroes, effects
