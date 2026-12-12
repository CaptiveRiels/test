-- RLibrary · themes/nebula.luau · v1.0.0
-- Deep-space theme. Uses Lucide icons for its own controls where useful.
-- Textures (nebula/dust) are yours to upload; star + vignette already exist.

return {
	name = "Nebula",
	gradient = {colors = {"241452", "0E0828", "05030F"}, rotation = 90},
	dark = {
		bg = "05030F", side = "0E0828", card = "171038", line = "2E2059",
		text = "FFFFFF", muted = "DCD3F7", faint = "AC9EDC",
		accent = "A855F7", accent2 = "22D3EE",
		good = "22D97F", warn = "FFC53D", bad = "FF3B4E", info = "22D3EE",
	},
	light = {
		bg = "F8F5FF", side = "EEE9FC", card = "FFFFFF", line = "DDD4F3",
		text = "150A2E", muted = "52407C", faint = "7B6BA5",
		accent = "7C3AED", accent2 = "0891B2",
		good = "0E9A5C", warn = "A87000", bad = "D31E32", info = "0891B2",
	},

	controls = {
		{key="stars", label="Star Count", kind="slider", min=0, max=120, default=60,
			desc="Twinkling stars across the field.", target={op="count", kind="twinkle"}},
		{key="dust", label="Cosmic Dust", kind="slider", min=0, max=60, default=24,
			desc="Slow drifting motes.", target={op="count", kind="float"}},
		{key="drift", label="Drift Speed", kind="slider", min=25, max=200, default=80,
			desc="Overall motion rate.", target={op="setter", name="fxSpeed"}},
		{key="density", label="Effect Density", kind="slider", min=0, max=100, default=85,
			desc="Brightness of every layer.", target={op="setter", name="fxIntensity"}},
		{key="cloud", label="Nebula Cloud", kind="slider", min=0, max=100, default=55,
			desc="Opacity of the background cloud.",
			target={op="param", kind="backdrop", param="opacity", scale=0.01}},
		{key="edge", label="Edge Darkness", kind="slider", min=0, max=80, default=40,
			desc="Vignette strength.", target={op="param", kind="overlay", param="opacity", scale=0.01}},
		{key="comets", label="Comets", kind="slider", min=0, max=12, default=4,
			desc="Streaks falling through the field.", target={op="count", kind="fall"}},
	},

	fx = {layers = {
		{kind="backdrop", image="assets/nebula.png", scale=1.14, drift=0.016, speed=0.035,
			opacity=0.55, color="C4B5FD"},
		{kind="twinkle", image="assets/star.png", count=60, size={2,6},
			speed={0.6,2.4}, opacity=0.90, color="FFFFFF"},
		{kind="float", image="assets/dust.png", count=24, size={2,5},
			speed={0.015,0.045}, sway=0.020, swaySpeed={0.3,0.8}, spin={-20,20},
			opacity=0.45, color="22D3EE"},
		{kind="fall", image="assets/comet.png", count=4, size={10,20},
			speed={0.16,0.30}, sway=0.006, swaySpeed={0.2,0.5}, spin={0,0},
			opacity=0.75, color="E9D5FF"},
		{kind="overlay", image="assets/vignette.png", scale=1.02, opacity=0.40, color="000000"},
		{kind="glow", pulse=0.30, opacity=0.26, thickness=2, color="A855F7"},
	}},
}
