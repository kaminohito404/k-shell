local vars = require("variables")

local path = os.getenv("HOME") .. "/.config/hypr/opacity-overrides.lua"
local overrides = {}

local ok, loaded = pcall(dofile, path)
if ok and type(loaded) == "table" then
    for class, value in pairs(loaded) do
        local num = tonumber(value)
        if num then
            overrides[class] = math.max(0.05, math.min(1.0, num))
        end
    end
end

local function fmt(value)
    return string.format("%.2f", value)
end

local function save()
    local file = io.open(path, "w")
    if not file then return end

    local keys = {}
    for class in pairs(overrides) do keys[#keys + 1] = class end
    table.sort(keys)

    file:write("-- Per-app opacity, managed by Hyprland. Do not edit while Hyprland runs.\n")
    file:write("return {\n")
    for _, class in ipairs(keys) do
        file:write(string.format("  [%q] = %s,\n", class, fmt(overrides[class])))
    end
    file:write("}\n")
    file:close()
end

local function apply_to_window(window, value)
    if not window then return end

    local selector = "address:" .. window.address
    local v = fmt(value)
    hl.dispatch(hl.dsp.window.set_prop({ prop = "opacity", value = v, window = selector }))
    hl.dispatch(hl.dsp.window.set_prop({ prop = "opacity_inactive", value = v, window = selector }))
end

local function apply_class(class, value)
    for _, window in ipairs(hl.get_windows()) do
        if window.class == class then apply_to_window(window, value) end
    end
end

local function get(class)
    return overrides[class] or vars.windowOpacity
end

local function set(class, value)
    value = math.max(0.05, math.min(1.0, value))
    overrides[class] = value
    save()
    apply_class(class, value)
end

local function reset(class)
    overrides[class] = nil
    save()
    apply_class(class, vars.windowOpacity)
end

local function apply_all()
    for _, window in ipairs(hl.get_windows()) do
        apply_to_window(window, get(window.class))
    end
end

hl.on("window.open", function(window)
    if not window then return end
    local value = overrides[window.class]
    if value then apply_to_window(window, value) end
end)

hl.on("window.class", function(window)
    if not window then return end
    local value = overrides[window.class]
    if value then apply_to_window(window, value) end
end)

return {
    get       = get,
    set       = set,
    reset     = reset,
    apply_all = apply_all,
    overrides = overrides,
}
