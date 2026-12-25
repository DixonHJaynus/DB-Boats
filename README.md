# DB-Boats

Boat docks for RedM: buy, sell, park and pull out boats — with per-boat cargo holds, lootable shared inventories, anchors, and an 1880s illustrated-catalogue storefront.

**Version:** 1.3.0

---

## Features

- **Boat docks** — nine docks across the map (incl. Guarma), each with its own NPC, blip, stock list and boat preview camera.
- **Catalogue UI** — a warm, aged-paper "Boatman's Illustrated Catalogue" storefront with live 3D model preview, rotation, item numbers and period pricing.
- **Buy & sell** — pay in cash, gold, or let the player choose. Sell back at a configurable fraction of the cash price. Name your boat at purchase.
- **Park & pull out** — pull your boat out at any dock that sells it, park it back at any dock. One boat out per player.
- **Customizable inventory** — every owned boat has its own persistent cargo hold, configurable per boat model (slots, weapons allowed, shared or private).
- **Inventory sharing / looting** — shared cargo can be opened by other players right at the boat; private cargo is owner-only. All access is validated server-side.
- **Anchors** — drop/raise anchor from the helm. Boats can spawn anchored per model; large boats hold position while anchored.
- **Ownership limits** — configurable max boats per character.
- **Safe persistence** — boats auto-park on disconnect, character switch, resource stop, or if the entity goes missing. Cargo contents persist across restarts.

## Dependencies

| Resource | Purpose |
|---|---|
| `vorp_core` | characters, currency, notifications, callbacks |
| `vorp_inventory` | boat cargo holds (custom inventories) |
| `oxmysql` | database |

> On MULTIcore servers, `MULTIinventory` answers the `vorp_inventory` exports — no changes needed.

## Installation

1. Install and start the dependencies above **before** this resource.
2. Drop the `DB-Boats` folder into your resources directory.
3. Add to `server.cfg`:
   ```cfg
   ensure DB-Boats
   ```
4. Restart the server. The `db_boats` table is created automatically on first start — no SQL import needed.

## Usage

Everything is prompt-driven; there are no commands.

| Key | Action | Where |
|---|---|---|
| **G** | Open Boat Dock (catalogue) | on foot, near the dock NPC |
| **R** | Park boat | sitting in your boat, inside the dock's park zone |
| **L** | Open your boat's cargo | sitting in your boat, away from docks |
| **O** | Drop / raise anchor | sitting in your boat |
| **G** | Loot cargo | on foot, near another player's shared boat |

**Buying** — open the dock, browse the catalogue (click an entry to preview it in 3D, rotate with the on-screen buttons), press *Purchase*, name your vessel, pick cash or gold, *Place Order*.

**Pulling out / parking** — switch to the *My Vessels* tab and press *Launch* at any dock. To park, sit in your boat inside the dock's park zone (the zone is centered on the dock NPC) and press **R**.

**Cargo** — while aboard, press **L**. Items stay with the boat when it's parked. Selling a boat **destroys its cargo** (the order form warns about this).

**Looting** — if a boat model is configured `shared = true`, anyone within `Config.LootDistance` of the boat can press **G** to open its cargo. The server checks ownership, sharing, boat existence and distance before opening.

**Anchoring** — press **O** at the helm. Most boats spawn with the anchor down; raise it before sailing. Large boats (Guarma Ship, Turbine Boat, Tugboat, Horse Boat) are held in place while anchored.

## Configuration

Everything lives in `shared/config.lua`.

### General settings

| Setting | Default | Description |
|---|---|---|
| `Config.Debug` | `false` | print debug logs |
| `Config.Currency` | `2` | `0` cash only, `1` gold only, `2` player chooses |
| `Config.SellRatio` | `0.60` | sell price = cash price × ratio |
| `Config.MaxBoats` | `5` | max boats per character |
| `Config.LootDistance` | `5.0` | how close you must be to loot a boat's cargo |
| `Config.Keys` | see below | prompt control hashes |

### Boat docks (`Config.Docks`)

Each dock defines:

