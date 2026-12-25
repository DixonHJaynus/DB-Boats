local dockPrompt, storePrompt, cargoPrompt, anchorPrompt, lootPrompt
local dockGroup = GetRandomIntInRange(0, 0xffffff)
local storeGroup = GetRandomIntInRange(0, 0xffffff)
local driveGroup = GetRandomIntInRange(0, 0xffffff)
local lootGroup = GetRandomIntInRange(0, 0xffffff)

local MyBoat, MyBoatId, MyBoatName, MyBoatModel = 0, nil, nil, nil
local MyBoatCargo = false
local IsAnchored = false
local InMenu = false
local menuLocation = nil
local previewBoat, boatCam = 0, nil
local boatBlip = nil
local missingTicks = 0
local DockNPCs = {}
local locationBlips = {}

local LARGE_MODELS = {
    ship_nbdGuama = true,
    turbineboat = true,
    tugboat2 = true,
    horseBoat = true,
}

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

-----------------------------------------------------
-- Anchor
-----------------------------------------------------
local function setAnchor(anchored)
    if MyBoat == 0 or not DoesEntityExist(MyBoat) then return end

    Citizen.InvokeNative(0xAEAB044F05B92659, MyBoat, anchored) -- SetBoatAnchor
    Citizen.InvokeNative(0x286771F3059A37A7, MyBoat, anchored) -- SetBoatRemainsAnchoredWhilePlayerIsDriver
    if LARGE_MODELS[MyBoatModel] then
        FreezeEntityPosition(MyBoat, anchored)
    end
    SetEntityCollision(MyBoat, true, true)

    IsAnchored = anchored
    UiPromptSetText(anchorPrompt, CreateVarString(10, 'LITERAL_STRING', anchored and 'Raise Anchor' or 'Drop Anchor'))
    DbDebug(('Boat %s anchor %s'):format(MyBoatId, anchored and 'down' or 'up'))
end

-----------------------------------------------------
-- Prompts
-----------------------------------------------------
local function registerPrompt(key, text, group)
    local prompt = UiPromptRegisterBegin()
    UiPromptSetControlAction(prompt, key)
    UiPromptSetText(prompt, CreateVarString(10, 'LITERAL_STRING', text))
    UiPromptSetEnabled(prompt, true)
    UiPromptSetVisible(prompt, true)
    UiPromptSetStandardMode(prompt, true)
    UiPromptSetGroup(prompt, group, 0)
    UiPromptRegisterEnd(prompt)
    return prompt
end

local function setupPrompts()
    dockPrompt = registerPrompt(Config.Keys.dock, 'Open Boat Dock', dockGroup)
    storePrompt = registerPrompt(Config.Keys.store, 'Park Boat', storeGroup)
    cargoPrompt = registerPrompt(Config.Keys.cargo, 'Open Cargo', driveGroup)
    anchorPrompt = registerPrompt(Config.Keys.anchor, 'Drop Anchor', driveGroup)
    lootPrompt = registerPrompt(Config.Keys.loot, 'Loot Cargo', lootGroup)
end

local function promptCompleted(prompt)
    return Citizen.InvokeNative(0xC92AC953F0A982AE, prompt) -- UiPromptHasStandardModeCompleted
end

