--[[
Caelestia Live Wallpaper Configuration Integration
Add this to your ~/.config/caelestia/hypr-user.lua or create a new config file
]]

-- Add live wallpaper config to Caelestia
local live_wallpaper_config = {
    -- Enable live wallpaper system
    liveWallpaperEnabled = true,
    
    -- Default wallpaper source (relative to ~/Pictures/LiveWallpapers/ or absolute path)
    liveWallpaperSource = "",
    
    -- Auto-extract colors from video frames for Material You theming
    liveWallpaperAutoColor = true,
    
    -- Color update interval in milliseconds
    liveWallpaperColorInterval = 5000,
    
    -- Default volume (0.0 to 1.0)
    liveWallpaperVolume = 0.0,
    
    -- Loop playback
    liveWallpaperLoop = true,
    
    -- Shuffle playlist
    liveWallpaperShuffle = false,
    
    -- Wallpaper directory
    liveWallpaperDir = "~/Pictures/LiveWallpapers",
    
    -- Per-monitor settings (optional)
    liveWallpaperMonitors = {
        -- ["eDP-1"] = { source = "video1.mp4", volume = 0.5 },
        -- ["HDMI-A-1"] = { source = "video2.mp4", volume = 0.0 },
    }
}

-- Merge with existing config
if Config and Config.background then
    for k, v in pairs(live_wallpaper_config) do
        if Config.background[k] == nil then
            Config.background[k] = v
        end
    end
end

-- Add keybinds for live wallpaper control
local function add_live_wallpaper_keybinds()
    local binds = {
        -- Super + Shift + W: Toggle live wallpaper
        { mod = "SUPER SHIFT", key = "W", action = "live_wallpaper_toggle" },
        
        -- Super + Shift + N: Next wallpaper
        { mod = "SUPER SHIFT", key = "N", action = "live_wallpaper_next" },
        
        -- Super + Shift + P: Previous wallpaper
        { mod = "SUPER SHIFT", key = "P", action = "live_wallpaper_prev" },
        
        -- Super + Shift + Space: Play/Pause
        { mod = "SUPER SHIFT", key = "SPACE", action = "live_wallpaper_play_pause" },
        
        -- Super + Shift + Up/Down: Volume
        { mod = "SUPER SHIFT", key = "UP", action = "live_wallpaper_volume_up" },
        { mod = "SUPER SHIFT", key = "DOWN", action = "live_wallpaper_volume_down" },
    }
    
    for _, bind in ipairs(binds) do
        hl.bind(bind.mod, bind.key, function()
            -- These will be handled by the shell IPC
            hl.exec_cmd("cwl " .. bind.action:gsub("_", "-"))
        end)
    end
end

-- Register IPC commands for shell integration
local function register_ipc_commands()
    hl.ipc_register("live_wallpaper_toggle", function()
        hl.exec_cmd("cwl toggle")
    end)
    
    hl.ipc_register("live_wallpaper_next", function()
        hl.exec_cmd("cwl next")
    end)
    
    hl.ipc_register("live_wallpaper_prev", function()
        hl.exec_cmd("cwl prev")
    end)
    
    hl.ipc_register("live_wallpaper_play_pause", function()
        hl.exec_cmd("cwl toggle")
    end)
    
    hl.ipc_register("live_wallpaper_volume_up", function()
        -- Get current volume and increase
        hl.exec_cmd("cwl volume 0.1") -- This would need current volume tracking
    end)
    
    hl.ipc_register("live_wallpaper_volume_down", function()
        hl.exec_cmd("cwl volume 0.0")
    end)
    
    hl.ipc_register("live_wallpaper_set", function(path)
        hl.exec_cmd("cwl set " .. path)
    end)
    
    hl.ipc_register("live_wallpaper_status", function()
        local handle = io.popen("cwl status")
        local result = handle:read("*a")
        handle:close()
        return result
    end)
end

-- Initialize on shell start
hl.on("hyprland.start", function()
    add_live_wallpaper_keybinds()
    register_ipc_commands()
    
    -- Auto-start daemon if enabled
    if Config.background.liveWallpaperEnabled then
        hl.exec_cmd("systemctl --user start live-wallpaper.service")
    end
end)

-- Cleanup on shell stop
hl.on("hyprland.stop", function()
    hl.exec_cmd("systemctl --user stop live-wallpaper.service")
end)

return live_wallpaper_config