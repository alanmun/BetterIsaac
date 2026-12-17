-- Disable a component here, or remove "better_rng" from main.lua for all.
local enabled = { rewards = true, exploration = true, payments = true, tears = true }

return function(ctx)
	local state = { rewards = {}, exploration = {}, payments = {}, tears = {} }
	ctx.data.better_rng = state
	local mod, game = ctx.mod, ctx.game
	local api = { mod = mod, game = game, state = state }
	function api.active()
		return not game:IsGreedMode() and game.Challenge == 0
	end

	-- Only roll after a native miss. Never advance a game-owned RNG.
	function api.miss(t, key, first, step, seed, shift)
		local n = (t[key] or 0) + 1
		t[key] = n
		if n < first then return false end
		local rng = RNG()
		rng:SetSeed(seed ~= 0 and seed or 1, shift)
		if rng:RandomFloat() < (n - first + 1) * step then
			t[key] = 0
			return true
		end
		return false
	end

	function api.drop(variant, subtype, pos)
		local room = game:GetRoom()
		Isaac.Spawn(EntityType.ENTITY_PICKUP, variant, subtype,
			room:FindFreePickupSpawnPosition(pos), Vector.Zero, nil)
	end

	mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, continued)
		if not continued then
			for key in pairs(state) do state[key] = {} end
		end
	end)
	for _, name in ipairs({ "rewards", "exploration", "payments", "tears" }) do
		if enabled[name] then
			(include or require)("features.better_rng." .. name)(api)
		end
	end
end
