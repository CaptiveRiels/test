-- RLibrary · themes/aquarium.luau · v1.2.0
-- Background is now PNG textures: water light, tileable caustics, god rays, vignette.
-- Water bands / hard-edged shafts removed — the textures do that job better.

return {
	name = "Aquarium",
	gradient = {colors = {"0E5A78", "083848", "04222E"}, rotation = 90},
	dark = {
		bg = "04222E", side = "07303F", card = "0B3B4C", line = "175A72",
		text = "FFFFFF", muted = "C6ECF7", faint = "96CBDD",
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
		{key="population", label="Fish Population", kind="slider", min=0, max=24, default=12,
			desc="Fish distributed across all three schools.", target={op="count", kind="school"}},
		{key="flow", label="Water Flow", kind="slider", min=25, max=200, default=100,
			desc="Current strength — drives every animation.", target={op="setter", name="fxSpeed"}},
		{key="density", label="Effect Density", kind="slider", min=0, max=100, default=80,
			desc="Visibility of textures, bubbles and glow.", target={op="setter", name="fxIntensity"}},
		{key="bubbles", label="Bubbles", kind="slider", min=0, max=40, default=18,
			desc="Rising bubble count.", target={op="count", kind="float"}},
		{key="rays", label="God Rays", kind="slider", min=0, max=60, default=28,
			desc="Brightness of the sunbeams.", target={op="param", kind="rays", param="opacity", scale=0.01}},
		{key="causticSpeed", label="Caustic Drift", kind="slider", min=0, max=60, default=25,
			desc="How fast the light web crawls.", target={op="param", kind="caustics", param="speed", scale=0.002}},
		{key="causticsOn", label="Caustic Web", kind="toggle", default=true,
			desc="Tileable light net across the tank.", target={op="param", kind="caustics", param="opacity", on=0.22, off=0}},
		{key="depth", label="Depth Vignette", kind="slider", min=0, max=80, default=35,
			desc="Darkens the edges to sell depth.", target={op="param", kind="overlay", param="opacity", scale=0.01}},
		{key="kelp", label="Kelp Sway", kind="slider", min=0, max=20, default=7,
			desc="Degrees the plants lean with the current.", target={op="param", kind="sway", param="angle"}},
		{key="ripples", label="Ripple Rate", kind="slider", min=0, max=200, default=50,
			desc="Ambient rings per minute.", target={op="param", kind="ripple", param="rate", scale=0.01}},
		{key="skittish", label="Skittishness", kind="slider", min=0, max=100, default=45,
			desc="How hard fish dart away when clicked.", target={op="param", kind="school", param="fleeBoost", scale=0.08}},
	},

	fx = {layers = {
		{kind="backdrop", image="assets/water.png", scale=1.10, drift=0.012, speed=0.05,
			opacity=0.55, color="BFE6F2"},
		{kind="caustics", image="assets/caustics.png", scale=1.30, tile=0.5, speed=0.05,
			opacity=0.22, color="7FE6FF"},
		{kind="rays", image="assets/rays.png", scale=1.20, sway=0.035, speed=0.03,
			opacity=0.28, color="DFF7FF"},

		{kind="float", image="assets/bubble.png", count=18, size={4,13},
			speed={0.05,0.13}, sway=0.022, swaySpeed={0.6,1.4}, spin={0,0},
			opacity=0.45, color="DFF7FF"},
		{kind="ripple", rate=0.5, size={44,96}, opacity=0.22, color="C6ECF7"},

		{kind="school", image="assets/fish.png", count=5, size={24,36},
			speed={0.055,0.10}, turnRate=0.9, fleeTime=0.9, fleeBoost=3.6,
			fleeRadius=0.24, avoidRadius=0.15, opacity=0.98, color="FFB35C"},
		{kind="school", image="assets/fish.png", count=3, size={38,54},
			speed={0.04,0.075}, turnRate=0.6, fleeTime=1.1, fleeBoost=3.0,
			fleeRadius=0.28, avoidRadius=0.18, opacity=0.95, color="FFD24A"},
		{kind="school", image="assets/fish.png", count=4, size={16,24},
			speed={0.08,0.14}, turnRate=1.4, fleeTime=0.7, fleeBoost=4.2,
			fleeRadius=0.20, avoidRadius=0.12, opacity=0.95, color="FF6FA5"},

		{kind="sway", image="assets/kelp.png",
			anchors={{0.05,1.02},{0.14,1.02},{0.86,1.02},{0.95,1.02}},
			width={26,42}, height={96,156}, angle=7, speed=0.45, opacity=0.62, color="2FA37A"},

		{kind="overlay", image="assets/vignette.png", scale=1.02, opacity=0.35, color="000814"},
		{kind="glow", pulse=0.35, opacity=0.28, thickness=2, color="00D5FF"},
	}},
}
