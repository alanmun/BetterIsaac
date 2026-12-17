-- Collectible IDs and research notes are listed in ITEM_FILTER.md.
-- Only exclude the later pickup. An item that replaces an existing attack
-- can be a meaningful upgrade even when the reverse order does nothing.
local soulOnly = { 133, 442, 487, 569, 671, 676 }
local lost = {
	16, 20, 22, 23, 24, 25, 26, 45, 60, 92, 108, 133, 142, 146, 159, 173,
	179, 184, 185, 205, 226, 296, 301, 312, 334, 346, 428, 442, 448, 456,
	487, 493, 501, 569, 639, 671, 676, 707,
}
local keeper = { 108, 122, 296, 671, 676, 686 }
local forgotten = { 487, 676 }
local characterRules = {
	[4] = soulOnly, [25] = soulOnly, -- ??? and Tainted ???
	[12] = soulOnly, [24] = soulOnly, -- Black Judas and Tainted Judas
	[35] = soulOnly, [40] = soulOnly, -- Tainted Forgotten and Tainted Soul
	[36] = soulOnly, -- Tainted Bethany
	[10] = lost, [31] = lost,
	[14] = keeper, [33] = keeper,
	[16] = forgotten, [17] = forgotten, -- both forms share pickups
}

local mapping = { 21, 54, 246 }
local flight = { 20, 82, 159, 179, 184, 185, 633, 643 }
local spectral = { 115, 159, 185, 233, 336, 358, 369, 379 }
local piercing = { 48, 336, 462 }
local homing = { 3, 331 }
local deadEyeSources = { 573, 595, 641, 705 } -- additional tears or Dark Arts
local noStack = {
	3, 20, 21, 48, 54, 55, 60, 63, 69, 87, 104, 108, 109, 122, 132, 152,
	156, 159, 162, 169, 185, 191, 200, 203, 221, 225, 231, 243, 244, 246,
	247, 248, 249, 276, 316, 330, 333, 350, 356, 368, 371, 374,
	375, 399, 400, 401, 408, 411, 412, 414, 416, 423, 429, 440, 444, 446,
	447, 450, 494, 495, 496, 501, 524, 525, 529, 532, 533, 534, 540, 546,
	554, 561, 586, 600, 612, 616, 634, 651, 670, 671, 674, 678, 701,
}

-- A second weapon can create a new synergy. Use single-weapon exclusions
-- only where all the held attacks agree.
local attacks = {
	[52]  = { 68, 69, 118, 132, 316, 373, 410, 459, 494, 529, 532, 533, 553, 597 }, -- Dr. Fetus
	[68]  = { 373, 410, 461, 494, 524, 533, 540, 597 }, -- Technology
	[114] = { 52, 132, 316, 373, 401, 410, 440, 461, 496, 529, 532, 533, 597 }, -- Mom's Knife
	[118] = { 316, 373, 410, 440, 461, 524, 533, 540, 597 }, -- Brimstone
	[168] = { 52, 69, 104, 221, 316, 329, 373, 410, 459, 461, 494, 524, 533, 553, 597, 678 }, -- Epic Fetus
	[229] = { 316, 597 }, -- Monstro's Lung
	[329] = { 69, 316, 410, 532, 597 }, -- Ludovico
	[395] = { 87, 316, 329, 373, 410, 461, 524, 529, 532, 533, 540, 597 }, -- Tech X
	[533] = { 373, 461 }, -- Trisagion
	[579] = { 52, 118, 168, 229, 316, 329, 395, 440, 597 }, -- Spirit Sword
	[678] = { 69, 229, 316, 329, 410, 533, 597 }, -- C Section
}

local function intersect(shared, other)
	if not shared then
		return other
	end
	for id in pairs(shared) do
		if not other[id] then
			shared[id] = nil
		end
	end
	return shared
end

local function exclusions(player)
	local kind = player:GetPlayerType()
	local blocked = {}
	local function block(ids)
		for _, id in ipairs(ids) do
			blocked[id] = true
		end
	end
	local function has(id)
		return player:HasCollectible(id, true) -- ignore temporary effects
	end
	local function any(ids)
		for _, id in ipairs(ids) do
			if has(id) then
				return true
			end
		end
		return false
	end

	if characterRules[kind] then
		block(characterRules[kind])
	end
	for _, id in ipairs(noStack) do
		if has(id) then
			blocked[id] = true
		end
	end

	if has(333) then
		block(mapping)
	elseif has(21) and has(54) and has(246) then
		blocked[333] = true
	end
	if any(homing) then
		blocked[3] = true
	end
	if any(piercing) then
		blocked[48] = true
	end

	-- Don't use CanFly here. A card or active can grant flight for one room.
	local azazel = kind == 7
	if azazel or kind == 35 or kind == 40 or any(flight) then
		blocked[20], blocked[60] = true, true
		if azazel or any(spectral) then
			blocked[159], blocked[185] = true, true
		end
	end
	if kind == 35 or kind == 40 then
		blocked[533] = true
	end
	if kind == 32 or kind == 35 or kind == 40 then
		blocked[597] = true
	end

	if has(597) then
		blocked[316] = true
	end
	if has(531) then -- Haemolacria can restore tear effects
		return blocked
	end
	local overrides
	for id, ids in pairs(attacks) do
		if has(id) then
			local ignored = {}
			for _, candidate in ipairs(ids) do
				ignored[candidate] = true
			end
			overrides = intersect(overrides, ignored)
		end
	end
	if overrides then
		for id in pairs(overrides) do
			blocked[id] = true
		end
	elseif azazel or kind == 28 then
		block(attacks[118])
	end
	if blocked[373] and any(deadEyeSources) then
		blocked[373] = nil
	end
	return blocked
end

return function(ctx)
	local game = ctx.game
	-- Register before Lilith so her familiar draws use the same exclusions.
	-- The game clears its blacklist on room changes. Never permanently
	-- remove an item or clear another mod's exclusions.
	ctx.mod:AddCallback(ModCallbacks.MC_PRE_GET_COLLECTIBLE, function()
		local shared
		local brothers = ctx.data.jacob_esau
		local spectre = brothers and brothers.spectre or 0
		for i = 0, game:GetNumPlayers() - 1 do
			local player = Isaac.GetPlayer(i)
			if not player:IsDead() and (spectre == 0 or spectre ~= player:GetPlayerType()) then
				shared = intersect(shared, exclusions(player))
			end
		end
		if shared then
			local pool = game:GetItemPool()
			for id in pairs(shared) do
				pool:AddRoomBlacklist(id)
			end
		end
	end)
end
