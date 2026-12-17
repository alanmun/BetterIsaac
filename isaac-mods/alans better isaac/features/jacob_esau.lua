-- Jacob and Esau
-- One brother dying no longer ends the run. He disappears until the next
-- floor, when he comes back with only red hearts. If the remaining brother
-- dies too, that is a normal death.
-- The hit that would kill the first brother is cancelled, so no extra life is
-- spent on it.

local DROP_TAP_WINDOW = 24 -- 0.8 seconds from the first press to the fourth
local DROP = ButtonAction.ACTION_DROP

local BLOCKED_ACTIONS = {
	[ButtonAction.ACTION_SHOOTLEFT] = true,
	[ButtonAction.ACTION_SHOOTRIGHT] = true,
	[ButtonAction.ACTION_SHOOTUP] = true,
	[ButtonAction.ACTION_SHOOTDOWN] = true,
	[ButtonAction.ACTION_BOMB] = true,
	[ButtonAction.ACTION_ITEM] = true,
	[ButtonAction.ACTION_PILLCARD] = true,
}

return function(ctx)
	local mod, game = ctx.mod, ctx.game

	ctx.data.jacob_esau = {
		spectre = 0, -- PlayerType of the brother who is currently a spectre, 0 for none
	}
	local data = ctx.data.jacob_esau

	local function isBrother(player)
		local t = player:GetPlayerType()
		return t == PlayerType.PLAYER_JACOB or t == PlayerType.PLAYER_ESAU
	end

	local function findBrother(playerType)
		for i = 0, game:GetNumPlayers() - 1 do
			local p = Isaac.GetPlayer(i)
			if p:GetPlayerType() == playerType then
				return p
			end
		end
		return nil
	end

	local function isSpectre(player)
		return data.spectre ~= 0 and player:GetPlayerType() == data.spectre
	end

	local function totalHealth(player)
		return player:GetHearts() + player:GetSoulHearts() + player:GetBoneHearts()
	end

	-- A spectre needs some health or the game treats him as dead again.
	local function keepSpectreAlive(player)
		if totalHealth(player) > 0 then
			return
		end
		if player:GetMaxHearts() > 0 then
			player:AddHearts(1)
		else
			player:AddSoulHearts(1)
		end
	end

	local function holdSpectre(player)
		player.Visible = false
		player.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE
		-- Keep the real twin for input routing, at the same camera target.
		local survivor = player:GetOtherTwin()
		if survivor then
			player.Position = survivor.Position
			player.Velocity = survivor.Velocity
		end
		keepSpectreAlive(player)
	end

	-- How many half hearts of damage he can take before dying.
	local function effectiveHealth(player)
		return totalHealth(player) + player:GetEternalHearts()
	end

	local refresh = true
	local function makeSpectre(victim)
		refresh = true
		data.spectre = victim:GetPlayerType()
		ctx.save()
		holdSpectre(victim)
		ctx.showText(victim:GetName() .. " fell", "Vengeance until next floor")
		ctx.log("jacob_esau: " .. victim:GetName() .. " became a spectre")
	end

	local function reviveSpectre()
		refresh = true
		local player = findBrother(data.spectre)
		data.spectre = 0
		ctx.save()
		if not player then
			return
		end
		player.Visible = true
		player.EntityCollisionClass = EntityCollisionClass.ENTCOLL_ALL
		player:AddSoulHearts(-player:GetSoulHearts())
		if player:GetMaxHearts() + player:GetBoneHearts() == 0 then
			player:AddMaxHearts(2)
		end
		player:AddHearts(99)
		ctx.showText(player:GetName() .. " returns", "red hearts only")
		ctx.log("jacob_esau: " .. player:GetName() .. " revived")
	end

	-- Both players have finished moving, whichever brother fell.
	local function syncSpectre()
		if data.spectre == 0 then
			return
		end
		local player = findBrother(data.spectre)
		if player then
			holdSpectre(player)
		end
	end
	mod:AddCallback(ModCallbacks.MC_POST_UPDATE, syncSpectre)

	-- The killing blow is cancelled before it lands, so nobody ever enters the
	-- death animation and no extra life (1UP, Boss Reset) gets spent.
	mod:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, function(_, entity, amount, flags)
		local player = entity:ToPlayer()
		if not player or not isBrother(player) then
			return
		end
		if isSpectre(player) then
			return false
		end
		if data.spectre ~= 0 then
			return -- the last brother standing dies normally
		end
		if flags & (DamageFlag.DAMAGE_FAKE | DamageFlag.DAMAGE_NOKILL) ~= 0 then
			return
		end
		if player:GetDamageCooldown() > 0 then
			return -- invincibility frames, the hit will not land
		end
		if player:GetEffects():HasCollectibleEffect(CollectibleType.COLLECTIBLE_HOLY_MANTLE) then
			return -- the shield eats this hit
		end
		if amount < effectiveHealth(player) then
			return
		end
		local other = player:GetOtherTwin()
		if not other or other:IsDead() or totalHealth(other) == 0 then
			return
		end
		makeSpectre(player)
		return false
	end, EntityType.ENTITY_PLAYER)

	local function dropInventory(player)
		local room = game:GetRoom()
		for _ = 1, player:GetMaxTrinkets() do
			player:DropTrinket(room:FindFreePickupSpawnPosition(player.Position), false)
		end
		-- Empty the higher slots first because dropping a pocket item shifts the rest.
		for slot = 3, 0, -1 do
			if player:GetCard(slot) ~= 0 or player:GetPill(slot) ~= 0 then
				player:DropPocketItem(slot, room:FindFreePickupSpawnPosition(player.Position))
			end
		end
	end

	mod:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, function(_, player)
		if not isBrother(player) or isSpectre(player) or player:IsDead()
			or not player.ControlsEnabled or player.ControlsCooldown > 0 then
			return
		end
		if not Input.IsActionTriggered(DROP, player.ControllerIndex) then
			return
		end
		local state = player:GetData()
		local taps = state.betterIsaacDropTaps or {}
		local frame = game:GetFrameCount()
		while taps[1] and frame - taps[1] > DROP_TAP_WINDOW do
			table.remove(taps, 1)
		end
		taps[#taps + 1] = frame
		state.betterIsaacDropTaps = taps
		if #taps == 4 then
			state.betterIsaacDropTaps = nil
			dropInventory(player)
		end
	end)

	local dropQueryPlayer
	mod:AddCallback(ModCallbacks.MC_INPUT_ACTION, function(_, entity, hook, action)
		local previousDropQuery = dropQueryPlayer
		dropQueryPlayer = nil
		if action ~= DROP then
			return
		end
		if not entity then
			-- Esau's movement lock reads RT without a player. Only override
			-- that shared query when these twins are the only players.
			if hook == InputHook.IS_ACTION_PRESSED and data.spectre == PlayerType.PLAYER_JACOB
				and game:GetNumPlayers() == 2 and not game:IsPaused() then
				return false
			end
			return
		end
		local player = entity:ToPlayer()
		if not player or not isBrother(player) then
			return
		end
		-- Repentance checks DROP triggered (swap), then DROP pressed
		-- (advance the inventory drop timer). Other held reads select
		-- the brother's active/pocket item and must see the real button.
		if hook == InputHook.IS_ACTION_TRIGGERED then
			dropQueryPlayer = GetPtrHash(player)
		elseif hook == InputHook.IS_ACTION_PRESSED and previousDropQuery == GetPtrHash(player) then
			return false
		end
	end)

	mod:AddCallback(ModCallbacks.MC_INPUT_ACTION, function(_, entity, hook, action)
		if not entity or data.spectre == 0 or not BLOCKED_ACTIONS[action] then
			return
		end
		local player = entity:ToPlayer()
		if not player or not isSpectre(player) then
			return
		end
		if hook == InputHook.GET_ACTION_VALUE then
			return 0
		end
		return false
	end)

	mod:AddCallback(ModCallbacks.MC_PRE_PICKUP_COLLISION, function(_, _, collider)
		local player = collider:ToPlayer()
		if player and isSpectre(player) then
			return true
		end
	end)

	mod:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, function()
		-- A new run also fires this, at frame 0, before saved data is reset.
		if data.spectre ~= 0 and game:GetFrameCount() > 0 then
			reviveSpectre()
		end
	end)

	mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, isContinued)
		refresh = true
		if isContinued then
			syncSpectre()
		else
			data.spectre = 0
			ctx.save()
		end
	end)

	local function pair(p)
		if data.spectre ~= 0 or not isBrother(p) or p:IsDead() then return end
		local twin = p:GetOtherTwin()
		if twin and isBrother(twin) and not twin:IsDead() then return twin end
	end

	local stats = CacheFlag.CACHE_DAMAGE | CacheFlag.CACHE_FIREDELAY | CacheFlag.CACHE_SPEED
	local flight = CacheFlag.CACHE_FLYING
	local function enraged(p)
		return data.spectre ~= 0 and isBrother(p) and not isSpectre(p)
			and p:GetOtherTwin() ~= nil
	end

	mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, function(_, p, flag)
		if not isBrother(p) then return end
		if flag == flight then
			-- Sample native flight before sharing. A borrowed ability must
			-- never become the source when the original item is lost.
			local state = p:GetData()
			if state.abiOwnFlight ~= p.CanFly then
				state.abiOwnFlight = p.CanFly
				state.abiFlightChanged = true
			end
			local twin = p:GetOtherTwin()
			if twin and twin:GetData().abiOwnFlight then p.CanFly = true end
		elseif enraged(p) then
			if flag == CacheFlag.CACHE_DAMAGE then
				p.Damage = p.Damage * 1.4
			elseif flag == CacheFlag.CACHE_FIREDELAY then
				p.MaxFireDelay = (p.MaxFireDelay + 1) / 1.2 - 1
			elseif flag == CacheFlag.CACHE_SPEED then
				p.MoveSpeed = p.MoveSpeed + 0.2
			end
		end
	end)

	-- Defer cache changes until outside damage and cache callbacks.
	mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
		local full = refresh
		refresh = false
		for i = 0, game:GetNumPlayers() - 1 do
			local p = Isaac.GetPlayer(i)
			if isBrother(p) then
				local state = p:GetData()
				if full or state.abiOwnFlight == nil then
					p:AddCacheFlags(stats | flight)
					p:EvaluateItems()
				end
				if state.abiFlightChanged then
					state.abiFlightChanged = nil
					local twin = p:GetOtherTwin()
					if twin then
						twin:AddCacheFlags(flight)
						twin:EvaluateItems()
					end
				end
				if enraged(p) then
					p:SetColor(Color(1, .65, .65, 1, .18, 0, 0), 2, 1, false, false)
				end
			end
		end
	end)

	for _, name in ipairs({ "formation", "hearts", "crossfire" }) do
		(include or require)("features.twins." .. name)(ctx, pair)
	end
end
