-- RLibrary · assets/index.luau · v1.0.0
-- Asset registry. Drop PNG files into assets/ and list them here.
--
-- Three source shapes, pick per entry:
--   { file = "assets/snowflake.png" }              → downloaded from worker, cached locally
--   { assetid = 1234567890 }                       → Roblox-hosted, no download
--   { file = "assets/petal.png", data = "<b64>" }  → embedded, works offline
--
-- PNG or JPG only. Export SVG at 2x-4x the intended pixel size.
-- Recommended particle canvas: 32x32 or 64x64, transparent background.

return {
	snowflake = {file = "assets/snowflake.png"},
	snowdot   = {file = "assets/snowdot.png"},
	petal     = {file = "assets/petal.png"},
	leaf      = {file = "assets/leaf.png"},
	ember     = {file = "assets/ember.png"},
	bat       = {file = "assets/bat.png"},
	pumpkin   = {file = "assets/pumpkin.png"},
	star      = {file = "assets/star.png"},
	lantern   = {file = "assets/lantern.png"},
}
