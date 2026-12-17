-- Run from the mod directory with lua tests/item_filter.lua.
ModCallbacks = { MC_PRE_GET_COLLECTIBLE = 1 }
local callback, players, blocked
local pool = {}
function pool:AddRoomBlacklist(id)
	assert(type(id) == "number" and id > 0 and id <= 732)
	blocked[id] = true
end
local ctx = {
	data = { jacob_esau = { spectre = 0 } },
	game = {
		GetNumPlayers = function() return #players end,
		GetItemPool = function() return pool end,
	},
	mod = { AddCallback = function(_, event, fn)
		assert(event == ModCallbacks.MC_PRE_GET_COLLECTIBLE)
		callback = fn
	end },
}
Isaac = { GetPlayer = function(i) return players[i + 1] end }
dofile("features/item_filter.lua")(ctx)

local function player(kind, items, dead)
	local owned = {}
	for _, id in ipairs(items or {}) do
		owned[id] = true
	end
	return {
		GetPlayerType = function() return kind end,
		IsDead = function() return dead end,
		HasCollectible = function(_, id, ignoreModifiers)
			assert(ignoreModifiers)
			return owned[id]
		end,
	}
end

local count = 0
local function check(party, banned, allowed)
	players, blocked = party, {}
	assert(callback(ctx.mod, 3, true, 42) == nil)
	for _, id in ipairs(banned) do
		assert(blocked[id], "missing exclusion " .. id)
	end
	for _, id in ipairs(allowed) do
		assert(not blocked[id], "unexpected exclusion " .. id)
	end
	count = count + 1
end

for kind = 0, 40 do
	local paw = kind == 4 or kind == 10 or kind == 12 or kind == 24 or kind == 25
		or kind == 31 or kind == 35 or kind == 36 or kind == 40
	check({ player(kind) }, paw and { 133 } or {}, paw and {} or { 133 })
end
check({ player(4) }, { 133, 442, 487, 569, 671, 676 }, { 81, 92, 493 })
check({ player(10) }, { 108, 185, 707 }, { 193, 82 })
check({ player(33) }, { 108, 296, 686 }, { 133, 301, 569 })
check({ player(17) }, { 487, 676 }, { 296, 671 })
check({ player(7) }, { 20, 60, 373, 410 }, { 82, 118, 494 })
check({ player(0, { 68 }) }, { 373, 524 }, { 462, 572, 118 })
check({ player(0, { 373 }) }, {}, { 68, 373, 395 })
check({ player(0, { 118, 573 }) }, { 410 }, { 373, 494 })
check({ player(0, { 68, 118 }) }, { 410 }, { 494 })
check({ player(0, { 395, 531 }) }, {}, { 597 })
check({ player(0, { 579 }) }, { 168 }, { 69, 397 })
check({ player(0, { 333 }) }, { 21, 54, 246 }, { 260 })
check({ player(0, { 21, 54 }) }, {}, { 246, 333 })
check({ player(0, { 21, 54, 246 }) }, { 333 }, {})
check({ player(0, { 82 }) }, { 20, 60 }, { 185 })
check({ player(0, { 82, 115 }) }, { 185, 159 }, { 115 })
check({ player(0, { 104, 313, 118, 106 }) }, { 104 }, { 313, 118, 106 })
check({ player(4), player(0) }, {}, { 133 })
check({ player(4), player(10) }, { 133 }, { 108 })
check({ player(4), player(0, {}, true) }, { 133 }, {})
check({ player(19, { 333 }), player(20) }, {}, { 21 })
ctx.data.jacob_esau.spectre = 20
check({ player(19, { 333 }), player(20) }, { 21 }, {})
check({}, {}, { 133 })
print(count .. " item filter cases passed")
