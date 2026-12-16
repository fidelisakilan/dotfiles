-- silver: MacBook Air M1, Fedora Asahi
return {
    browser = "helium",
    files   = "ghostty --class=local.nnn -e env NNN_PLUG='y:clippath;Y:clipfile' nnn",
    scale   = "2",
    cm      = "srgb",
    dpi     = 192,  -- 96 * scale, for XWayland apps

    setup = function ()
        hl.device({
            name           = "apple-spi-trackpad",
            accel_profile  = "adaptive",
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

        -- Unlock KWallet with the login password (saved browser and gh logins)
        hl.on("hyprland.start", function ()
            hl.exec_cmd("test -x /usr/libexec/pam_kwallet_init && /usr/libexec/pam_kwallet_init")
        end)

        -- Closing the lid suspends (logind); lock first
        hl.bind("switch:on:Apple SMC power/lid events", hl.dsp.exec_cmd("shell-system-lock"), { locked = true })

        -- No Print key: Ctrl+Super+3 whole screen, 4 region, 5 region to clipboard
        local shot = "~/.config/hypr/scripts/screenshot.sh"
        hl.bind("CTRL + SUPER + 3", hl.dsp.exec_cmd(shot .. " output"))
        hl.bind("CTRL + SUPER + 4", hl.dsp.exec_cmd(shot))
        hl.bind("CTRL + SUPER + 5", hl.dsp.exec_cmd(shot .. " clip"))
    end,
}
