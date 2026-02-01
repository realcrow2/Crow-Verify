-- Discord Verification System - Client Side
-- Improved version with better notifications and UI

local notificationQueue = {}
local isShowingNotification = false

-- Enhanced Notification System
function ShowNotification(message, color, duration)
    color = color or Config.Messages.verifiedColor or {0, 255, 0}
    duration = duration or 5000
    
    -- Add to queue
    table.insert(notificationQueue, {
        message = message,
        color = color,
        duration = duration,
        time = GetGameTimer()
    })
    
    ProcessNotificationQueue()
end

function ProcessNotificationQueue()
    if isShowingNotification or #notificationQueue == 0 then
        return
    end
    
    isShowingNotification = true
    local notification = table.remove(notificationQueue, 1)
    
    -- Native notification
    SetNotificationTextEntry("STRING")
    AddTextComponentString(notification.message)
    DrawNotification(false, true)
    
    -- Chat message
    TriggerEvent('chat:addMessage', {
        color = notification.color,
        multiline = false,
        args = {"Discord Verify", notification.message}
    })
    
    -- Wait for duration
    Citizen.CreateThread(function()
        Wait(notification.duration)
        isShowingNotification = false
        ProcessNotificationQueue()
    end)
end

-- Event Handlers
RegisterNetEvent('discord-verify:notify')
AddEventHandler('discord-verify:notify', function(message, color, duration)
    ShowNotification(message, color, duration)
end)

RegisterNetEvent('discord-verify:success')
AddEventHandler('discord-verify:success', function(message)
    ShowNotification(message or Config.Messages.verified, Config.Messages.verifiedColor, 6000)
end)

RegisterNetEvent('discord-verify:error')
AddEventHandler('discord-verify:error', function(message)
    ShowNotification(message or "❌ An error occurred", Config.Messages.errorColor, 6000)
end)

RegisterNetEvent('discord-verify:info')
AddEventHandler('discord-verify:info', function(message)
    ShowNotification(message, Config.Messages.infoColor, 5000)
end)

-- Auto-verify check on spawn
Citizen.CreateThread(function()
    while true do
        Wait(1000)
        if NetworkIsPlayerActive(PlayerId()) then
            -- Player is active, verification will be handled server-side
            break
        end
    end
end)

-- Startup
Citizen.CreateThread(function()
    Wait(2000)
    if Config.Debug then
        print("^2[Discord Verify]^0 Client script loaded!")
    end
end)
