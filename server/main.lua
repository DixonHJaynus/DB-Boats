local Core = exports.vorp_core:GetCore()

local ActiveBoats = {}
local PlayerBoat = {}

local function debug(msg)
    if Config.Debug then
        print('[DB-Boats] ' .. tostring(msg))
    end
end

local function getCharacter(src)
    local user = Core.getUser(src)
    if not user then return nil end
    return user.getUsedCharacter
end

local function notify(src, msg)
    Core.NotifyRightTip(src, msg, 4000)
end

local function findBoatConfig(model)
    for _, category in ipairs(Config.Boats) do
        for _, boat in ipairs(category.models) do
            if boat.model == model then
                return boat
            end
        end
    end
    return nil
end

local function dockSellsModel(dock, model)
    for _, m in ipairs(dock.boats or {}) do
        if m == model then return true end
    end
    return false
end

local function sanitizeName(name, fallback)
    name = tostring(name or ''):gsub('%c', ''):match('^%s*(.-)%s*$') or ''
    name = name:sub(1, 30)
    if name == '' then name = fallback end
    return name
end

-- oxmysql casts TINYINT(1) to boolean, so accept number, boolean or string
local function isStored(value)
    return value == 1 or value == true or value == '1'
end

local function markStored(boatId)
    local active = ActiveBoats[boatId]
    if active then
        if PlayerBoat[active.source] == boatId then
            PlayerBoat[active.source] = nil
        end
        ActiveBoats[boatId] = nil
    end
    MySQL.update.await('UPDATE `db_boats` SET `stored` = 1 WHERE `id` = ?', { boatId })
end

local function deleteActiveEntity(boatId)
    local active = ActiveBoats[boatId]
    if active and active.netId then
        local entity = NetworkGetEntityFromNetworkId(active.netId)
        if entity and entity ~= 0 and DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end
end

-----------------------------------------------------
-- Boat cargo (vorp_inventory custom inventories)
-----------------------------------------------------
local function inventoryId(boatId)
    return 'boat_' .. tostring(boatId)
end

local function registerBoatInventory(boatId, model, name)
    local boatCfg = findBoatConfig(model)
    local inv = boatCfg and boatCfg.inventory
    if not inv or not inv.enabled then return false end

    local invId = inventoryId(boatId)
    if exports.vorp_inventory:isCustomInventoryRegistered(invId) then return true end

    exports.vorp_inventory:registerInventory({
        id = invId,
        name = name or 'Boat Cargo',
        limit = inv.limit,
        acceptWeapons = inv.weapons,
        shared = inv.shared,
        ignoreItemStackLimit = true,
        whitelistItems = false,
        UsePermissions = false,
        UseBlackList = false,
        whitelistWeapons = false,
    })
    debug(('Registered cargo inventory %s (%s slots)'):format(invId, inv.limit))
    return true
end

-----------------------------------------------------
-- Get owned boats
-----------------------------------------------------
Core.Callback.Register('db-boats:GetBoats', function(source, cb)
    local character = getCharacter(source)
    if not character then return cb(false) end

    local rows = MySQL.query.await(
        'SELECT `id`, `name`, `model`, `stored` FROM `db_boats` WHERE `identifier` = ? AND `charid` = ?',
        { character.identifier, character.charIdentifier })

    local boats = {}
    for _, row in ipairs(rows or {}) do
        local boatCfg = findBoatConfig(row.model)
        boats[#boats + 1] = {
            id = row.id,
            name = row.name,
            model = row.model,
            label = boatCfg and boatCfg.label or row.model,
            stored = isStored(row.stored),
            sellPrice = boatCfg and math.floor(boatCfg.cash * Config.SellRatio) or 0,
        }
    end
    cb(boats)
end)

