-- RLibrary · themes/index.luau · v2.2.0
-- Drop-in registry. aquarium inlined so it always appears without an extra fetch.
-- fx kinds: fall float twinkle blink pumpkin sweep glow water school ripple sway

return {
	mint = {
		name = "Emerald",
		dark = {bg="07100C", side="0C1A14", card="12241C", line="1E3A2C", text="FFFFFF", muted="B8D8C6", faint="8FB8A2",
			accent="00E58A", accent2="00B3FF", good="00E58A", warn="FFC53D", bad="FF3B4E", info="3DA5FF"},
		light = {bg="F2FBF6", side="E4F4EB", card="FFFFFF", line="CFE6D8", text="06190F", muted="3C6049", faint="668874",
			accent="00A868", accent2="0080C0", good="00A868", warn="B57A00", bad="D31E32", info="1668C7"},
		fx = {layers = {
			{kind="float", count=10, size={2,4}, speed={0.02,0.05}, sway=0.015, opacity=0.4},
			{kind="glow", pulse=0.5, opacity=0.22, thickness=2},
		}},
	},

	violet = {
		name = "Violet",
		dark = {bg="0B0714", side="130C22", card="1B1130", line="2E1C4E", text="FFFFFF", muted="D6C6F5", faint="B49CE8",
			accent="9D4BFF", accent2="FF3DCB", good="22D97F", warn="FFC53D", bad="FF3B4E", info="5AA8FF"},
		light = {bg="F8F4FF", side="EFE7FD", card="FFFFFF", line="DFD1F7", text="170A2B", muted="513A75", faint="7B639C",
			accent="7A22E0", accent2="D4179B", good="0E9A5C", warn="B57A00", bad="D31E32", info="1668C7"},
		fx = {layers = {
			{kind="twinkle", count=22, size={2,4}, speed={0.7,1.8}, opacity=0.5},
			{kind="sweep", speed=0.1, opacity=0.1, width=0.45, color="FF3DCB"},
		}},
	},

	blue = {
		name = "Cobalt",
		dark = {bg="05090F", side="0A1220", card="0F1B2E", line="1B3050", text="FFFFFF", muted="C2DCF5", faint="93B8DC",
			accent="2E9BFF", accent2="00E0FF", good="22D97F", warn="FFC53D", bad="FF3B4E", info="2E9BFF"},
		light = {bg="F2F8FF", side="E4EFFB", card="FFFFFF", line="CFE0F3", text="04121F", muted="3A5875", faint="66839F",
			accent="0A6FD6", accent2="0091B5", good="0E9A5C", warn="B57A00", bad="D31E32", info="0A6FD6"},
		fx = {layers = {
			{kind="fall", count=14, size={2,4}, speed={0.03,0.07}, sway=0.02, opacity=0.35, color="00E0FF"},
			{kind="sweep", speed=0.12, opacity=0.09, width=0.4},
		}},
	},

	honey = {
		name = "Amber",
		dark = {bg="120C04", side="1C1408", card="261C0C", line="40301A", text="FFFFFF", muted="EBD6B4", faint="C9AE83",
			accent="FFA300", accent2="FF5C00", good="3ED97F", warn="FFC53D", bad="FF3B4E", info="5AA8FF"},
		light = {bg="FFF8EE", side="F8EDDC", card="FFFFFF", line="EBD9BE", text="231705", muted="6B5330", faint="94794F",
			accent="C97A00", accent2="D14500", good="0E9A5C", warn="A87000", bad="D31E32", info="1668C7"},
		fx = {layers = {
			{kind="float", count=16, size={2,5}, speed={0.03,0.08}, sway=0.025, opacity=0.5, color="FF8A1F"},
			{kind="glow", pulse=0.6, opacity=0.24, thickness=2},
		}},
	},

	halloween = {
		name = "Halloween",
		dark = {bg="0A0510", side="120A1C", card="1A0F26", line="33204A", text="FFFFFF", muted="E2CBB4", faint="C0A188",
			accent="FF6A00", accent2="8BFF3D", good="8BFF3D", warn="FFC53D", bad="FF2D3F", info="A855F7"},
		light = {bg="FFF4E8", side="F8E7D6", card="FFFFFF", line="E9D2B8", text="2A1608", muted="6E4E30", faint="97744F",
			accent="D95F00", accent2="4E9A16", good="4E9A16", warn="A87000", bad="D31E32", info="7A22E0"},
		fx = {layers = {
			{kind="float", count=16, size={2,5}, speed={0.03,0.09}, sway=0.03, opacity=0.55, color="FF8A1F"},
			{kind="twinkle", count=16, size={2,3}, speed={0.9,2.2}, opacity=0.5, color="8BFF3D"},
			{kind="pumpkin", size={30,38}, anchors={{0.1,0.88},{0.9,0.9}}, pulse=1.5, opacity=0.95, color="FF6A00", glow="FFD24A"},
			{kind="glow", pulse=0.8, opacity=0.3, thickness=2},
		}},
	},

	crimson = {
		name = "Crimson",
		dark = {bg="0F0508", side="1A0A0E", card="241014", line="401C22", text="FFFFFF", muted="F0C6CC", faint="D0A0A8",
			accent="FF2D4F", accent2="FF8A00", good="22D97F", warn="FFC53D", bad="FF2D4F", info="5AA8FF"},
		light = {bg="FFF3F5", side="FAE4E8", card="FFFFFF", line="EFD0D6", text="25070C", muted="6E3A44", faint="9A6670",
			accent="D31E32", accent2="C25A00", good="0E9A5C", warn="A87000", bad="D31E32", info="1668C7"},
		fx = {layers = {
			{kind="float", count=12, size={2,4}, speed={0.02,0.06}, sway=0.02, opacity=0.4},
			{kind="glow", pulse=1.0, opacity=0.32, thickness=2},
		}},
	},

	forest = {
		name = "Forest",
		dark = {bg="06100A", side="0B1A11", card="102418", line="1C3A26", text="FFFFFF", muted="C0E4CC", faint="96C2A6",
			accent="00D964", accent2="A3E635", good="00D964", warn="FFC53D", bad="FF3B4E", info="3DA5FF"},
		light = {bg="F2FBF4", side="E3F3E8", card="FFFFFF", line="CFE6D6", text="05190E", muted="3B6049", faint="668874",
			accent="0A9A4C", accent2="5E8F0A", good="0A9A4C", warn="A87000", bad="D31E32", info="1668C7"},
		fx = {layers = {
			{kind="fall", image="assets/leaf.png", count=12, size={4,8}, speed={0.03,0.06}, sway=0.04,
				swaySpeed={0.4,0.9}, spin={-25,25}, opacity=0.4, color="A3E635"},
			{kind="twinkle", count=14, size={2,3}, speed={0.6,1.4}, opacity=0.4},
		}},
	},

	sakura = {
		name = "Sakura",
		dark = {bg="100610", side="1A0C1A", card="241224", line="3E2038", text="FFFFFF", muted="F2C6DC", faint="D4A2BC",
			accent="FF4D9D", accent2="FFB3D9", good="22D97F", warn="FFC53D", bad="FF3B4E", info="5AA8FF"},
		light = {bg="FFF3F8", side="FAE4EF", card="FFFFFF", line="F0D0E0", text="25071A", muted="6E3A56", faint="9A6680",
			accent="D41776", accent2="C25A96", good="0E9A5C", warn="A87000", bad="D31E32", info="1668C7"},
		fx = {layers = {
			{kind="fall", image="assets/petal.png", count=20, size={4,9}, speed={0.04,0.09}, sway=0.05,
				swaySpeed={0.5,1.1}, spin={-50,50}, opacity=0.55, color="FF7FB5"},
			{kind="sweep", speed=0.09, opacity=0.08, width=0.5},
		}},
	},

	mono = {
		name = "Mono",
		radius = 6, buttonRadius = 4,
		dark = {bg="0A0A0B", side="141416", card="1C1C1F", line="303036", text="FFFFFF", muted="D4D4D8", faint="A1A1AA",
			accent="FFFFFF", accent2="A1A1AA", good="3ED97F", warn="FFC53D", bad="FF3B4E", info="5AA8FF"},
		light = {bg="F7F7F8", side="EDEDEF", card="FFFFFF", line="D8D8DE", text="0A0A0B", muted="4C4C55", faint="70707A",
			accent="18181B", accent2="52525B", good="0E9A5C", warn="A87000", bad="D31E32", info="1668C7"},
	},

	christmas = {
		name = "Christmas",
		dark = {bg="04120C", side="081E14", card="0C2A1B", line="17422C", text="FFFFFF", muted="C8E9D6", faint="9CC7AE",
			accent="FF3B47", accent2="FFD24A", good="2BD97F", warn="FFD24A", bad="FF3B47", info="5AA8FF"},
		light = {bg="F4FBF6", side="E6F4EB", card="FFFFFF", line="CFE6D8", text="06190F", muted="3C6049", faint="668874",
			accent="D31E32", accent2="A87000", good="0A9A4C", warn="A87000", bad="D31E32", info="1668C7"},
		fx = {layers = {
			{kind="fall", image="assets/snowdot.png", count=20, size={2,4}, speed={0.030,0.055}, sway=0.014,
				swaySpeed={0.4,0.9}, spin={0,0}, opacity=0.32, color="FFFFFF"},
			{kind="fall", image="assets/snowflake.png", count=14, size={6,11}, speed={0.060,0.105}, sway=0.030,
				swaySpeed={0.5,1.1}, spin={-35,35}, opacity=0.70, color="FFFFFF"},
			{kind="fall", image="assets/snowflake.png", count=6, size={15,23}, speed={0.125,0.200}, sway=0.052,
				swaySpeed={0.35,0.75}, spin={-60,60}, opacity=0.92, color="FFFFFF"},
			{kind="float", image="assets/bokeh.png", count=5, size={18,32}, speed={0.014,0.030}, sway=0.020,
				swaySpeed={0.25,0.5}, spin={0,0}, opacity=0.16, color="FFD24A"},
			{kind="float", image="assets/ember.png", count=8, size={3,6}, speed={0.030,0.065}, sway=0.026,
				swaySpeed={0.6,1.3}, spin={0,0}, opacity=0.48, color="FFB347"},
			{kind="blink", image="assets/star.png", size={6,10},
				anchors={{0.12,0.22},{0.30,0.62},{0.48,0.30},{0.66,0.70},{0.84,0.26},{0.94,0.58}},
				pulse=1.15, opacity=0.88, color="FFD24A"},
			{kind="blink", image="assets/star.png", size={5,9},
				anchors={{0.20,0.44},{0.38,0.18},{0.56,0.56},{0.72,0.34},{0.88,0.74},{0.06,0.66}},
				pulse=2.35, opacity=0.80, color="FFE9A0"},
			{kind="blink", image="assets/bulb.png", size={11,14},
				anchors={{0.08,0.052},{0.35,0.093},{0.65,0.093},{0.92,0.052}}, pulse=1.6, opacity=0.95, color="FF3B47"},
			{kind="blink", image="assets/bulb.png", size={11,14},
				anchors={{0.17,0.072},{0.45,0.100},{0.75,0.082}}, pulse=2.1, opacity=0.95, color="FFD24A"},
			{kind="blink", image="assets/bulb.png", size={11,14},
				anchors={{0.26,0.086},{0.55,0.099},{0.84,0.068}}, pulse=1.3, opacity=0.90, color="2BD97F"},
			{kind="sweep", speed=0.055, opacity=0.07, width=0.62, color="FFD24A"},
			{kind="glow", pulse=0.45, opacity=0.30, thickness=2, color="FFD24A"},
		}},
	},

	aquarium = {
		name = "Aquarium",
		gradient = {colors = {"0A3A4C", "04202B", "010A0F"}, rotation = 90},
		dark = {bg="03151C", side="06202B", card="0A2C3A", line="12475C", text="FFFFFF", muted="BFE6F2", faint="8FC4D8",
			accent="00D5FF", accent2="FF7A4D", good="2BD97F", warn="FFC53D", bad="FF3B4E", info="00D5FF"},
		light = {bg="F2FAFD", side="E3F2F8", card="FFFFFF", line="CBE3EC", text="041A22", muted="3A6472", faint="66909E",
			accent="0091B5", accent2="D1552E", good="0A9A4C", warn="A87000", bad="D31E32", info="0091B5"},
		fx = {layers = {
			{kind="water", bands=6, shafts=5, speed=0.22, amplitude=0.022, opacity=0.11,
				shaftOpacity=0.075, color="00D5FF", shaftColor="BFE6F2"},
			{kind="float", image="assets/bubble.png", count=18, size={4,13}, speed={0.05,0.13}, sway=0.022,
				swaySpeed={0.6,1.4}, spin={0,0}, opacity=0.38, color="BFE6F2"},
			{kind="ripple", rate=0.5, size={44,96}, opacity=0.18, color="BFE6F2"},
			{kind="school", image="assets/fish.png", count=5, size={24,36}, speed={0.055,0.10}, turnRate=0.9,
				fleeTime=0.9, fleeBoost=3.6, fleeRadius=0.24, avoidRadius=0.15, opacity=0.95, color="FFB35C"},
			{kind="school", image="assets/fish.png", count=3, size={38,54}, speed={0.04,0.075}, turnRate=0.6,
				fleeTime=1.1, fleeBoost=3.0, fleeRadius=0.28, avoidRadius=0.18, opacity=0.92, color="00D5FF"},
			{kind="school", image="assets/fish.png", count=4, size={16,24}, speed={0.08,0.14}, turnRate=1.4,
				fleeTime=0.7, fleeBoost=4.2, fleeRadius=0.20, avoidRadius=0.12, opacity=0.9, color="FF6FA5"},
			{kind="sway", image="assets/kelp.png", anchors={{0.05,1.02},{0.14,1.02},{0.86,1.02},{0.95,1.02}},
				width={26,42}, height={96,156}, angle=7, speed=0.45, opacity=0.5, color="1E7A5A"},
			{kind="glow", pulse=0.35, opacity=0.24, thickness=2, color="00D5FF"},
		}},
	},
}
