-- Stock Repentance lacks slot payout callbacks. Track actual spending
-- near an animating machine and return part of the cost after a dry spell.
-- Never force an animation, choose an item, or destroy a machine.
local terms = {
	[16] = { coins = 5, first = 6, step = .15 }, -- crane
	[4] = { coins = 1, first = 12, step = .10 }, -- beggar
	[5] = { first = 10, step = .10 }, -- devil beggar
	[2] = { first = 18, step = .06 }, -- blood donation
}
return function(api)
	local game, mod = api.game, api.mod
	local previous, pending = {}, {}
	local function reset()
		previous, pending = {}, {}
	end
	mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, reset)
	mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, reset)
	mod:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT, function(_, pickup)
		if pickup.Variant ~= PickupVariant.PICKUP_COLLECTIBLE then return end
		for id, attempt in pairs(pending) do
			if pickup.Position:Distance(attempt.pos) < 100 then
				pending[id], api.state.payments[id] = nil, nil
			end
		end
	end)

	local function settle(id, attempt)
		local s = api.state.payments
		local t = attempt.terms
		local seed = (attempt.seed + attempt.frame) % 2147483647
		if api.miss(s, id, t.first, t.step, seed, 45) then
			if t.coins then
				attempt.player:AddCoins(t.coins)
			else
				attempt.player:AddHearts(1)
			end
		end
	end

	mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
		if not api.active() then return end
		local frame = game:GetFrameCount()
		for id, a in pairs(pending) do
			if not a.slot:Exists() or not a.player:Exists() or a.player:IsDead() then
				pending[id] = nil
			elseif frame > a.frame + 2 and a.slot:GetSprite():IsPlaying("Idle") then
				pending[id] = nil
				settle(id, a)
			elseif frame > a.frame + 300 then
				pending[id] = nil
			end
		end
		for i = 0, game:GetNumPlayers() - 1 do
			local p = Isaac.GetPlayer(i)
			local coins, red = p:GetNumCoins(), p:GetHearts()
			local last = previous[p.InitSeed]
			previous[p.InitSeed] = { coins = coins, red = red }
			if last and (coins < last.coins or red < last.red) and not p:IsDead() then
				for _, slot in ipairs(Isaac.FindByType(EntityType.ENTITY_SLOT)) do
					local t, id = terms[slot.Variant], tostring(slot.InitSeed)
					if t and slot.Position:Distance(p.Position) <= slot.Size + p.Size + 6
						and not slot:GetSprite():IsPlaying("Idle")
						and ((t.coins and last.coins - coins == t.coins)
							or (not t.coins and red < last.red and last.red - red <= 2)) then
						-- Rapid donations can start before an idle frame.
						if pending[id] then settle(id, pending[id]) end
						pending[id] = { terms = t, player = p, slot = slot, pos = slot.Position,
							frame = frame, seed = slot.InitSeed }
						break
					end
				end
			end
		end
	end)
end
