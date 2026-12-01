-- User variables for Hyprland
-- This file is generated from input.json via the settings app
-- DO NOT EDIT MANUALLY - changes will be overwritten

local home = os.getenv("HOME")
local config_path = home .. "/.config/caelestia/input-config.lua"

local function load_config()
    local f = io.open(config_path)
    if f then
        f:close()
        return require("input-config")
    end
    return nil
end

local config = load_config()

return {
    -- Input. Hyprland 0.57 sensitivity is an adjustment in -1.0..1.0
    -- (0 = default speed, positive = faster).
    mouseSensitivity = config and config.mouseSensitivity or 0.4,

    -- Touchpad sensitivity (same range as mouse)
    touchpadSensitivity = config and config.touchpadSensitivity or 0.4,

    -- Touchpad scroll speed
    touchpadScrollFactor = config and config.touchpadScrollFactor or 0.3,

    -- Touchpad natural scrolling
    touchpadNaturalScroll = config and config.touchpadNaturalScroll ~= nil and config.touchpadNaturalScroll or true,

    -- Touchpad disable while typing
    touchpadDisableTyping = config and config.touchpadDisableWhileTyping ~= nil and config.touchpadDisableWhileTyping or true,

    -- Gaming mouse: user preference set to 0.7 (Hyprland -1..1 trim).
    -- Raw/no-accel profile kept for a clean, linear feel.
    -- Applied per-device in hypr-user.lua so the touchpad stays untouched.
    gamingMouseSensitivity = 0.7,
    gamingMouseAccelProfile = "flat",

    -- Volume: allow KDE-style over-amplification up to 150%
    volumeMax = 170,

    -- Default browser for SUPER + W
    browser = "zen-browser",
}