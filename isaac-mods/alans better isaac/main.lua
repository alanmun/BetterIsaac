-- Alan's Better Isaac
-- Each feature lives in its own file under features/ and is listed in FEATURES.
-- A feature file returns a function that takes the shared context below and
-- registers its own callbacks.

local mod = RegisterMod("Alan's Better Isaac", 1)
local json = require("json")
local game = Game()

-- Order matters: jacob_esau must see a death before boss_reset does, so that
-- one brother falling is not treated as a full death.
local FEATURES = {
	"jacob_esau",
	"boss_reset",
	"enemy_health",
	"item_filter",
	"heart_drops",
	"better_rng",
	"blessings",
	"lilith",
	"isaacs_heart",
}

local ctx = {
	mod = mod,
	game = game,
	-- Persisted per save slot. Features add their own keys under a table named
	-- after the feature, with defaults set in the feature file.
	data = {},
}

function ctx.log(msg)
	Isaac.DebugString("[Better Isaac] " .. msg)
end

function ctx.save()
	mod:SaveData(json.encode(ctx.data))
end

function ctx.showText(title, subtitle)
	pcall(function()
		game:GetHUD():ShowItemText(title, subtitle)
	end)
end

local function load()
	if not mod:HasData() then
		return
	end
	local ok, decoded = pcall(json.decode, mod:LoadData())
	if not ok or type(decoded) ~= "table" then
		return
	end
	for feature, defaults in pairs(ctx.data) do
		local saved = decoded[feature]
		if type(saved) == "table" then
			for key in pairs(defaults) do
				if saved[key] ~= nil then
					defaults[key] = saved[key]
				end
			end
		end
	end
end

-- Registered before any feature, so saved data is loaded by the time a
-- feature's own MC_POST_GAME_STARTED handler runs.
mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, load)

for _, name in ipairs(FEATURES) do
	local ok, feature = pcall(include or require, "features." .. name)
	if ok and type(feature) == "function" then
		feature(ctx)
	else
		ctx.log("could not load feature " .. name .. ": " .. tostring(feature))
	end
end

mod:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT, ctx.save)
