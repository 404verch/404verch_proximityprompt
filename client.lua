local ESX
local QBCore

local JobName = ''
local GangName = ''
local prompts = {}

local RESOURCE_NAME = GetCurrentResourceName()
local RES_TAG       = ('[%s]'):format(RESOURCE_NAME)

local defaultdata = {
    name       = 'testprompt',
    objecttext = 'World',
    actiontext = 'Interact with something',
    holdtime   = 0, 
    key        = 'E',
    params     = {},
    usage      = function(data)
        print(('%s used with params: %s'):format(
            RES_TAG,
            json and json.encode(data) or 'json lib missing'
        ))
    end,
    drawdist   = 3.0,
    usagedist  = 1.5,
}

Config = Config or {}
Config.Defaults = Config.Defaults or { drawdist = 3.0, usagedist = 1.5, holdtime = 0, offsetZ = 0.95 }
Config.Keys = Config.Keys or {
    E = 38, F = 23, G = 47, H = 74,
    Q = 44, R = 45, X = 73,
}
Config.RefreshRate = Config.RefreshRate or 0

CreateThread(function()
    if GetResourceState('qb-core') ~= 'missing' then
        pcall(function()
            QBCore = exports['qb-core']:GetCoreObject()
        end)

        if QBCore then
            local PlayerData = QBCore.Functions.GetPlayerData()
            if PlayerData and PlayerData.job then
                JobName = PlayerData.job.name
            end
            if PlayerData and PlayerData.gang then
                GangName = PlayerData.gang.name
            end

            RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
                JobName = JobInfo.name
            end)

            RegisterNetEvent('QBCore:Client:OnGangUpdate', function(GangInfo)
                GangName = GangInfo.name
            end)

            RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
                local newData = QBCore.Functions.GetPlayerData()
                if newData.job then JobName = newData.job.name end
                if newData.gang then GangName = newData.gang.name end
            end)
        end
    end

    if GetResourceState('es_extended') ~= 'missing' then
        if not ESX then
            pcall(function()
                ESX = exports['es_extended']:getSharedObject()
            end)
        end

        if not ESX then
            while not ESX do
                TriggerEvent('esx:getSharedObject', function(obj)
                    ESX = obj
                end)
                Wait(0)
            end
        end

        if ESX then
            local PlayerData = ESX.GetPlayerData and ESX.GetPlayerData() or ESX.PlayerData
            if PlayerData and PlayerData.job then
                JobName = PlayerData.job.name
            end

            RegisterNetEvent('esx:setJob', function(Job)
                JobName = Job.name
            end)

            RegisterNetEvent('esx:playerLoaded', function(newData)
                JobName = newData.job.name
            end)
        end
    end
end)

local function GetSubFunctions(name)
    local subfuncs = {}

    function subfuncs:Remove()
        prompts[name] = nil
    end

    function subfuncs:Delete()
        prompts[name] = nil
    end

    function subfuncs:Update(values)
        local p = prompts[name]
        if not p then return end

        for k, v in pairs(values) do
            if k == 'key' then
                p.key = tostring(v):upper()
            elseif
                k ~= 'left'
                and k ~= 'top'
                and k ~= 'isbeingpressed'
                and k ~= 'holding'
                and k ~= 'visible'
                and k ~= 'timeheld'
            then
                p[k] = v
            end
        end
    end

    return subfuncs
end

---@param data table
---@return table subFunctions
function AddNewPrompt(data)
    if not data then
        data = {}
    end

    if not data.name or data.name == '' then
        print(('%s [ERROR] AddNewPrompt called without a valid "name"'):format(RES_TAG))
        return {}
    end

    for k, v in pairs(defaultdata) do
        if data[k] == nil then
            data[k] = v
        end
    end

    data.timeheld       = 0
    data.visible        = false
    data.key            = tostring(data.key or 'E'):upper()
    data.isbeingpressed = false
    data.holding        = false
    data.left           = 0
    data.top            = 0
    data.enabled        = data.enabled ~= false

    

    -- Apply defaults from Config.Defaults (if present)
    data.drawdist  = data.drawdist  or (Config.Defaults and Config.Defaults.drawdist)  or defaultdata.drawdist
    data.usagedist = data.usagedist or (Config.Defaults and Config.Defaults.usagedist) or defaultdata.usagedist
    data.holdtime  = data.holdtime  or (Config.Defaults and Config.Defaults.holdtime)  or defaultdata.holdtime
