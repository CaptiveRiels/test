-- RLibrary · styles/index.luau · v1.0.0
-- Style registry. Values are transparencies (0 = solid, 1 = invisible).
-- window / sidebar / card are driven by the UI Transparency slider at runtime;
-- the numbers here are the preset defaults used when the style is selected.
-- glassTag activates the refracting glass layer; glassWarp is its default 0-10.

return {
	default = {
		name = "Default",
		window = 0, sidebar = 0, card = 0,
		stroke = 0.3, blur = 0,
	},

	transparent = {
		name = "Transparent",
		window = 0.45, sidebar = 0.30, card = 0.16,
		stroke = 0.45, blur = 0,
	},

	liquidglass = {
		name = "Liquid Glass",
		window = 0.7, sidebar = 0.5, card = 0.25,
		stroke = 0.35, blur = 0,
		frost = true, glassTag = "LiquidGlass", glassWarp = 2,
	},
}
