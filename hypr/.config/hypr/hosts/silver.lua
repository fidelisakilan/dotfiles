-- silver: MacBook Air M1, Fedora Asahi
return {
    browser = "helium",
    scale   = "1.666667",
    cm      = "srgb",
    dpi     = 160,  -- 96 * scale, for XWayland apps

    setup = function ()
        hl.device({
            name           = "apple-spi-trackpad",
            accel_profile  = "adaptive",
            natural_scroll = true,
        })
        hl.config({
            input = {
                -- Windows-style modifiers: left Cmd = Alt, left Option = Super,
                -- right Cmd = Alt, right Option = Ctrl, Caps Lock = Escape
                kb_options = "altwin:swap_alt_win,ctrl:ralt_rctrl,caps:escape",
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
