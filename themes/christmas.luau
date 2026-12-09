-- RLibrary · themes/christmas.luau · v2.1.0
-- Three-depth snowfall, warm bokeh, a sagging light garland, scattered gold sparkles.
-- Snow reads assets/snowflake.png; every other image is generated locally when absent.
-- Sparkles use blink anchors because twinkle is a procedural-only layer.

return {
	name = "Christmas",
	dark = {
		bg = "04120C", side = "081E14", card = "0C2A1B", line = "17422C",
		text = "FFFFFF", muted = "C8E9D6", faint = "9CC7AE",
		accent = "FF3B47", accent2 = "FFD24A",
		good = "2BD97F", warn = "FFD24A", bad = "FF3B47", info = "5AA8FF",
	},
	light = {
		bg = "F4FBF6", side = "E6F4EB", card = "FFFFFF", line = "CFE6D8",
		text = "06190F", muted = "3C6049", faint = "668874",
		accent = "D31E32", accent2 = "A87000",
		good = "0A9A4C", warn = "A87000", bad = "D31E32", info = "1668C7",
	},
	fx = {layers = {
		-- depth 1: far, tiny, slow, faint
		{kind = "fall", image = "assets/snowdot.png", count = 20, size = {2, 4},
			speed = {0.030, 0.055}, sway = 0.014, swaySpeed = {0.4, 0.9},
			spin = {0, 0}, opacity = 0.32, color = "FFFFFF"},

		-- depth 2: mid crystals
		{kind = "fall", image = "assets/snowflake.png", count = 14, size = {6, 11},
			speed = {0.060, 0.105}, sway = 0.030, swaySpeed = {0.5, 1.1},
			spin = {-35, 35}, opacity = 0.70, color = "FFFFFF"},

		-- depth 3: near, large, fast, bright
		{kind = "fall", image = "assets/snowflake.png", count = 6, size = {15, 23},
			speed = {0.125, 0.200}, sway = 0.052, swaySpeed = {0.35, 0.75},
			spin = {-60, 60}, opacity = 0.92, color = "FFFFFF"},

		-- warm out-of-focus discs drifting up
		{kind = "float", image = "assets/bokeh.png", count = 5, size = {18, 32},
			speed = {0.014, 0.030}, sway = 0.020, swaySpeed = {0.25, 0.5},
			spin = {0, 0}, opacity = 0.16, color = "FFD24A"},

		-- fine embers rising
		{kind = "float", image = "assets/ember.png", count = 8, size = {3, 6},
			speed = {0.030, 0.065}, sway = 0.026, swaySpeed = {0.6, 1.3},
			spin = {0, 0}, opacity = 0.48, color = "FFB347"},

		-- gold sparkles, two interleaved rhythms
		{kind = "blink", image = "assets/star.png", size = {6, 10},
			anchors = {{0.12, 0.22}, {0.30, 0.62}, {0.48, 0.30},
				{0.66, 0.70}, {0.84, 0.26}, {0.94, 0.58}},
			pulse = 1.15, opacity = 0.88, color = "FFD24A"},
		{kind = "blink", image = "assets/star.png", size = {5, 9},
			anchors = {{0.20, 0.44}, {0.38, 0.18}, {0.56, 0.56},
				{0.72, 0.34}, {0.88, 0.74}, {0.06, 0.66}},
			pulse = 2.35, opacity = 0.80, color = "FFE9A0"},

		-- garland: three interleaved colour runs along a sagging curve
		{kind = "blink", image = "assets/bulb.png", size = {11, 14},
			anchors = {{0.08, 0.052}, {0.35, 0.093}, {0.65, 0.093}, {0.92, 0.052}},
			pulse = 1.6, opacity = 0.95, color = "FF3B47"},
		{kind = "blink", image = "assets/bulb.png", size = {11, 14},
			anchors = {{0.17, 0.072}, {0.45, 0.100}, {0.75, 0.082}},
			pulse = 2.1, opacity = 0.95, color = "FFD24A"},
		{kind = "blink", image = "assets/bulb.png", size = {11, 14},
			anchors = {{0.26, 0.086}, {0.55, 0.099}, {0.84, 0.068}},
			pulse = 1.3, opacity = 0.90, color = "2BD97F"},

		-- slow gold light pass
		{kind = "sweep", speed = 0.055, opacity = 0.07, width = 0.62, color = "FFD24A"},

		-- breathing gold rim
		{kind = "glow", pulse = 0.45, opacity = 0.30, thickness = 2, color = "FFD24A"},
	}},
}
