-- Window -> workspace routing.
-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
hl.window_rule({ match = { class = "^(firefox)$" },             workspace = "1" })
hl.window_rule({ match = { class = "^(brave-browser)$" },       workspace = "1" })
hl.window_rule({ match = { class = "^(chromium)$" },            workspace = "2" })
hl.window_rule({ match = { class = "^(org.keepassxc.KeePassXC)$" }, workspace = "3" })
hl.window_rule({ match = { class = "^(com.mitchellh.ghostty)$" }, workspace = "6" })
hl.window_rule({ match = { class = "^(kitty)$" },               workspace = "6" })
hl.window_rule({ match = { class = "^(jetbrains-idea)$" },      workspace = "7" })
hl.window_rule({ match = { class = "^(spotify)$" },             workspace = "8" })

-- Tight gaps for the small laptop screen (CachyOS default: 3 / 8).
hl.config({ general = { gaps_in = 1, gaps_out = 2 } })
