--[[
Caelestia Shell Integration for Wallpaper Manager
Add this to your ~/.config/caelestia/hypr-user.lua
]]

-- Wallpaper Manager Drawer Integration
local function setup_wallpaper_manager()
    -- Add drawer entry for wallpaper manager
    if Drawers and Drawers.addEntry then
        Drawers.addEntry({
            id = "wallpaper_manager",
            title = "Wallpapers",
            icon = "photo_library",
            component = "WallpaperManagerDrawer",
            position = 3  -- After dashboard, before settings
        })
    end
    
    -- Add keybind to open wallpaper manager
    hl.bind("SUPER", "W", function()
        -- Toggle wallpaper manager drawer
        hl.ipc_call("drawers", "toggle", "wallpaper_manager")
    end, "Open Wallpaper Manager")
    
    -- Add keybind for live wallpaper controls
    hl.bind("SUPER SHIFT", "W", function()
        hl.exec_cmd("cwl toggle")
    end, "Toggle Live Wallpaper")
    
    hl.bind("SUPER SHIFT", "N", function()
        hl.exec_cmd("cwl next")
    end, "Next Live Wallpaper")
    
    hl.bind("SUPER SHIFT", "P", function()
        hl.exec_cmd("cwl prev")
    end, "Previous Live Wallpaper")
    
    -- Add IPC commands for shell integration
    hl.ipc_register("wallpaper_manager_show", function()
        hl.ipc_call("drawers", "open", "wallpaper_manager")
    end)
    
    hl.ipc_register("wallpaper_manager_hide", function()
        hl.ipc_call("drawers", "close", "wallpaper_manager")
    end)
    
    hl.ipc_register("wallpaper_manager_toggle", function()
        hl.ipc_call("drawers", "toggle", "wallpaper_manager")
    end)
    
    -- Quick wallpaper setter from launcher
    hl.ipc_register("wallpaper_set", function(path)
        hl.exec_cmd("caelestia wallpaper set '" .. path .. "'")
    end)
    
    hl.ipc_register("live_wallpaper_set", function(path)
        hl.exec_cmd("cwl set '" .. path .. "'")
    end)
    
    -- Get wallpaper status for bar/widget
    hl.ipc_register("wallpaper_status", function()
        local handle = io.popen("cwl status 2>/dev/null")
        local result = handle:read("*a")
        handle:close()
        return result
    end)
end

-- Initialize on shell start
hl.on("hyprland.start", function()
    setup_wallpaper_manager()
    
    -- Auto-start live wallpaper daemon if enabled
    if Config.background.liveWallpaperEnabled then
        hl.exec_cmd("systemctl --user start live-wallpaper.service")
    end
end)

-- Cleanup on shell stop
hl.on("hyprland.stop", function()
    hl.exec_cmd("systemctl --user stop live-wallpaper.service")
end)

-- Export for use in other configs
return {
    setup = setup_wallpaper_manager
}