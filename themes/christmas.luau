-- RLibrary · themes/christmas.luau
-- Standalone drop-in theme. Save into themes/, then merge it at load time:
--   local extra = fetchModule("themes/christmas.luau")
--   themes.christmas = extra
-- Swap any particle for your own art with image = "rbxassetid://ID".

return {
	name = "Christmas",
	dark = {
		bg = "04100A", side = "081A11", card = "0C2416", line = "163A26",
		text = "FFFFFF", muted = "C6E8D2", faint = "9BC4AA",
		accent = "FF2D3F", accent2 = "FFD700",
		good = "22D97F", warn = "FFD700", bad = "FF2D3F", info = "5AA8FF",
	},
	light = {
		bg = "F3FBF6", side = "E4F3E9", card = "FFFFFF", line = "CFE6D8",
		text = "04190E", muted = "3B6049", faint = "668874",
		accent = "D31E32", accent2 = "A87000",
		good = "0A9A4C", warn = "A87000", bad = "D31E32", info = "1668C7",
	},
	fx = {layers = {
		{kind = "fall", count = 30, size = {3, 7}, speed = {0.05, 0.13}, sway = 0.035,
			swaySpeed = {0.5, 1.2}, spin = {-30, 30}, opacity = 0.75, color = "FFFFFF"},
		{kind = "twinkle", count = 22, size = {2, 4}, speed = {1.0, 2.4}, opacity = 0.8, color = "FFD700"},
		{kind = "blink", size = {8, 12}, anchors = {{0.08, 0.14}, {0.5, 0.1}, {0.92, 0.14}},
			pulse = 1.8, opacity = 0.9, color = "FF2D3F"},
		{kind = "glow", pulse = 0.5, opacity = 0.28, thickness = 2, color = "FFD700"},
	}},
}