-----------------------------------------------------
-- Blips / NPCs
-----------------------------------------------------
local function createBlip(coords, sprite, name, color)
    local blip = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, coords) -- BlipAddForCoords
    SetBlipSprite(blip, sprite, true)
    Citizen.InvokeNative(0x9CB1A1623062F402, blip, name) -- SetBlipName
    if Config.BlipColors[color] then
        Citizen.InvokeNative(0x662D364ABF16DE2F, blip, joaat(Config.BlipColors[color])) -- BlipAddModifier
    end
    locationBlips[#locationBlips + 1] = blip
end

local function createLocationBlips()
    for _, dock in pairs(Config.Docks) do
        createBlip(dock.npc.coords, dock.blip.sprite, dock.name, dock.blip.color)
    end
end

local function manageNPC(key, dock, playerCoords)
    local distance = #(playerCoords - dock.npc.coords)
    local npc = DockNPCs[key]

    if distance > dock.npc.spawnDistance then
        if npc then
            DeleteEntity(npc)
            DockNPCs[key] = nil
        end
        return
    end

    if npc then return end

    local model = joaat(dock.npc.model)
    if not DbLoadModel(model) then return end

    npc = CreatePed(model, dock.npc.coords.x, dock.npc.coords.y, dock.npc.coords.z, dock.npc.heading, false, false, false, false)
    Citizen.InvokeNative(0x283978A15512B2FE, npc, true) -- SetRandomOutfitVariation
    SetEntityCanBeDamaged(npc, false)
    SetEntityInvincible(npc, true)
    FreezeEntityPosition(npc, true)
    SetBlockingOfNonTemporaryEvents(npc, true)
    SetModelAsNoLongerNeeded(model)
    DockNPCs[key] = npc
end

-----------------------------------------------------
-- Camera / preview (dock menu)
-----------------------------------------------------
local function createCamera(dock)
    boatCam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(boatCam, dock.boat.camera.x, dock.boat.camera.y, dock.boat.camera.z + 1.2)
    PointCamAtCoord(boatCam, dock.boat.coords.x, dock.boat.coords.y, dock.boat.coords.z)
    SetCamFov(boatCam, 35.0)
    SetCamActive(boatCam, true)
    RenderScriptCams(true, false, 0, false, false, 0)
end

local function destroyCamera()
    if boatCam then
        RenderScriptCams(false, false, 0, false, false, 0)
        DestroyCam(boatCam, false)
        boatCam = nil
    end
end

local function deletePreview()
    if previewBoat ~= 0 then
        if DoesEntityExist(previewBoat) then
            DeleteEntity(previewBoat)
        end
        previewBoat = 0
    end
end

local function previewModel(modelName)
    if not menuLocation then return end
    local dock = Config.Docks[menuLocation.key]
    if not dock then return end

    deletePreview()
    local model = joaat(modelName)
    if not DbLoadModel(model) then return end

    previewBoat = CreateVehicle(model, dock.boat.coords.x, dock.boat.coords.y, dock.boat.coords.z, dock.boat.heading, false, false, false, false)
    Citizen.InvokeNative(0x7263332501E07F52, previewBoat, true) -- SetVehicleOnGroundProperly
    FreezeEntityPosition(previewBoat, true)
    SetModelAsNoLongerNeeded(model)

    if boatCam then
        local fov = 35.0
        if modelName == 'keelboat' then
            fov = 45.0
        elseif LARGE_MODELS[modelName] then
            fov = 65.0
        end
        SetCamFov(boatCam, fov)
    end
end

-----------------------------------------------------
-- Menu
-----------------------------------------------------
local function buildCatalog(dock)
    local allowed = {}
    for _, model in ipairs(dock.boats or {}) do
        allowed[model] = true
    end

    local catalog = {}
    for _, category in ipairs(Config.Boats) do
        for _, boat in ipairs(category.models) do
            if allowed[boat.model] then
                catalog[#catalog + 1] = {
                    model = boat.model,
                    label = boat.label,
                    category = category.category,
                    cash = boat.cash,
                    gold = boat.gold,
                }
            end
        end
    end
    return catalog
end

local function openMenu(key)
    local dock = Config.Docks[key]
    if not dock then return end

    local boats = Core.Callback.TriggerAwait('db-boats:GetBoats')
    if not boats then
        DbNotify('Could not load your boats.')
        return
    end

    InMenu = true
    menuLocation = { key = key }

    local catalog = buildCatalog(dock)
    TaskStandStill(PlayerPedId(), -1)
    DisplayRadar(false)
    createCamera(dock)
    DoScreenFadeOut(500)
    Wait(500)
    DoScreenFadeIn(500)

    SendNUIMessage({
        action = 'open',
        locationName = dock.name,
        locationKey = key,
        catalog = catalog,
        myBoats = boats,
        currency = Config.Currency,
        maxBoats = Config.MaxBoats,
    })
    SetNuiFocus(true, true)

    if catalog[1] then
        previewModel(catalog[1].model)
    end
end

local function closeMenu()
    if not InMenu then return end
    InMenu = false
    menuLocation = nil
    SendNUIMessage({ action = 'close' })
    SetNuiFocus(false, false)
    deletePreview()
    destroyCamera()
    DisplayRadar(true)
    ClearPedTasks(PlayerPedId())
end

-----------------------------------------------------
-- Boat pull out / park
-----------------------------------------------------
local function resetBoat()
    if MyBoat ~= 0 then
        DbGetControl(MyBoat)
        if DoesEntityExist(MyBoat) then
            DeleteEntity(MyBoat)
        end
        MyBoat = 0
    end
    if boatBlip then
        RemoveBlip(boatBlip)
        boatBlip = nil
    end
    MyBoatId, MyBoatName, MyBoatModel = nil, nil, nil
    MyBoatCargo = false
    IsAnchored = false
    UiPromptSetText(anchorPrompt, CreateVarString(10, 'LITERAL_STRING', 'Drop Anchor'))
    missingTicks = 0
end

local function spawnBoat(boatId, dockKey)
    local result = Core.Callback.TriggerAwait('db-boats:SpawnBoat', boatId, dockKey)
    if not result or not result.ok then
        DbNotify(result and result.msg or 'Could not pull out the boat.')
        return
    end

    local model = joaat(result.model)
    if not DbLoadModel(model) then
        TriggerServerEvent('db-boats:SpawnFailed', boatId)
        DbNotify('Failed to load boat model.')
        return
    end

    local c = result.coords
    local boat = CreateVehicle(model, c.x, c.y, c.z, result.heading, true, false, false, false)
    local timeout = GetGameTimer() + 5000
    while not DoesEntityExist(boat) and GetGameTimer() < timeout do Wait(10) end
    if not DoesEntityExist(boat) then
        TriggerServerEvent('db-boats:SpawnFailed', boatId)
        DbNotify('Failed to spawn the boat.')
        return
    end

    MyBoat = boat
    MyBoatId, MyBoatModel, MyBoatName = boatId, result.model, result.name

    Citizen.InvokeNative(0x7263332501E07F52, MyBoat, true) -- SetVehicleOnGroundProperly
    Citizen.InvokeNative(0x62A6D317A011EA1D, MyBoat, false) -- SetBoatSinksWhenWrecked
    Citizen.InvokeNative(0xD0E02AA618020D17, PlayerId(), MyBoat) -- SetPlayerOwnsVehicle
    Citizen.InvokeNative(0xE2487779957FE897, MyBoat, 528) -- SetTransportUsageFlags
    SetModelAsNoLongerNeeded(model)

    timeout = GetGameTimer() + 5000
    while not NetworkGetEntityIsNetworked(MyBoat) and GetGameTimer() < timeout do Wait(10) end
    TriggerServerEvent('db-boats:BoatSpawned', MyBoatId, NetworkGetNetworkIdFromEntity(MyBoat))

    local boatCfg = findBoatConfig(MyBoatModel)
    local inv = boatCfg and boatCfg.inventory
    MyBoatCargo = inv and inv.enabled or false
    if MyBoatCargo and inv.shared then
        Entity(MyBoat).state:set('dbBoatId', MyBoatId, true)
    end

    if boatCfg and boatCfg.anchored then
        setAnchor(true)
    end

    DoScreenFadeOut(500)
    Wait(500)
    SetPedIntoVehicle(PlayerPedId(), MyBoat, -1)
    Wait(500)
    DoScreenFadeIn(500)
    DbDebug(('Pulled out boat %s (%s)'):format(MyBoatId, MyBoatModel))
end

local function parkBoatAtDock(dockKey)
    if MyBoat == 0 or not MyBoatId then return end

    local result = Core.Callback.TriggerAwait('db-boats:StoreBoat', MyBoatId, dockKey)
    if not result or not result.ok then
        DbNotify(result and result.msg or 'Could not park the boat.')
        return
    end

    DoScreenFadeOut(500)
    Wait(300)
    TaskLeaveVehicle(PlayerPedId(), MyBoat, 0)
    Wait(200)
    resetBoat()
    local c = result.coords
    Citizen.InvokeNative(0x203BEFFDBE12E96A, PlayerPedId(), c.x, c.y, c.z, result.heading) -- SetEntityCoordsAndHeading
    Wait(300)
    DoScreenFadeIn(500)
    DbNotify('Boat parked.')
end

-----------------------------------------------------
-- NUI callbacks
-----------------------------------------------------
RegisterNUICallback('close', function(_, cb)
    cb('ok')
    closeMenu()
end)

RegisterNUICallback('preview', function(data, cb)
    cb('ok')
    if data.model then
        previewModel(data.model)
    end
end)

RegisterNUICallback('rotate', function(data, cb)
    cb('ok')
    if previewBoat ~= 0 and DoesEntityExist(previewBoat) then
        local dir = data.dir == 'left' and 1.0 or -1.0
        SetEntityHeading(previewBoat, (GetEntityHeading(previewBoat) + dir) % 360)
    end
end)

RegisterNUICallback('buy', function(data, cb)
    cb('ok')
    if not menuLocation then return end

    local result = Core.Callback.TriggerAwait('db-boats:BuyBoat', data.model, data.name, data.useCash, menuLocation.key)
    if not result or not result.ok then
        DbNotify(result and result.msg or 'Purchase failed.')
        return
    end

    closeMenu()
    DbNotify(('Purchased %s. Pull it out from My Boats.'):format(result.name))
end)

RegisterNUICallback('sell', function(data, cb)
    cb('ok')
    local result = Core.Callback.TriggerAwait('db-boats:SellBoat', data.boatId)
    if not result or not result.ok then
        DbNotify(result and result.msg or 'Sale failed.')
        return
    end

    if result.wasActive and MyBoatId == tonumber(data.boatId) then
        resetBoat()
    end
    DbNotify(('Sold %s for $%s.'):format(result.name, result.sellPrice))

    local boats = Core.Callback.TriggerAwait('db-boats:GetBoats')
    if boats and InMenu then
        SendNUIMessage({ action = 'refresh', myBoats = boats })
    end
end)

RegisterNUICallback('retrieve', function(data, cb)
    cb('ok')
    if not menuLocation then return end
    local key = menuLocation.key
    closeMenu()
    spawnBoat(data.boatId, key)
end)

-----------------------------------------------------
-- Main loop
-----------------------------------------------------
CreateThread(function()
    setupPrompts()
    createLocationBlips()

    while true do
        local sleep = 1000
        local ped = PlayerPedId()

        if not InMenu and not IsEntityDead(ped) then
            local coords = GetEntityCoords(ped)
            local inBoat = IsPedInAnyBoat(ped)
            local onFoot = not inBoat and not IsPedSwimming(ped)
            local inStoreZone = false

            for key, dock in pairs(Config.Docks) do
                manageNPC(key, dock, coords)

                if onFoot and #(coords - dock.npc.coords) <= dock.promptDistance then
                    sleep = 0
                    UiPromptSetActiveGroupThisFrame(dockGroup, CreateVarString(10, 'LITERAL_STRING', dock.name), 1, 0, 0, 0)
                    if promptCompleted(dockPrompt) then
                        openMenu(key)
                    end
                end

                if MyBoat ~= 0 and IsPedInVehicle(ped, MyBoat, false) and #(coords - dock.npc.coords) <= dock.radius then
                    inStoreZone = true
                    sleep = 0
                    UiPromptSetActiveGroupThisFrame(storeGroup, CreateVarString(10, 'LITERAL_STRING', dock.name), 1, 0, 0, 0)
                    if promptCompleted(storePrompt) then
                        parkBoatAtDock(key)
                    end
                end
            end

            if MyBoat ~= 0 and not inStoreZone and IsPedInVehicle(ped, MyBoat, false) then
                sleep = 0
                UiPromptSetActiveGroupThisFrame(driveGroup, CreateVarString(10, 'LITERAL_STRING', MyBoatName or 'My Boat'), 1, 0, 0, 0)
                if MyBoatCargo and promptCompleted(cargoPrompt) then
                    TriggerServerEvent('db-boats:OpenInventory', MyBoatId)
                end
                if promptCompleted(anchorPrompt) then
                    setAnchor(not IsAnchored)
                end
            end
        end

        Wait(sleep)
    end
end)

-----------------------------------------------------
-- Loot another player's boat cargo (shared inventories)
-----------------------------------------------------
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()

        if not InMenu and not IsEntityDead(ped) then
            local coords = GetEntityCoords(ped)
            local vehicle = Citizen.InvokeNative(0x52F45D033645181B, coords.x, coords.y, coords.z, Config.LootDistance, 0, 8194, Citizen.ResultAsInteger()) -- GetClosestVehicle

            if vehicle ~= 0 and vehicle ~= MyBoat and Citizen.InvokeNative(0x799CFC7C5B743B15, GetEntityModel(vehicle)) then -- IsThisModelABoat
                local boatId = Entity(vehicle).state.dbBoatId
                if boatId then
                    local nearDock = false
                    for _, dock in pairs(Config.Docks) do
                        if #(coords - dock.npc.coords) <= dock.promptDistance then
                            nearDock = true
                            break
                        end
                    end

                    if not nearDock then
                        sleep = 0
                        UiPromptSetActiveGroupThisFrame(lootGroup, CreateVarString(10, 'LITERAL_STRING', 'Loot Cargo'), 1, 0, 0, 0)
                        if promptCompleted(lootPrompt) then
                            TriggerServerEvent('db-boats:OpenInventory', boatId)
                        end
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

-----------------------------------------------------
-- Anchor watchdog: keep control of the boat while driving
-- and clear the remains-anchored flag when the anchor is up
-----------------------------------------------------
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()

        if MyBoat ~= 0 and DoesEntityExist(MyBoat) and GetPedInVehicleSeat(MyBoat, -1) == ped then
            sleep = 200
            if not NetworkHasControlOfEntity(MyBoat) then
                NetworkRequestControlOfEntity(MyBoat)
            elseif not IsAnchored then
                Citizen.InvokeNative(0x286771F3059A37A7, MyBoat, false) -- SetBoatRemainsAnchoredWhilePlayerIsDriver
            end
        end

        Wait(sleep)
    end
end)