```lua
saintdenis = {
    name = 'Saint Denis Boat Dock',
    npc = { model = 'A_M_M_UniBoatCrew_01', coords = vector3(...), heading = 95.39, spawnDistance = 100.0 },
    promptDistance = 2.5,
    blip = { sprite = -1018164873, color = 'WHITE' },
    boat = { coords = vector3(...), heading = 274.14, camera = vector3(...) },
    radius = 15.0,                     -- park zone, centered on the dock NPC
    player = { coords = vector3(...), heading = 283.74 },  -- where you stand after parking
    boats = { 'canoe', 'pirogue', 'rowboat', 'boatsteam02x', 'keelboat', 'skiff' },
},
```

Only models listed in a dock's `boats` list can be bought there. Empty list (`{}`) = the dock sells nothing (still works for parking/pulling out).

Included docks: `lagras`, `saintdenis`, `annesburg`, `blackwater`, `wapiti`, `manteca`, `sisika`, `braithwaite`, `guarma`.

### Boat catalogue (`Config.Boats`)

Each model entry:

```lua
{ model = 'canoe', label = 'Canoe', cash = 300, gold = 15, anchored = true,
    inventory = { enabled = true, limit = 50, weapons = true, shared = true } },
```

| Field | Description |
|---|---|
| `model` | game model name |
| `label` | display name in the catalogue |
| `cash` / `gold` | purchase prices |
| `anchored` | boat spawns with its anchor down |
| `inventory.enabled` | boat has a cargo hold |
| `inventory.limit` | cargo slots |
| `inventory.weapons` | cargo may hold weapons |
| `inventory.shared` | other players can loot the cargo |

Default catalogue:

| Boat | Cash | Gold | Cargo slots | Spawns anchored |
|---|---|---|---|---|
| Dugout Canoe | $150 | 7 | 50 | yes |
| Canoe | $300 | 15 | 50 | yes |
| Pirogue Canoe | $300 | 15 | 50 | yes |
| Rowboat | $750 | 36 | 100 | yes |
| Swamp Rowboat | $750 | 36 | 100 | yes |
| Swamp Rowboat 2 | $750 | 36 | 100 | yes |
| Steamboat | $1,250 | 60 | 200 | yes |
| Keelboat | $1,950 | 94 | 200 | yes |
| Guarma Ship | $4,950 | 239 | 200 | yes |
| Turbine Boat | $4,950 | 239 | 200 | yes |
| Tugboat | $3,950 | 191 | 200 | yes |
| Horse Boat | $3,950 | 191 | 200 | yes |
| Skiff | $250 | 12 | 50 | no |

All models default to `weapons = true, shared = true`.

## Persistence

- **Boats** — stored in the `db_boats` table (auto-created): owner identifier, charid, name, model, stored flag.
- **Cargo** — stored by `vorp_inventory` under the id `boat_<boatId>`. Contents survive parking, restarts and relogging; they are purged when the boat is sold.
- On resource start every boat is marked stored, so nothing is left "on the water" after a restart.

## Version checking

On startup the server console reports the running version, checked against the `version` file in the [GitHub repo](https://github.com/DixonHJaynus/DB-Boats):

- up to date — prints the current version in green
- outdated — prints the latest release and links the repo to download the update
- check failed (offline, etc.) — warns and points to the repo manually

Configure or disable it via `Config.VersionCheck` in `shared/config.lua`. When releasing an update, bump `version` in `fxmanifest.lua` **and** the `<x.y.z>` line in the `version` file, then push both.

## Notes

- One boat out per player; pulling out a second is rejected until the first is parked.
- The park zone (`radius`) is centered on the **dock NPC**, not the boat spawn point.
- Loot access is server-validated: non-owners need a shared, currently-spawned boat and must be within `Config.LootDistance + 2.0` of it.
- If your boat entity disappears (deleted by another script, etc.), a watchdog auto-parks it after ~10 seconds.
- The UI bundles its fonts locally (Rye, Playfair Display, IM Fell English — SIL Open Font License, licenses in `ui/fonts/`); no internet access is required at runtime.

## Credits

- Inspired by [bcc-boats](https://github.com/BryceCanyonCounty/bcc-boats) (Bryce Canyon County) — prices, per-model inventory limits and anchor behavior follow its design.
- Fonts: Rye, Playfair Display, IM Fell English via [Google Fonts](https://github.com/google/fonts) (OFL).