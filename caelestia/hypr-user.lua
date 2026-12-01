-- Custom: peek at desktop / minimize-restore active window
-- Super + H : hide current window into special:minimized (desktop dikho)
--            dobara dabao : usi window ko wapas lao

local vars = require("hypr-vars")

-- Connected gaming mouse: Valorant-jaisa raw feel (no acceleration, low sens).
-- Global mouseSensitivity touchpad/duusre devices ke liye waise hi rehta hai.
hl.device({
    name          = "instant-inphic-pg1-gamingmouse",
    sensitivity   = vars.gamingMouseSensitivity,
    accel_profile = vars.gamingMouseAccelProfile,
})

local minimized = nil

local function find_window(address)
    for _, w in ipairs(hl.get_windows() or {}) do
        if w.address == address then
            return w
        end
    end
    return nil
end

function peek_desktop()
    if minimized then
        if find_window(minimized.address) then
            hl.dispatch(hl.dsp.window.move({
                window   = "address:" .. minimized.address,
                workspace = minimized.workspace,
                follow   = true,
            }))
        end
        minimized = nil
        return
    end

    local win = hl.get_active_window()
    if not win then
        return
    end

    minimized = {
        address   = win.address,
        workspace = win.workspace and win.workspace.name or "1",
    }

    hl.dispatch(hl.dsp.window.move({
        window    = "address:" .. win.address,
        workspace = "special:minimized",
        follow    = false,
    }))
end

hl.bind("SUPER + H", peek_desktop)