if not data.offset or type(data.offset) ~= 'vector3' then
        data.offset = vector3(0.0, 0.0, (Config.Defaults and Config.Defaults.offsetZ) or 0.95)
    end

    if data.position then
        data.position = vector3(data.position.x, data.position.y, data.position.z) + data.offset
    end

    if data.entity then
        if not DoesEntityExist(data.entity) then
            print(('%s [ERROR] AddNewPrompt "%s": entity does not exist'):format(RES_TAG, tostring(data.name)))
            return {}
        end
    end

    if not Config.Keys[data.key] then
        print(('%s [ERROR] AddNewPrompt "%s": invalid key "%s" (missing from Config.Keys)'):format(RES_TAG, tostring(data.name), tostring(data.key)))
        return {}
    end

    if prompts[data.name] then
        print(('%s [WARN] Prompt "%s" already exists; overwriting'):format(RES_TAG, tostring(data.name)))
    end

    prompts[data.name] = data

    return GetSubFunctions(data.name)
end

exports('AddNewPrompt', AddNewPrompt)

---@param name string
function RemovePrompt(name)
    if prompts[name] then
        prompts[name] = nil
    end
end
exports('RemovePrompt', RemovePrompt)

---@param name string
---@param values table
function UpdatePrompt(name, values)
    local p = prompts[name]
    if not p then return end
    GetSubFunctions(name):Update(values)
end
exports('UpdatePrompt', UpdatePrompt)

---@param name string
---@param state boolean
function SetPromptEnabled(name, state)
    local p = prompts[name]
    if not p then return end
    p.enabled = state and true or false
end
exports('SetPromptEnabled', SetPromptEnabled)

SetNuiFocus(false, false)

local lastUpdate = GetGameTimer()

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local plrpos = GetEntityCoords(ped)

        local nearestName, nearestPrompt
        local nearestDist = math.huge
        local sx, sy

        for name, v in pairs(prompts) do
            if v.enabled ~= false then
                local position = v.position
                if v.entity and not v.position and DoesEntityExist(v.entity) then
                    position = GetOffsetFromEntityInWorldCoords(v.entity, v.offset.x, v.offset.y, v.offset.z)
                end

                if position then
                    local dist = #(plrpos - position)

                    if dist < (v.drawdist or defaultdata.drawdist) and dist < nearestDist then
                        if not v.canuse or v.canuse() then
                            if
                                (v.job == nil or JobName == v.job)
                                and (v.gang == nil or GangName == v.gang)
                            then
                                local onScreen, x, y = GetScreenCoordFromWorldCoord(position.x, position.y, position.z)
                                if onScreen then
                                    nearestName   = name
                                    nearestPrompt = v
                                    nearestDist   = dist
                                    sx, sy        = x, y
                                end
                            end
                        end
                    end
                end
            end
        end

        if not nearestPrompt then
            SendNUIMessage({ action = 'hide' })
            lastUpdate = GetGameTimer()
            Wait(150)
        else
            local v         = nearestPrompt
            local keyControl = Config.Keys[v.key] or 38
            local usagedist  = v.usagedist or defaultdata.usagedist
            local canUse     = nearestDist <= usagedist
            local holdtime   = v.holdtime or 0
            local progress   = 0.0
            local now        = GetGameTimer()
            local dt         = now - lastUpdate
            lastUpdate       = now

            if canUse then
                if holdtime > 0 then
                    if IsControlPressed(0, keyControl) then
                        v.timeheld = (v.timeheld or 0) + dt
                        progress = math.min(1.0, v.timeheld / holdtime)

                        if progress >= 1.0 then
                            v.timeheld = 0
                            if v.usage then
                                local ok, err = pcall(v.usage, v.params or {}, GetSubFunctions(nearestName))
                                if not ok then
                                    print(('%s usage error for "%s": %s'):format(
                                        RES_TAG,
                                        tostring(nearestName),
                                        err
                                    ))
                                end
                            end
                        end
                    else
                        v.timeheld = 0
                    end
                else
                    if IsControlJustPressed(0, keyControl) then
                        if v.usage then
                            local ok, err = pcall(v.usage, v.params or {}, GetSubFunctions(nearestName))
                            if not ok then
                                print(('%s usage error for "%s": %s'):format(
                                    RES_TAG,
                                    tostring(nearestName),
                                    err
                                ))
                            end
                        end
                    end
                end
            else
                v.timeheld = 0
            end

            local scale = 1.0
            if nearestDist > 0.5 then
                scale = (1.0 / nearestDist)
                if scale > 1.0 then scale = 1.0 end
                if scale < 0.5 then scale = 0.5 end
            end

            SendNUIMessage({
                action     = 'show',
                key        = v.key,
                objecttext = v.objecttext or '',
                actiontext = v.actiontext or '',
                canUse     = canUse,
                hold       = holdtime > 0,
                progress   = progress,
                x          = sx,
                y          = sy,
                scale      = scale,
            })

            Wait(Config.RefreshRate)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RESOURCE_NAME then return end
    prompts = {}
    SendNUIMessage({ action = 'hide' })
            lastUpdate = GetGameTimer()
end)
