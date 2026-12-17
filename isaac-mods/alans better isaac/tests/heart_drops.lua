-- Run with lua tests/heart_drops.lua from the mod folder.
PlayerType = {
	PLAYER_BLUEBABY = 4, PLAYER_BLUEBABY_B = 25, PLAYER_BLACKJUDAS = 12,
	PLAYER_JUDAS_B = 24, PLAYER_THEFORGOTTEN_B = 35, PLAYER_THESOUL_B = 40,
	PLAYER_THELOST = 10, PLAYER_THELOST_B = 31, PLAYER_BETHANY_B = 36,
}
HeartSubType = {
	HEART_FULL = 1, HEART_HALF = 2, HEART_SOUL = 3, HEART_ETERNAL = 4,
	HEART_DOUBLEPACK = 5, HEART_BLACK = 6, HEART_GOLDEN = 7, HEART_HALF_SOUL = 8,
	HEART_SCARED = 9, HEART_BLENDED = 10, HEART_BONE = 11, HEART_ROTTEN = 12,
}
CollectibleType = {
	COLLECTIBLE_DARK_BUM = 278, COLLECTIBLE_THE_JAR = 290, COLLECTIBLE_SOUL_LOCKET = 686,
	COLLECTIBLE_IMMACULATE_CONCEPTION = 413, COLLECTIBLE_SPIRIT_SHACKLES = 674,
	COLLECTIBLE_ALABASTER_BOX = 585,
}
TrinketType = { TRINKET_APPLE_OF_SODOM = 140 }
PickupVariant = { PICKUP_HEART = 10, PICKUP_COIN = 20, PICKUP_KEY = 30, PICKUP_BOMB = 40 }
EntityType, ModCallbacks = { ENTITY_PICKUP = 5 }, { MC_POST_PICKUP_UPDATE = 35 }
CoinSubType, KeySubType, BombSubType = { COIN_PENNY = 1 }, { KEY_NORMAL = 1 }, { BOMB_NORMAL = 1 }

local callback, party, count = nil, {}, 0
local ctx = {
	game = { GetNumPlayers = function() return #party end },
	data = { jacob_esau = { spectre = 0 } },
	mod = { AddCallback = function(_, event, fn, filter)
		assert(event == 35 and filter == 10)
		callback = fn
	end },
}
Isaac = { GetPlayer = function(i) return party[i + 1] end }
function RNG()
	return {
		SetSeed = function(self, seed) self.seed = seed end,
		RandomInt = function(self, n) return self.seed % n end,
	}
end
local function player(kind, item, dead)
	return {
		GetPlayerType = function() return kind end,
		IsDead = function() return dead end,
		HasCollectible = function(_, id) return id == item end,
		HasTrinket = function(_, id) return id == item end,
	}
end

local function check(players, heart, expected, price)
	party = players
	local results = {}
	for seed = 1, 12 do
		local data = {}
		local p = {
			SubType = heart, Variant = 10, InitSeed = seed, Price = price or 0, OptionsPickupIndex = 7,
			GetData = function() return data end,
			IsShopItem = function() return price ~= nil end,
			Morph = function(self, kind, variant, subtype, keepPrice, keepSeed, ignoreModifiers)
				assert(kind == 5 and keepPrice and keepSeed and ignoreModifiers)
				assert(not self.changed and subtype == (variant == 10 and 8 or 1))
				self.changed, self.Variant, self.SubType, self.OptionsPickupIndex = true, variant, subtype, 0
			end,
		}
		callback(nil, p)
		if p.Variant == 10 then callback(nil, p) end
		assert(p.OptionsPickupIndex == 7)
		results[p.changed and p.Variant or 0] = true
	end
	local actual = {}
	for id in pairs(results) do table.insert(actual, id) end
	table.sort(actual)
	assert(table.concat(actual, ",") == expected, "heart " .. heart .. " got " .. table.concat(actual, ","))
	count = count + 1
end
dofile("features/heart_drops.lua")(ctx)
local keep, lost, soul = "0", "20,30,40", "10,20,30,40"
for kind = 0, 40 do
	for heart = 1, 12 do
		local expected = keep
		if kind == 10 or kind == 31 then
			expected = lost
		elseif kind == 4 or kind == 12 or kind == 24 or kind == 25 or kind == 35 or kind == 40 then
			if heart == 1 or heart == 2 or heart == 5 or heart == 9 or heart == 12 then expected = soul end
		elseif kind == 36 and heart == 12 then
			expected = soul
		end
		check({ player(kind) }, heart, expected)
	end
end
for _, item in ipairs({ 278, 290, 140 }) do
	check({ player(4, item) }, 1, keep)
	check({ player(10, item) }, 12, lost)
end
for _, item in ipairs({ 686, 413, 674, 585 }) do
	check({ player(10, item) }, 3, keep)
	check({ player(31, item) }, 6, item == 585 and lost or keep)
end
check({ player(4), player(0) }, 1, keep)
check({ player(4), player(0, nil, true) }, 1, soul)
check({ player(10), player(4) }, 1, soul)
check({ player(10), player(4) }, 3, keep)
check({ player(10) }, 1, "30,40", 3)
check({ player(4) }, 1, "10,30,40", 3)
check({ player(10) }, 99, keep)
check({}, 1, keep)
ctx.data.jacob_esau.spectre = 20
check({ player(10), player(20) }, 1, lost)
REPENTANCE_PLUS = true
dofile("features/heart_drops.lua")(ctx)
check({ player(10) }, 7, keep)
check({ player(36) }, 12, keep)
print(count .. " heart drop cases passed")
