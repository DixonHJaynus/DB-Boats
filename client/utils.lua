Core = exports.vorp_core:GetCore()

function DbNotify(msg, time)
    Core.NotifyRightTip(msg, time or 4000)
end

function DbDebug(msg)
    if Config.Debug then
        print('[DB-Boats] ' .. tostring(msg))
    end
end

function DbLoadModel(model)
    if not IsModelValid(model) then return false end
    if HasModelLoaded(model) then return true end

    RequestModel(model, false)
    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(model) do
        if GetGameTimer() > timeout then return false end
        Wait(10)
    end
    return true
end

function DbGetControl(entity)
    if not DoesEntityExist(entity) then return false end
    if NetworkHasControlOfEntity(entity) then return true end

    NetworkRequestControlOfEntity(entity)
    local timeout = GetGameTimer() + 5000
    while not NetworkHasControlOfEntity(entity) do
        if GetGameTimer() > timeout then return false end
        Wait(10)
    end
    return true
end