-- violet: desktop, Arch Linux
-- Monitor: AOC Q27GAZDV, 27" 2560x1440 240 Hz (DP-3)
return {
    browser = "helium-browser",
    files   = "nautilus --new-window",
    mode    = "2560x1440@240",
    scale   = "1.25",
    cm      = "srgb",  -- sRGB output instead of the panel's ~P3 gamut
    bitdepth = 8,
    dpi     = 120,  -- 96 * scale, for XWayland apps
}
