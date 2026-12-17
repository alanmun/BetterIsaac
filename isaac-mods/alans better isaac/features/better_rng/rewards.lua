local V, H = PickupVariant, HeartSubType
return function(api)
	local mod, game = api.mod, api.game
	local pending
	local function cancel() pending = nil end
	mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, cancel)
	mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, cancel)
	mod:AddCallback(ModCallbacks.MC_PRE_SPAWN_CLEAN_AWARD, function()
		local room = game:GetRoom()
		if api.active() and room:GetType() == RoomType.ROOM_DEFAULT and room:IsFirstVisit() then
			pending = { seed = room:GetAwardSeed(), found = {} }
		end
	end)
	mod:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT, function(_, p)
		if not pending then return end
		local found = pending.found
		found.any = true
		if p.Variant == V.PICKUP_BOMB and (p.SubType == BombSubType.BOMB_NORMAL
			or p.SubType == BombSubType.BOMB_DOUBLEPACK or p.SubType == BombSubType.BOMB_GOLDEN) then
			found.bomb = true
		elseif p.Variant == V.PICKUP_KEY then
			found.key = true
		elseif p.Variant == V.PICKUP_COIN then
			found.coin = true
		elseif p.Variant == V.PICKUP_HEART and (p.SubType == H.HEART_SOUL
			or p.SubType == H.HEART_HALF_SOUL or p.SubType == H.HEART_BLACK) then
			found.soul = true
		end
	end)

	mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
		if not pending then return end
		local found, seed = pending.found, pending.seed
		cancel() -- our pickups must never count as native awards
		local s = api.state.rewards
		local anchor, soul
		for i = 0, game:GetNumPlayers() - 1 do
			local p = Isaac.GetPlayer(i)
			if not p:IsDead() then
				anchor = anchor or p
				found.bomb = found.bomb or p:GetNumBombs() > 0 or p:HasGoldenBomb()
					or p:GetPlayerType() == PlayerType.PLAYER_BLUEBABY_B
				found.key = found.key or p:GetNumKeys() > 0 or p:HasGoldenKey()
				found.coin = found.coin or p:GetNumCoins() > 0
				if p:CanPickSoulHearts() and p:GetSoulHearts() < 2 then soul = p end
			end
		end
		if not anchor then return end
		local function due(key, first, step, shift)
			if found[key] then return false end
			return api.miss(s, key, first, step, seed, shift)
		end
		if found.any then s.empty = 0 end
		if not soul then s.soul = 0 end
		-- At most one rescue per clear. Reset all native hits even if a
		-- different resource wins this roll.
		for key, hit in pairs(found) do
			if hit then s[key] = 0 end
		end
		if due("bomb", 8, .08, 35) then
			api.drop(V.PICKUP_BOMB, BombSubType.BOMB_NORMAL, anchor.Position)
		elseif due("key", 8, .08, 36) then
			api.drop(V.PICKUP_KEY, KeySubType.KEY_NORMAL, anchor.Position)
		elseif soul and due("soul", 24, .025, 37) then
			api.drop(V.PICKUP_HEART, H.HEART_HALF_SOUL, soul.Position)
		elseif due("coin", 12, .05, 38) or
			(not found.any and api.miss(s, "empty", 3, .25, seed, 39)) then
			api.drop(V.PICKUP_COIN, CoinSubType.COIN_PENNY, anchor.Position)
			s.coin = 0
		else
			return
		end
		s.empty = 0
	end)
end
