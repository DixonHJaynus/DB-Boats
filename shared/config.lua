Config = {}

Config.Debug = false

-- Currency used for purchases
-- 0 = Cash only / 1 = Gold only / 2 = Both (player chooses)
Config.Currency = 2

-- Sell price is this fraction of the cash price
Config.SellRatio = 0.60

-- Maximum boats a single character can own
Config.MaxBoats = 5

-- Prompt keys (RedM control hashes)
Config.Keys = {
    dock   = 0x760A9C6F, -- [G] Open Boat Dock menu (buy / sell / pull out)
    store  = 0x27D1C284, -- [R] Park boat while sitting in it at a dock
    cargo  = 0x80F28E95, -- [L] Open your boat's cargo while sitting in it
    loot   = 0x760A9C6F, -- [G] Loot another player's boat cargo while on foot
    anchor = 0xF1301666, -- [O] Drop / raise anchor while sitting in your boat
}

-- How close you must be to another player's boat to loot its cargo
Config.LootDistance = 5.0

-- Version checker (prints to the server console on startup)
-- Compares this resource's fxmanifest version against the `version` file in the repo
Config.VersionCheck = {
    enabled = true,
    url = 'https://raw.githubusercontent.com/DixonHJaynus/DB-Boats/main/version',
    repo = 'https://github.com/DixonHJaynus/DB-Boats',
}

-----------------------------------------------------
-- Boat Docks: buy / sell boats, and park / pull out boats
-- radius = park zone around Boat Dock (center point of radius being the coordinates of the Boat Dock NPC)
-- player = where the player is placed after parking
-- boats  = which boats this dock sells. List model names from Config.Boats
--          below. Only the models listed here can be bought at this dock.
--          Leave the list empty ({}) to sell nothing at this dock.
-----------------------------------------------------
Config.Docks = {
    lagras = {
        name = 'Lagras Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(2123.95, -551.63, 41.53),
            heading = 113.62,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = 2005921736, color = 'WHITE' }, -- canoe sprite
        boat = {
            coords = vector3(2131.6, -543.66, 40.73),
            heading = 46.62,
            camera = vector3(2110.25, -544.29, 49.83),
        },
        radius = 20.0,
        player = { coords = vector3(2122.87, -551.68, 42.52), heading = 284.48 },
        boats = { 'canoetreetrunk', 'canoe', 'pirogue', 'rowboatSwamp', 'rowboatSwamp02', },
    },
    saintdenis = {
        name = 'Saint Denis Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(2949.77, -1250.18, 41.411),
            heading = 95.39,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = -1018164873, color = 'WHITE' }, -- tugboat sprite
        boat = {
            coords = vector3(2953.50, -1260.21, 41.58),
            heading = 274.14,
            camera = vector3(2938.56, -1248.05, 47.15),
        },
        radius = 20.0,
        player = { coords = vector3(2948.28, -1250.32, 42.36), heading = 283.74 },
        boats = { 'canoe', 'pirogue', 'rowboat', 'boatsteam02x', 'keelboat', 'skiff' },
    },
    annesburg = {
        name = 'Annesburg Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(3033.23, 1369.64, 41.62),
            heading = 67.42,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = -1018164873, color = 'WHITE' },
        boat = {
            coords = vector3(3036.05, 1380.40, 40.27),
            heading = 251.0,
            camera = vector3(3050.00, 1362.22, 49.77),
        },
        radius = 20.0,
        player = { coords = vector3(3031.75, 1370.37, 42.57), heading = 255.25 },
        boats = { 'canoe', 'pirogue', 'rowboat', 'boatsteam02x', 'keelboat', 'skiff' },
    },
    blackwater = {
        name = 'Blackwater Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(-682.36, -1242.97, 42.11),
            heading = 88.90,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = -1018164873, color = 'WHITE' },
        boat = {
            coords = vector3(-682.22, -1254.50, 40.27),
            heading = 277.0,
            camera = vector3(-698.63, -1241.19, 47.47),
        },
        radius = 20.0,
        player = { coords = vector3(-683.87, -1242.94, 43.06), heading = 277.61 },
        boats = { 'canoe', 'pirogue', 'rowboat', 'boatsteam02x', 'keelboat', 'skiff' },
    },
    wapiti = {
        name = 'Wapiti Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(614.46, 2209.5, 222.01),
            heading = 194.08,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = 2005921736, color = 'WHITE' },
        boat = {
            coords = vector3(636.8, 2212.13, 220.78),
            heading = 212.13,
            camera = vector3(612.82, 2215.54, 227.53),
        },
        radius = 20.0,
        player = { coords = vector3(614.47, 2207.97, 222.97), heading = 5.61 },
        boats = { 'canoetreetrunk', 'canoe', 'pirogue', 'rowboat', 'rowboatSwamp', 'rowboatSwamp02', },
    },
    manteca = {
        name = 'Manteca Falls Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(-2017.76, -3048.91, -12.21),
            heading = 21.23,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = -1018164873, color = 'WHITE' },
        boat = {
            coords = vector3(-2030.37, -3055.24, -12.69),
            heading = 197.53,
            camera = vector3(-2022.25, -3035.36, -6.94),
        },
        radius = 10.0,
        player = { coords = vector3(-2018.32, -3047.83, -11.26), heading = 205.54 },
        boats = { 'canoe', 'pirogue', 'rowboat', 'boatsteam02x', 'keelboat', 'skiff' },
    },
    sisika = {
        name = 'Sisika Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(3387.85, -822.34, 42.37),
            heading = 10.68,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = 2005921736, color = 'WHITE' },
        boat = {
            coords = vector3(3401.56, -832.77, 40.56),
            heading = 125.88,
            camera = vector3(3385.11, -815.96, 48.20),
        },
        radius = 20.0,
        player = { coords = vector3(3387.47, -820.82, 42.35), heading = 186.47 },
        boats = { 'canoe', 'pirogue', 'rowboat', 'skiff' },
    },
    braithwaite = {
        name = 'Braithwaite Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(884.67, -1781.19, 41.09),
            heading = 316.17,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = 2005921736, color = 'WHITE' },
        boat = {
            coords = vector3(878.62, -1770.58, 40.57),
            heading = 133.63,
            camera = vector3(899.60, -1771.34, 46.93),
        },
        radius = 20.0,
        player = { coords = vector3(885.98, -1779.96, 42.09), heading = 132.54 },
        boats = { 'canoe', 'pirogue', 'rowboat', 'boatsteam02x', 'keelboat', 'skiff' },
    },
    guarma = {
        name = 'Guarma Boat Dock',
        npc = {
            model = 'A_M_M_UniBoatCrew_01',
            coords = vector3(1268.34, -6851.17, 43.32),
            heading = 207.04,
            spawnDistance = 100.0,
        },
        promptDistance = 2.5,
        blip = { sprite = 2005921736, color = 'WHITE' },
        boat = {
            coords = vector3(1260.25, -6846.89, 40.58),
            heading = 328.19,
            camera = vector3(1260.78, -6868.02, 50.28),
        },
        radius = 20.0,
        player = { coords = vector3(1268.69, -6852.35, 43.32), heading = 26.49 },
        boats = { 'canoe', 'pirogue', 'rowboat', 'boatsteam02x', 'keelboat', 'skiff' },
    },
}

