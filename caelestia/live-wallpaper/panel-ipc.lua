--[[
Caelestia Wallpaper Manager Panel - IPC Registration
Add this to your ~/.config/caelestia/hypr-user.lua
]]

-- Register Wallpaper Manager Panel IPC
local function setup_wallpaper_manager_panel()
    -- Show panel
    hl.ipc_register("wallpaper_manager_show", function()
        -- Create/show the panel via QML
        -- This requires the panel to be registered in the shell
        hl.exec_cmd("qs -c caelestia ipc call wallpaper_manager_panel show")
    end)
    
    -- Hide panel
    hl.ipc_register("wallpaper_manager_hide", function()
        hl.exec_cmd("qs -c caelestia ipc call wallpaper_manager_panel hide")
    end)
    
    -- Toggle panel
    hl.ipc_register("wallpaper_manager_toggle", function()
        hl.exec_cmd("qs -c caelestia ipc call wallpaper_manager_panel toggle")
    end)
    
    -- Quick actions
    hl.ipc_register("wallpaper_set_static", function(path)
        hl.exec_cmd("caelestia wallpaper set '" .. path .. "'")
    end)
    
    hl.ipc_register("wallpaper_set_live", function(path)
        hl.exec_cmd("cwl set '" .. path .. "'")
    end)
    
    hl.ipc_register("wallpaper_next_live", function()
        hl.exec_cmd("cwl next")
    end)
    
    hl.ipc_register("wallpaper_prev_live", function()
        hl.exec_cmd("cwl prev")
    end)
    
    hl.ipc_register("wallpaper_toggle_live", function()
        hl.exec_cmd("cwl toggle")
    end)
    
    hl.ipc_register("wallpaper_scan", function()
        hl.exec_cmd("cwl scan")
        -- Refresh panel if open
        hl.exec_cmd("qs -c caelestia ipc call wallpaper_manager_panel refresh")
    end)
end

-- Keybinds for quick access
local function setup_keybinds()
    -- Super + W: Open wallpaper manager panel
    hl.bind("SUPER", "W", function()
        hl.ipc_call("wallpaper_manager_toggle")
    end, "Toggle Wallpaper Manager")
    
    -- Super + Shift + W: Toggle live wallpaper
    hl.bind("SUPER SHIFT", "W", function()
        hl.exec_cmd("cwl toggle")
    end, "Toggle Live Wallpaper")
    
    -- Super + Shift + N/P: Next/Previous live wallpaper
    hl.bind("SUPER SHIFT", "N", function()
        hl.exec_cmd("cwl next")
    end, "Next Live Wallpaper")
    
    hl.bind("SUPER SHIFT", "P", function()
        hl.exec_cmd("cwl prev")
    end, "Previous Live Wallpaper")
    
    -- Super + Shift + Space: Play/Pause live wallpaper
    hl.bind("SUPER SHIFT", "SPACE", function()
        hl.exec_cmd("cwl toggle")
    end, "Play/Pause Live Wallpaper")
end

-- Initialize
hl.on("hyprland.start", function()
    setup_wallpaper_manager_panel()
    setup_keybinds()
    
    -- Auto-start live wallpaper daemon if enabled
    if Config.background.liveWallpaperEnabled then
        hl.exec_cmd("systemctl --user start live-wallpaper.service")
    end
end)

hl.on("hyprland.stop", function()
    hl.exec_cmd("systemctl --user stop live-wallpaper.service")
end)

return {
    setup_panel = setup_wallpaper_manager_panel,
    setup_keybinds = setup_keybinds
}