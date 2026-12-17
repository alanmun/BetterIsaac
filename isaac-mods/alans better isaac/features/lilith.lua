-- Lilith
-- Cambion Conception pays out after 10 hits instead of 15, and item pools are
-- slightly more likely to hand her a familiar.
--
-- The game's Cambion counter cannot be read or changed, so every second real
-- hit is followed by one fake hit. Fake hits cost no health but count toward
-- the counter, which makes 10 real hits worth 15. The later, larger
-- thresholds shrink by the same third.

-- Chance that an item rolled from a pool is replaced by a familiar from that
-- same pool. Pools with no familiars are unaffected.
local FAMILIAR_CHANCE = 0.05
local FAMILIAR_TRIES = 30

local FAKE_HIT_FLAGS = DamageFlag.DAMAGE_FAKE | DamageFlag.DAMAGE_INVINCIBLE | DamageFlag.DAMAGE_NO_PENALTIES

return function(ctx)
	local mod, game = ctx.mod, ctx.game

	ctx.data.lilith = {
		hits = 0, -- real hits taken this run while holding Cambion Conception
	}
	local data = ctx.data.lilith

	local fakeHitOwed = false -- not persisted
	local rolling = false -- true while this file is asking the pool for items

	local function isLilith(player)
		return player:GetPlayerType() == PlayerType.PLAYER_LILITH
	end

	local function lilithInGame()
		for i = 0, game:GetNumPlayers() - 1 do
			if isLilith(Isaac.GetPlayer(i)) then
				return true
			end
		end
		return false
	end

	mod:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, function(_, entity, _, flags)
		local player = entity:ToPlayer()
		if not player or not isLilith(player) then
			return
		end
		if flags & DamageFlag.DAMAGE_FAKE ~= 0 then
			return
		end
		if not player:HasCollectible(CollectibleType.COLLECTIBLE_CAMBION_CONCEPTION) then
			return
		end
		data.hits = data.hits + 1
		if data.hits % 2 == 0 then
			fakeHitOwed = true
		end
	end, EntityType.ENTITY_PLAYER)

	-- The fake hit is dealt a frame later, outside the damage callback.
	mod:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, function(_, player)
		if not fakeHitOwed or not isLilith(player) or player:IsDead() then
			return
		end
		fakeHitOwed = false
		player:TakeDamage(1, FAKE_HIT_FLAGS, EntityRef(player), 0)
	end)

	mod:AddCallback(ModCallbacks.MC_PRE_GET_COLLECTIBLE, function(_, poolType, decrease, seed)
		if rolling or not lilithInGame() then
			return
		end
		local rng = RNG()
		rng:SetSeed(seed ~= 0 and seed or 1, 35)
		if rng:RandomFloat() >= FAMILIAR_CHANCE then
			return
		end

		local itemPool = game:GetItemPool()
		local config = Isaac.GetItemConfig()
		local found = nil
		rolling = true
		pcall(function()
			for _ = 1, FAMILIAR_TRIES do
				local trySeed = rng:Next()
				local id = itemPool:GetCollectible(poolType, false, trySeed ~= 0 and trySeed or 1)
				local item = config:GetCollectible(id)
				if item and item.Type == ItemType.ITEM_FAMILIAR then
					found = id
					break
				end
			end
		end)
		rolling = false

		if not found then
			return
		end
		if decrease then
			itemPool:RemoveCollectible(found)
		end
		ctx.log("lilith: pool roll replaced with familiar " .. found)
		return found
	end)

	mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, isContinued)
		fakeHitOwed = false
		if not isContinued then
			data.hits = 0
			ctx.save()
		end
	end)
end