-----------------------------------------------------
-- Master boat catalog (prices based on bcc-boats)
-- Defines every boat's label, category and price. Each dock's `boats`
-- list above picks which of these models it sells by `model` name.
-- inventory = per-model cargo hold (requires vorp_inventory):
--   enabled = boat has its own inventory
--   limit   = cargo slots
--   weapons = cargo may hold weapons
--   shared  = other players can loot the cargo while the boat is out
-- anchored  = boat spawns with its anchor down (raise it with [O] before sailing)
-----------------------------------------------------
Config.Boats = {
    {
        category = 'Canoes',
        models = {
            { model = 'canoetreetrunk', label = 'Dugout Canoe',  cash = 150, gold = 7, anchored = false,
                inventory = { enabled = true, limit = 50, weapons = true, shared = true } },
            { model = 'canoe',          label = 'Canoe',         cash = 300, gold = 15, anchored = false,
                inventory = { enabled = true, limit = 50, weapons = true, shared = true } },
            { model = 'pirogue',        label = 'Pirogue Canoe', cash = 300, gold = 15, anchored = false,
                inventory = { enabled = true, limit = 50, weapons = true, shared = true } },
        },
    },
    {
        category = 'Rowboats',
        models = {
            { model = 'rowboat',        label = 'Rowboat',        cash = 750, gold = 36, anchored = false,
                inventory = { enabled = true, limit = 100, weapons = true, shared = true } },
            { model = 'rowboatSwamp',   label = 'Swamp Rowboat',  cash = 750, gold = 36, anchored = false,
                inventory = { enabled = true, limit = 100, weapons = true, shared = true } },
            { model = 'rowboatSwamp02', label = 'Swamp Rowboat 2', cash = 750, gold = 36, anchored = false,
                inventory = { enabled = true, limit = 100, weapons = true, shared = true } },
        },
    },
    {
        category = 'Steamboats',
        models = {
            { model = 'boatsteam02x', label = 'Steamboat', cash = 1250, gold = 60, anchored = false,
                inventory = { enabled = true, limit = 200, weapons = true, shared = true } },
            { model = 'keelboat',     label = 'Keelboat',  cash = 1950, gold = 94, anchored = false,
                inventory = { enabled = true, limit = 200, weapons = true, shared = true } },
        },
    },
    {
        category = 'Large Boats',
        models = {
            { model = 'ship_nbdGuama', label = 'Guarma Ship',  cash = 4950, gold = 239, anchored = false,
                inventory = { enabled = true, limit = 200, weapons = true, shared = true } },
            { model = 'turbineboat',   label = 'Turbine Boat', cash = 4950, gold = 239, anchored = false,
                inventory = { enabled = true, limit = 200, weapons = true, shared = true } },
            { model = 'tugboat2',      label = 'Tugboat',      cash = 3950, gold = 191, anchored = false,
                inventory = { enabled = true, limit = 200, weapons = true, shared = true } },
            { model = 'horseBoat',     label = 'Horse Boat',   cash = 3950, gold = 191, anchored = false,
                inventory = { enabled = true, limit = 200, weapons = true, shared = true } },
        },
    },
    {
        category = 'Others',
        models = {
            { model = 'skiff', label = 'Skiff', cash = 250, gold = 12, anchored = false,
                inventory = { enabled = true, limit = 50, weapons = true, shared = true } },
        },
    },
}