-----------------------------------------------------
-- Buy boat
-----------------------------------------------------
Core.Callback.Register('db-boats:BuyBoat', function(source, cb, model, name, useCash, dockKey)
    local src = source
    local character = getCharacter(src)
    if not character then return cb({ ok = false, msg = 'Character not found.' }) end

    local boatCfg = findBoatConfig(model)
    if not boatCfg then return cb({ ok = false, msg = 'Unknown boat model.' }) end

    local dock = Config.Docks[dockKey]
    if not dock then return cb({ ok = false, msg = 'Invalid boat dock.' }) end
    if not dockSellsModel(dock, model) then
        return cb({ ok = false, msg = 'That boat is not sold at this dock.' })
    end

    if Config.Currency == 0 then useCash = true end
    if Config.Currency == 1 then useCash = false end

    local count = MySQL.scalar.await(
        'SELECT COUNT(*) FROM `db_boats` WHERE `identifier` = ? AND `charid` = ?',
        { character.identifier, character.charIdentifier })
    if (count or 0) >= Config.MaxBoats then
        return cb({ ok = false, msg = ('You can only own %s boats.'):format(Config.MaxBoats) })
    end

    if useCash then
        if character.money < boatCfg.cash then
            return cb({ ok = false, msg = 'You do not have enough cash.' })
        end
        character.removeCurrency(0, boatCfg.cash)
    else
        if character.gold < boatCfg.gold then
            return cb({ ok = false, msg = 'You do not have enough gold.' })
        end
        character.removeCurrency(1, boatCfg.gold)
    end

    name = sanitizeName(name, boatCfg.label)
    local boatId = MySQL.insert.await(
        'INSERT INTO `db_boats` (`identifier`, `charid`, `name`, `model`, `stored`) VALUES (?, ?, ?, ?, 1)',
        { character.identifier, character.charIdentifier, name, model })

    debug(('Player %s bought %s (%s) for %s %s'):format(src, model, name,
        useCash and boatCfg.cash or boatCfg.gold, useCash and 'cash' or 'gold'))

    cb({ ok = true, boatId = boatId, name = name })
end)

-----------------------------------------------------
-- Sell boat
-----------------------------------------------------
Core.Callback.Register('db-boats:SellBoat', function(source, cb, boatId)
    local src = source
    local character = getCharacter(src)
    if not character then return cb({ ok = false, msg = 'Character not found.' }) end

    boatId = tonumber(boatId)
    if not boatId then return cb({ ok = false, msg = 'Invalid boat.' }) end

    local rows = MySQL.query.await(
        'SELECT `id`, `name`, `model` FROM `db_boats` WHERE `id` = ? AND `identifier` = ? AND `charid` = ?',
        { boatId, character.identifier, character.charIdentifier })
    if not rows or not rows[1] then
        return cb({ ok = false, msg = 'You do not own that boat.' })
    end

    local boatCfg = findBoatConfig(rows[1].model)
    local sellPrice = boatCfg and math.floor(boatCfg.cash * Config.SellRatio) or 0
    local wasActive = ActiveBoats[boatId] ~= nil

    if wasActive then
        deleteActiveEntity(boatId)
        markStored(boatId)
    end

    MySQL.update.await('DELETE FROM `db_boats` WHERE `id` = ?', { boatId })
    exports.vorp_inventory:deleteCustomInventory(inventoryId(boatId))
    character.addCurrency(0, sellPrice)

    debug(('Player %s sold boat %s for %s cash'):format(src, boatId, sellPrice))
    cb({ ok = true, sellPrice = sellPrice, wasActive = wasActive, name = rows[1].name })
end)

-----------------------------------------------------
-- Pull out boat (at a boat dock)
-----------------------------------------------------
Core.Callback.Register('db-boats:SpawnBoat', function(source, cb, boatId, dockKey)
    local src = source
    local character = getCharacter(src)
    if not character then return cb({ ok = false, msg = 'Character not found.' }) end

    boatId = tonumber(boatId)
    if not boatId then return cb({ ok = false, msg = 'Invalid boat.' }) end

    if PlayerBoat[src] then
        return cb({ ok = false, msg = 'You already have a boat out on the water.' })
    end

    local rows = MySQL.query.await(
        'SELECT `id`, `name`, `model`, `stored` FROM `db_boats` WHERE `id` = ? AND `identifier` = ? AND `charid` = ?',
        { boatId, character.identifier, character.charIdentifier })
    if not rows or not rows[1] then
        return cb({ ok = false, msg = 'You do not own that boat.' })
    end
    if not isStored(rows[1].stored) then
        return cb({ ok = false, msg = 'That boat is already out on the water.' })
    end

    local dock = Config.Docks[dockKey]
    if not dock then
        return cb({ ok = false, msg = 'Invalid boat dock.' })
    end

    MySQL.update.await('UPDATE `db_boats` SET `stored` = 0 WHERE `id` = ?', { boatId })
    ActiveBoats[boatId] = { source = src }
    PlayerBoat[src] = boatId
    registerBoatInventory(boatId, rows[1].model, rows[1].name)

    SetTimeout(15000, function()
        local active = ActiveBoats[boatId]
        if active and active.source == src and not active.netId then
            debug(('Spawn timeout for boat %s, reverting to stored'):format(boatId))
            markStored(boatId)
        end
    end)

    cb({
        ok = true,
        boatId = boatId,
        model = rows[1].model,
        name = rows[1].name,
        coords = dock.boat.coords,
        heading = dock.boat.heading,
    })
end)

