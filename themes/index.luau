-- RLibrary · themes/index.luau · v1.0.0
-- Theme registry. Add an entry here to add a theme — no core changes needed.
-- Shape: { name = "Display Name", dark = {8 colors}, light = {8 colors} }
-- Optional layout overrides: radius, buttonRadius, strokeWidth, spacing, padding,
-- sidebarWidth, titleHeight, navHeight, tabBarHeight, windowSize, typography.
-- Text contrast is normalised by UILibrary, so values here only set the hue/tone.

return {
	mint = {
		name = "Mint",
		dark = {
			bg = "0F141A", side = "141B23", card = "1A222C", line = "28333F",
			text = "FFFFFF", muted = "C3D0DA", faint = "9AAAB8", accent = "45D6A6",
		},
		light = {
			bg = "F4F7F6", side = "E8EEEC", card = "FFFFFF", line = "D5DEDB",
			text = "101614", muted = "4A5A55", faint = "6E807A", accent = "0E9F76",
		},
	},

	violet = {
		name = "Violet",
		dark = {
			bg = "12111A", side = "171522", card = "1E1B2B", line = "2F2A41",
			text = "F6F2FF", muted = "CFC6E4", faint = "ADA2C6", accent = "A78BFA",
		},
		light = {
			bg = "F7F5FC", side = "EDEAF6", card = "FFFFFF", line = "DCD6EC",
			text = "1A1428", muted = "574C6E", faint = "7A6E92", accent = "7C5CE0",
		},
	},

	blue = {
		name = "Blue",
		dark = {
			bg = "0D1219", side = "111823", card = "17202C", line = "243040",
			text = "F2F8FF", muted = "C6D6E6", faint = "A3B6C9", accent = "60A5FA",
		},
		light = {
			bg = "F3F7FC", side = "E6EEF7", card = "FFFFFF", line = "D3DFEC",
			text = "0E1720", muted = "46586B", faint = "6B7E92", accent = "2563EB",
		},
	},

	honey = {
		name = "Honey",
		dark = {
			bg = "17130F", side = "201A15", card = "2A221B", line = "4A3A2C",
			text = "FFF8EE", muted = "E0D0BB", faint = "BFAA92", accent = "FFB547",
		},
		light = {
			bg = "FBF6EE", side = "F4EADB", card = "FFFFFF", line = "E6D6BE",
			text = "241A0E", muted = "6B573C", faint = "8F7A5C", accent = "C97A0A",
		},
	},

	halloween = {
		name = "Halloween",
		dark = {
			bg = "0E0A12", side = "16101C", card = "1E1626", line = "3A2A46",
			text = "FFF3E6", muted = "DCC4B0", faint = "B99C86", accent = "FF7A1A",
		},
		light = {
			bg = "FBF3EA", side = "F3E6D8", card = "FFFFFF", line = "E4D0BC",
			text = "2A1A0E", muted = "6E5540", faint = "927760", accent = "D95F00",
		},
	},

	crimson = {
		name = "Crimson",
		dark = {
			bg = "140D0F", side = "1C1215", card = "261A1D", line = "422A2F",
			text = "FFF2F4", muted = "DCC0C4", faint = "B99CA1", accent = "FF4D5E",
		},
		light = {
			bg = "FCF4F5", side = "F6E7E9", card = "FFFFFF", line = "EAD2D6",
			text = "240E11", muted = "6B444A", faint = "926C72", accent = "D92D3F",
		},
	},

	forest = {
		name = "Forest",
		dark = {
			bg = "0D1410", side = "121C16", card = "18261D", line = "2A3E30",
			text = "F0FFF6", muted = "C0DCC9", faint = "9CBBA6", accent = "34D399",
		},
		light = {
			bg = "F3FAF5", side = "E5F2E9", card = "FFFFFF", line = "D0E4D7",
			text = "0E1F16", muted = "45604F", faint = "6A8574", accent = "0F9D63",
		},
	},

	sakura = {
		name = "Sakura",
		dark = {
			bg = "14101A", side = "1C1624", card = "261E2E", line = "40304A",
			text = "FFF2FA", muted = "DCC0D2", faint = "B99CB0", accent = "FF6FA5",
		},
		light = {
			bg = "FCF4F8", side = "F6E7EF", card = "FFFFFF", line = "EAD2DE",
			text = "240E1A", muted = "6B4457", faint = "926C80", accent = "D94A80",
		},
	},

	mono = {
		name = "Mono",
		radius = 6,
		buttonRadius = 4,
		dark = {
			bg = "101012", side = "17171A", card = "1F1F23", line = "33333A",
			text = "FFFFFF", muted = "C8C8CE", faint = "A0A0A8", accent = "E4E4E7",
		},
		light = {
			bg = "F6F6F7", side = "EBEBEE", card = "FFFFFF", line = "D8D8DE",
			text = "101014", muted = "4C4C55", faint = "70707A", accent = "27272A",
		},
	},
}