-----------------------------------------------------
Config.BlipColors = {
    LIGHT_BLUE    = 'BLIP_MODIFIER_MP_COLOR_1',
    DARK_RED      = 'BLIP_MODIFIER_MP_COLOR_2',
    PURPLE        = 'BLIP_MODIFIER_MP_COLOR_3',
    ORANGE        = 'BLIP_MODIFIER_MP_COLOR_4',
    TEAL          = 'BLIP_MODIFIER_MP_COLOR_5',
    LIGHT_YELLOW  = 'BLIP_MODIFIER_MP_COLOR_6',
    PINK          = 'BLIP_MODIFIER_MP_COLOR_7',
    GREEN         = 'BLIP_MODIFIER_MP_COLOR_8',
    DARK_TEAL     = 'BLIP_MODIFIER_MP_COLOR_9',
    RED           = 'BLIP_MODIFIER_MP_COLOR_10',
    LIGHT_GREEN   = 'BLIP_MODIFIER_MP_COLOR_11',
    TEAL2         = 'BLIP_MODIFIER_MP_COLOR_12',
    BLUE          = 'BLIP_MODIFIER_MP_COLOR_13',
    DARK_PUPLE    = 'BLIP_MODIFIER_MP_COLOR_14',
    DARK_PINK     = 'BLIP_MODIFIER_MP_COLOR_15',
    DARK_DARK_RED = 'BLIP_MODIFIER_MP_COLOR_16',
    GRAY          = 'BLIP_MODIFIER_MP_COLOR_17',
    PINKISH       = 'BLIP_MODIFIER_MP_COLOR_18',
    YELLOW_GREEN  = 'BLIP_MODIFIER_MP_COLOR_19',
    DARK_GREEN    = 'BLIP_MODIFIER_MP_COLOR_20',
    BRIGHT_BLUE   = 'BLIP_MODIFIER_MP_COLOR_21',
    BRIGHT_PURPLE = 'BLIP_MODIFIER_MP_COLOR_22',
    YELLOW_ORANGE = 'BLIP_MODIFIER_MP_COLOR_23',
    BLUE2         = 'BLIP_MODIFIER_MP_COLOR_24',
    TEAL3         = 'BLIP_MODIFIER_MP_COLOR_25',
    TAN           = 'BLIP_MODIFIER_MP_COLOR_26',
    OFF_WHITE     = 'BLIP_MODIFIER_MP_COLOR_27',
    LIGHT_YELLOW2 = 'BLIP_MODIFIER_MP_COLOR_28',
    LIGHT_PINK    = 'BLIP_MODIFIER_MP_COLOR_29',
    LIGHT_RED     = 'BLIP_MODIFIER_MP_COLOR_30',
    LIGHT_YELLOW3 = 'BLIP_MODIFIER_MP_COLOR_31',
    WHITE         = 'BLIP_MODIFIER_MP_COLOR_32',
}