-----------------------------------------------------
-- Boat blip + existence watchdog
-----------------------------------------------------
CreateThread(function()
    while true do
        if MyBoat ~= 0 then
            if DoesEntityExist(MyBoat) then
                missingTicks = 0
                local ped = PlayerPedId()
                if IsPedInVehicle(ped, MyBoat, false) then
                    if boatBlip then
                        RemoveBlip(boatBlip)
                        boatBlip = nil
                    end
                elseif not boatBlip then
                    boatBlip = Citizen.InvokeNative(0x23F74C2FDA6E7C61, 1664425300, MyBoat) -- BlipAddForEntity
                    SetBlipSprite(boatBlip, 62421675, true) -- blip_canoe
                    Citizen.InvokeNative(0x9CB1A1623062F402, boatBlip, MyBoatName or 'My Boat') -- SetBlipName
                end
            else
                missingTicks = missingTicks + 1
                if missingTicks >= 10 then
                    DbDebug('Boat entity missing, auto-parking')
                    TriggerServerEvent('db-boats:AutoStore', MyBoatId)
                    resetBoat()
                end
            end
        elseif boatBlip then
            RemoveBlip(boatBlip)
            boatBlip = nil
        end
        Wait(1000)
    end
end)

-----------------------------------------------------
-- Camera lighting for preview
-----------------------------------------------------
CreateThread(function()
    while true do
        if InMenu and menuLocation then
            local dock = Config.Docks[menuLocation.key]
            if dock then
                local c = dock.boat.coords
                Citizen.InvokeNative(0xD2D9E04C0DF927F4, c.x, c.y, c.z + 3, 13, 28, 46, 5.0, 10.0) -- DrawLightWithRange
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

-----------------------------------------------------
-- Character switch / resource stop cleanup
-----------------------------------------------------
RegisterNetEvent('vorp:SelectedCharacter', function()
    if InMenu then closeMenu() end
    if MyBoat ~= 0 then
        TriggerServerEvent('db-boats:AutoStore', MyBoatId)
        resetBoat()
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if MyBoat ~= 0 then
        TriggerServerEvent('db-boats:AutoStore', MyBoatId)
        if DoesEntityExist(MyBoat) then DeleteEntity(MyBoat) end
    end
    deletePreview()
    destroyCamera()
    for _, npc in pairs(DockNPCs) do
        if DoesEntityExist(npc) then DeleteEntity(npc) end
    end
    for _, blip in ipairs(locationBlips) do
        RemoveBlip(blip)
    end
    if boatBlip then RemoveBlip(boatBlip) end
    SetNuiFocus(false, false)
end)