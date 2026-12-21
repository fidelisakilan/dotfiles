-- violet: desktop, Arch Linux
-- Monitor: AOC Q27GAZDV, 27" 2560x1440 240 Hz (DP-3)
return {
    browser = "helium-browser",
    files   = "nautilus --new-window",
    mode    = "2560x1440@240",
    scale   = "1.25",
    cm      = "edid",  -- maps sRGB into the panel's ~P3 gamut using its EDID primaries
    bitdepth = 10,  -- edid counts as wide gamut; Hyprland warns below 10-bit
    dpi     = 120,  -- 96 * scale, for XWayland apps
}
