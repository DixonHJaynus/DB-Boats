local RESOURCE = GetCurrentResourceName()
local CURRENT = GetResourceMetadata(RESOURCE, 'version', 0) or 'unknown'

local function versionNumber(v)
    local a, b, c = tostring(v):match('^(%d+)%.(%d+)%.(%d+)')
    if not a then return nil end
    return tonumber(a) * 10000 + tonumber(b) * 100 + tonumber(c)
end

CreateThread(function()
    local cfg = Config.VersionCheck
    if not cfg or not cfg.enabled then
        print(('^2[%s]^7 Version %s (version check disabled)'):format(RESOURCE, CURRENT))
        return
    end

    PerformHttpRequest(cfg.url, function(status, body)
        if status ~= 200 or not body or body == '' then
            print(('^3[%s]^7 Version check failed (HTTP %s). Running version %s. Check for updates manually: %s')
                :format(RESOURCE, tostring(status), CURRENT, cfg.repo))
            return
        end

        local latest = body:match('<(%d+%.%d+%.%d+)>') or body:match('(%d+%.%d+%.%d+)')
        if not latest then
            print(('^3[%s]^7 Could not read a version from %s. Running version %s.')
                :format(RESOURCE, cfg.url, CURRENT))
            return
        end

        local cur, new = versionNumber(CURRENT), versionNumber(latest)
        if cur and new and new < cur then
            print(('^4[%s]^7 Version %s is ahead of the latest release (%s) — development build?')
                :format(RESOURCE, CURRENT, latest))
        elseif latest ~= CURRENT and (not cur or not new or new > cur) then
            print(('^3[%s]^7 Version %s is outdated — latest release is %s. Download the update: %s')
                :format(RESOURCE, CURRENT, latest, cfg.repo))
        else
            print(('^2[%s]^7 Version %s — up to date.'):format(RESOURCE, CURRENT))
        end
    end, 'GET')
end)