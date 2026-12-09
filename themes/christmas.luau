-- RLibrary · themes/christmas.luau · v1.1.0
-- Same palette as before; particles now pull art from assets/.
-- Any image that fails to resolve falls back to a procedural circle.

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
		{kind = "fall", image = "asset://snowflake", count = 22, size = {8, 16},
			speed = {0.05, 0.12}, sway = 0.035, swaySpeed = {0.5, 1.2},
			spin = {-40, 40}, opacity = 0.85, color = "FFFFFF"},
		{kind = "fall", image = "asset://snowdot", count = 18, size = {3, 6},
			speed = {0.07, 0.15}, sway = 0.02, spin = {0, 0},
			opacity = 0.6, color = "FFFFFF"},
		{kind = "twinkle", image = "asset://star", count = 16, size = {5, 9},
			speed = {1.0, 2.4}, opacity = 0.9, color = "FFD700"},
		{kind = "blink", image = "asset://lantern", size = {14, 20},
			anchors = {{0.08, 0.14}, {0.5, 0.1}, {0.92, 0.14}},
			pulse = 1.8, opacity = 0.95, color = "FF2D3F"},
		{kind = "glow", pulse = 0.5, opacity = 0.28, thickness = 2, color = "FFD700"},
	}},
}
