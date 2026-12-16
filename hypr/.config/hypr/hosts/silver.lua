-- silver: MacBook Air M1, Fedora Asahi

-- Mac-like trackpad acceleration, as a libinput custom curve: "<step> <p0> <p1> ...",
-- finger speed in (trackpad units/ms), output speed out (px/ms).
-- gain(v) = px moved per mm of finger travel, at finger speed v in mm/s.
local UNITS_PER_MM = 93  -- from libinput record
local function curve(gain)
    local points, step = 64, 12  -- libinput's maximum count; mm/s between points
    local out = { string.format("%.4f", step * UNITS_PER_MM / 1000) }
    for i = 0, points - 1 do
        local v = i * step
        out[#out + 1] = string.format("%.4f", gain(v) * v / 1000)
    end
    return table.concat(out, " ")
end

-- true:  libinput's adaptive pointer (averages speed), no scroll acceleration
-- false: the two custom curves below (speed is taken per event)
local SMOOTH_POINTER = false

-- Pointer: 3 px/mm when slow (screen 1:1 is 4.5), 5.5 at 50 mm/s, 9 at 100, 22 at 400.
-- Fitted to recorded use: precise work is 8-25 mm/s, normal moves 60-110
local pointer_curve = curve(function (v) return 3 + 27 * v^1.5 / (v^1.5 + 230^1.5) end)
-- Scroll: 8 when slow, rising towards 53 on fast flicks (then times scroll_factor).
-- libinput's unaccelerated default is about 10.5 at every speed
local scroll_curve  = curve(function (v) return 8 + 45 * v^2 / (v^2 + 250^2) end)

return {
    browser = "helium",
    scale   = "2",
    cm      = "srgb",
    dpi     = 192,  -- 96 * scale, for XWayland apps

    setup = function ()
        hl.device({
            name           = "apple-spi-trackpad",
            accel_profile  = SMOOTH_POINTER and "adaptive" or "custom " .. pointer_curve,
            sensitivity    = -0.3,  -- adaptive only: about 1:1 with the screen at normal speed
            scroll_points  = scroll_curve,
            natural_scroll = true,
        })
        hl.config({
            input = {
                -- Caps Lock = Escape; Windows-style modifiers:
                -- Option = Super, Command = Alt, right Option = Ctrl
                kb_options = "caps:escape,altwin:swap_alt_win,ctrl:ralt_rctrl",
                -- Key repeat: defaults are 25/s after 600 ms
                repeat_rate  = 50,
                repeat_delay = 250,
                touchpad = {
                    natural_scroll       = true,
                    scroll_factor        = 0.1,
                    tap_to_click         = false,
                    clickfinger_behavior = true,
                },
            },
        })

        -- Closing the lid suspends (logind); lock first
        hl.bind("switch:on:Apple SMC power/lid events", hl.dsp.exec_cmd("shell-system-lock"), { locked = true })
    end,
}
