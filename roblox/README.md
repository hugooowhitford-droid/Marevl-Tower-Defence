# Brick Heroes TD (Roblox)

A full rebuild of the web game as a Roblox game. It uses the web game's 92 heroes, rarities, evolutions,
9 chapters, enemies and bosses. Every character is an original 3D model built from parts, with its own rig and
animations. Nothing is taken from Marvel or from the Roblox avatar catalog.

## Play it in Roblox Studio
1. Download `BrickHeroesTD.rbxlx` from this folder.
2. Double-click it (or in Studio: **File > Open from File**).
3. Press **Play**. The plaza, heroes and maps are built by scripts when the game runs, so the editor looks
   almost empty until you press Play.

If you use Rojo, `rojo serve` in this folder syncs `src/` into Studio (see `default.project.json`).

## What's in the game
- **Hero Plaza (lobby):** walk up to the Summon Portal, the Hero Hall, the Battle Gate, the Daily Reward chest
  or the Quest Board and press **E**. Every menu is also on the left-hand side of the screen.
- **Battles:** 9 chapters (Sunny Meadows to Dreamscape), each with its own map, weather, lighting and boss.
  Each chapter has three modes:
  - **Story.** Beat every wave and the boss.
  - **Nightmare.** Much tougher; unlocks when you beat the chapter.
  - **Endless.** A boss every 10 waves. Leaving banks the waves you survived.
- **Parties:** up to 4 players. Host a party, and friends join it from the Battle menu.
- **Heroes:** your collection with live 3D models and pages of filters. Each hero shows stats, passive,
  Ultimate and evolution challenge. You can set your team of 6, spend Hero Dust on stars and evolve heroes.
- **Summon:** the Hero banner (gems), the LIMITED Web-Verse banner (Web Tokens) and Mythic Tickets. The screen
  shows odds and a pity counter, and summons have a reveal animation.
- **Daily rewards** (7-day loop), **daily quests**, **achievements**, **codes**, **settings**, **profile**.

### Battle controls
| | Computer | Phone / tablet |
|---|---|---|
| Place a hero | click a hero card (or 1-6), then a green tile. Shift keeps placing | tap a card, then a tile |
| Select a hero | click it | tap it |
| Move the camera | WASD / arrow keys, Q/E to turn, mouse wheel to zoom, right-drag to tilt | drag, pinch |
| Ultimate / sell | F / X (or the buttons on the panel) | panel buttons |

The upgrade panel has the three upgrade paths, the target mode (First, Last, Strongest, Closest), Sell and the
Ultimate (it unlocks after 2 upgrades).

## Codes
`BRICKHEROES`, `GLOOMBUSTER`, `RELEASE99` (each works once per player). Add more in
`src/ReplicatedStorage/Modules/Config.luau` under `Config.CODES`.

## Saving
Progress saves to a Roblox DataStore. It saves after anything important, every minute when something has
changed, when you leave and when the server shuts down. The chip at the top left shows Saved, Saving or
"Not saving!". Saves are locked to one server at a time, so two servers can never overwrite each other.

**To make saving work in Studio:**
1. Publish the game once (**File > Publish to Roblox**).
2. Open **Home > Game Settings > Security**.
3. Turn on **Enable Studio Access to API Services**.

## Things only you can add
- **Music and better sound effects.** Roblox ships only a handful of built-in sounds, so the game uses those
  for now and plays no music. To add your own, find audio in the Creator Store (Toolbox > Audio). Paste its ID
  into `src/ReplicatedStorage/Modules/SoundConfig.luau`, e.g. `id = "rbxassetid://1234567890"`. The music
  slots are `music_lobby`, `music_battle` and `music_boss`.
- **Game passes / Robux items.** None are set up, because they need IDs from your Creator Dashboard. Make the
  pass there first; then the purchase code can be added.
- **Custom meshes (optional).** Characters are built from Roblox parts. If you make Blender meshes later, they
  can replace parts in `HeroBuilder.luau` / `CreatureBuilder.luau`.

## Project layout
```
src/
  ReplicatedStorage/
    Modules/        Config (rules), Stats (hero maths), MapPath (grid and road), Color, SoundConfig
    CharacterData/  Heroes (92 heroes from the web game), Rules (rarities, paths, evolutions), Looks
    EnemyData/      Enemies, Chapters (waves, bosses, story text)
    Assets/         HeroBuilder, CreatureBuilder, Animator, MapBuilder, LobbyBuilder
    Effects/        VFX (projectiles, beams, lightning, explosions, magic circles, damage numbers)
    Remotes         (in default.project.json) Request, Profile, Match, Lobby, Notify, Tick
  ServerScriptService/
    GameManager.server.luau   entry point, request router, rate limits, players
    Managers/                 DataManager, EconomyManager, SummonManager, LobbyManager,
                              Match, WaveManager, CombatManager, UnitManager
  StarterPlayerScripts/
    Main.client.luau          entry point, title screen, prompts
    ClientControllers/        UIKit, Menus, HeroesUI, SummonUI, MatchController, MatchHUD, SoundController
StarterGui: MainUI, SummoningUI, InventoryUI, UpgradeUI, HUD
Workspace:  Maps, ActiveEnemies, PlacedUnits, Effects
```

## How it works
- **The server decides everything.** It simulates every battle as data: enemy movement, hero attacks,
  damage, cash, waves, bosses and rewards. Clients only ask ("place this hero here", "upgrade path 2"), and the
  server checks each request:
  - argument types and whole-number tiles;
  - that you own the hero and it's on your team;
  - that the tile is free and off the road;
  - copy limits and cash.
  Each player is limited to about 12 requests a second.
- **Clients draw everything.** Each client builds the map, the heroes and the enemies itself. Enemy positions
  come from a compact snapshot sent 10 times a second (8 bytes per enemy, unreliable), and the client
  smooths movement between snapshots. Big maps and effects cost the server nothing.
- **Several battles run on one server**, each in its own area. Players wait behind the city gate during a
  battle and return to the plaza afterwards.
- **Graphics quality** (Settings): Low, Medium or High. It changes how detailed models are, how many props and
  particles appear, and how many effects play, so phones stay smooth.

## Tested
Tested headlessly with a mock of the Roblox API:
- The server played battles in all 9 chapters, in every mode and with a two-player party, all the way to a
  win or a loss with rewards. The test also tried exploits (NaN or fractional tiles, road tiles, other
  players' heroes, unowned heroes, request floods), all refused, and checked that saves are written.
- The client ran against that server: every menu, a summon, a battle with placing, upgrading and
  Ultimates, and every battle event type, with no script errors.

The scenes were rendered to check the visuals. That is not the same as playing in Roblox, so please tell me
anything that looks or feels off in Studio.