RegisterNetEvent('db-boats:BoatSpawned', function(boatId, netId)
    local src = source
    boatId = tonumber(boatId)
    local active = boatId and ActiveBoats[boatId]
    if active and active.source == src then
        active.netId = tonumber(netId)
        debug(('Boat %s spawned by %s (netId %s)'):format(boatId, src, netId))
    end
end)

RegisterNetEvent('db-boats:SpawnFailed', function(boatId)
    local src = source
    boatId = tonumber(boatId)
    local active = boatId and ActiveBoats[boatId]
    if active and active.source == src then
        markStored(boatId)
    end
end)

-----------------------------------------------------
-- Open boat cargo (owner, or looting a shared boat)
-----------------------------------------------------
RegisterNetEvent('db-boats:OpenInventory', function(boatId)
    local src = source
    local character = getCharacter(src)
    if not character then return end

    boatId = tonumber(boatId)
    if not boatId then return end

    local active = ActiveBoats[boatId]
    if not active then return end

    local rows = MySQL.query.await(
        'SELECT `id`, `identifier`, `charid`, `name`, `model` FROM `db_boats` WHERE `id` = ?',
        { boatId })
    local row = rows and rows[1]
    if not row then return end

    local boatCfg = findBoatConfig(row.model)
    local inv = boatCfg and boatCfg.inventory
    if not inv or not inv.enabled then return end

    local isOwner = row.identifier == character.identifier
        and tonumber(row.charid) == tonumber(character.charIdentifier)

    if not isOwner then
        if not inv.shared then return end
        if not active.netId then return end
        local entity = NetworkGetEntityFromNetworkId(active.netId)
        if not entity or entity == 0 or not DoesEntityExist(entity) then return end
        local distance = #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(entity))
        if distance > Config.LootDistance + 2.0 then return end
    end

    if not registerBoatInventory(boatId, row.model, row.name) then return end
    exports.vorp_inventory:openInventory(src, inventoryId(boatId))
    debug(('Player %s opened cargo of boat %s%s'):format(src, boatId, isOwner and '' or ' (looting)'))
end)

-----------------------------------------------------
-- Park boat at a dock
-----------------------------------------------------
Core.Callback.Register('db-boats:StoreBoat', function(source, cb, boatId, dockKey)
    local src = source
    local character = getCharacter(src)
    if not character then return cb({ ok = false, msg = 'Character not found.' }) end

    boatId = tonumber(boatId)
    local active = boatId and ActiveBoats[boatId]
    if not active or active.source ~= src then
        return cb({ ok = false, msg = 'That is not your active boat.' })
    end

    local dock = Config.Docks[dockKey]
    if not dock then
        return cb({ ok = false, msg = 'Invalid boat dock.' })
    end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    local distance = #(coords - dock.npc.coords)
    if distance > dock.radius + 10.0 then
        return cb({ ok = false, msg = 'You are too far from the boat dock.' })
    end

    markStored(boatId)
    debug(('Player %s parked boat %s at %s'):format(src, boatId, dockKey))
    cb({ ok = true, coords = dock.player.coords, heading = dock.player.heading })
end)

RegisterNetEvent('db-boats:AutoStore', function(boatId)
    local src = source
    boatId = tonumber(boatId)
    local active = boatId and ActiveBoats[boatId]
    if active and active.source == src then
        markStored(boatId)
    end
end)

-----------------------------------------------------
-- Cleanup
-----------------------------------------------------
AddEventHandler('playerDropped', function()
    local src = source
    local boatId = PlayerBoat[src]
    if boatId then
        deleteActiveEntity(boatId)
        markStored(boatId)
        debug(('Stored boat %s for disconnected player %s'):format(boatId, src))
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    for boatId in pairs(ActiveBoats) do
        deleteActiveEntity(boatId)
        MySQL.update.await('UPDATE `db_boats` SET `stored` = 1 WHERE `id` = ?', { boatId })
    end
    ActiveBoats = {}
    PlayerBoat = {}
end)