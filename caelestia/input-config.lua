-- Input configuration generated from input.json
-- DO NOT EDIT MANUALLY - changes will be overwritten

return {
    -- Input. Hyprland 0.57 sensitivity is an adjustment in -1.0..1.0
    -- (0 = default speed, positive = faster).
    mouseSensitivity = 0.8,

    -- Touchpad sensitivity (same range as mouse)
    touchpadSensitivity = -0.5,

    -- Touchpad scroll speed
    touchpadScrollFactor = 1.5,

    -- Touchpad natural scrolling
    touchpadNaturalScroll = false,

    -- Touchpad disable while typing
    touchpadDisableTyping = false,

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
