-- RLibrary · themes/aquarium.luau · v1.1.0
-- Living tank with its own tuning panel. Controls appear in Settings only while
-- this theme is active, exactly like Glass Distortion appears only for liquidglass.
--
-- target ops:
--   {op="setter", name="fxSpeed"|"fxIntensity"}      live, no rebuild
--   {op="count",  kind="school"|"float", base=N}     redistributes total across layers
--   {op="param",  kind="water", param="shafts"}      patches every matching layer
--                                                    scale = multiplier, on/off for toggles

return {
	name = "Aquarium",
	gradient = {colors = {"0A3A4C", "04202B", "010A0F"}, rotation = 90},
	dark = {
		bg = "03151C", side = "06202B", card = "0A2C3A", line = "12475C",
		text = "FFFFFF", muted = "BFE6F2", faint = "8FC4D8",
		accent = "00D5FF", accent2 = "FF7A4D",
		good = "2BD97F", warn = "FFC53D", bad = "FF3B4E", info = "00D5FF",
	},
	light = {
		bg = "F2FAFD", side = "E3F2F8", card = "FFFFFF", line = "CBE3EC",
		text = "041A22", muted = "3A6472", faint = "66909E",
		accent = "0091B5", accent2 = "D1552E",
		good = "0A9A4C", warn = "A87000", bad = "D31E32", info = "0091B5",
	},

	controls = {
		{key = "population", label = "Fish Population", kind = "slider", min = 0, max = 24, default = 12,
			desc = "Fish distributed across all three schools.",
			target = {op = "count", kind = "school"}},
		{key = "flow", label = "Water Flow", kind = "slider", min = 25, max = 200, default = 100,
			desc = "Current strength — drives every animation.",
			target = {op = "setter", name = "fxSpeed"}},
		{key = "density", label = "Effect Density", kind = "slider", min = 0, max = 100, default = 70,
			desc = "Visibility of water, bubbles and glow.",
			target = {op = "setter", name = "fxIntensity"}},
		{key = "bubbles", label = "Bubbles", kind = "slider", min = 0, max = 40, default = 18,
			desc = "Rising bubble count.",
			target = {op = "count", kind = "float"}},
		{key = "shafts", label = "Light Shafts", kind = "slider", min = 0, max = 12, default = 5,
			desc = "Angled sunbeams cutting through the water.",
			target = {op = "param", kind = "water", param = "shafts"}},
		{key = "turbulence", label = "Water Turbulence", kind = "slider", min = 0, max = 60, default = 22,
			desc = "How far the water bands drift.",
			target = {op = "param", kind = "water", param = "amplitude", scale = 0.001}},
		{key = "caustics", label = "Caustic Bands", kind = "toggle", default = true,
			desc = "Soft moving light bands across the tank.",
			target = {op = "param", kind = "water", param = "opacity", on = 0.11, off = 0}},
		{key = "kelp", label = "Kelp Sway", kind = "slider", min = 0, max = 20, default = 7,
			desc = "Degrees the plants lean with the current.",
			target = {op = "param", kind = "sway", param = "angle"}},
		{key = "ripples", label = "Ripple Rate", kind = "slider", min = 0, max = 200, default = 50,
			desc = "Ambient rings per minute.",
			target = {op = "param", kind = "ripple", param = "rate", scale = 0.01}},
		{key = "skittish", label = "Skittishness", kind = "slider", min = 0, max = 100, default = 45,
			desc = "How hard fish dart away when clicked.",
			target = {op = "param", kind = "school", param = "fleeBoost", scale = 0.08}},
	},

	fx = {layers = {
		{kind = "water", bands = 6, shafts = 5, speed = 0.22, amplitude = 0.022,
			opacity = 0.11, shaftOpacity = 0.075, color = "00D5FF", shaftColor = "BFE6F2"},

		{kind = "float", image = "assets/bubble.png", count = 18, size = {4, 13},
			speed = {0.05, 0.13}, sway = 0.022, swaySpeed = {0.6, 1.4},
			spin = {0, 0}, opacity = 0.38, color = "BFE6F2"},

		{kind = "ripple", rate = 0.5, size = {44, 96}, opacity = 0.18, color = "BFE6F2"},

		{kind = "school", image = "assets/fish.png", count = 5, size = {24, 36},
			speed = {0.055, 0.10}, turnRate = 0.9, fleeTime = 0.9, fleeBoost = 3.6,
			fleeRadius = 0.24, avoidRadius = 0.15, opacity = 0.95, color = "FFB35C"},

		{kind = "school", image = "assets/fish.png", count = 3, size = {38, 54},
			speed = {0.04, 0.075}, turnRate = 0.6, fleeTime = 1.1, fleeBoost = 3.0,
			fleeRadius = 0.28, avoidRadius = 0.18, opacity = 0.92, color = "00D5FF"},

		{kind = "school", image = "assets/fish.png", count = 4, size = {16, 24},
			speed = {0.08, 0.14}, turnRate = 1.4, fleeTime = 0.7, fleeBoost = 4.2,
			fleeRadius = 0.20, avoidRadius = 0.12, opacity = 0.9, color = "FF6FA5"},

		{kind = "sway", image = "assets/kelp.png",
			anchors = {{0.05, 1.02}, {0.14, 1.02}, {0.86, 1.02}, {0.95, 1.02}},
			width = {26, 42}, height = {96, 156}, angle = 7, speed = 0.45,
			opacity = 0.5, color = "1E7A5A"},

		{kind = "glow", pulse = 0.35, opacity = 0.24, thickness = 2, color = "00D5FF"},
	}},
}
