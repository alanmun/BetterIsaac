-- Boss Reset
-- Once per run, dying during a boss fight revives you outside the door to
-- retry the fight. It works by handing the dying player a 1UP, so the game's
-- own revive does the heavy lifting. Vanilla extra lives are always used
-- first; this only steps in when nothing else would save you.

return function(ctx)
	local mod, game = ctx.mod, ctx.game
	local ONE_UP = CollectibleType.COLLECTIBLE_1UP

	ctx.data.boss_reset = {
		used = false, -- reset already spent this run
	}
	local data = ctx.data.boss_reset

	-- Not persisted.
	local pending = nil -- { index = player index, oneUpsBefore = n } while a reset is in flight
	local snapshots = {} -- health on entering the room, keyed by player index

	local function inBossFight()
		local room = game:GetRoom()
		local roomType = room:GetType()
		return roomType == RoomType.ROOM_BOSS
			or roomType == RoomType.ROOM_BOSSRUSH
			or room:GetAliveBossesCount() > 0 -- e.g. normal rooms on The Chest
	end

	local function playerIndex(player)
		for i = 0, game:GetNumPlayers() - 1 do
			if GetPtrHash(Isaac.GetPlayer(i)) == GetPtrHash(player) then
				return i
			end
		end
		return 0
	end

	-- Soul health is measured in halves. Odd indices identify each heart's color.
	local function soulColors(player)
		local black = {}
		for i = 1, player:GetSoulHearts(), 2 do
			black[i] = player:IsBlackHeart(i)
		end
		return black
	end

	local function takeSnapshots()
		snapshots = {}
		for i = 0, game:GetNumPlayers() - 1 do
			local p = Isaac.GetPlayer(i)
			snapshots[i] = {
				hearts = p:GetHearts(),
				soul = p:GetSoulHearts(),
				black = soulColors(p),
				charge = p:GetActiveCharge() + p:GetBatteryCharge(),
			}
		end
	end

	-- The 1UP revive already refills red hearts. This tops up anything you
	-- walked into the fight with that it did not give back.
	local function topUp(player, snap)
		if not snap then
			return
		end
		local missingHearts = snap.hearts - player:GetHearts()
		if missingHearts > 0 then
			player:AddHearts(missingHearts)
		end
		-- Keep any extra health from the revive. Rebuild only the suffix
		-- starting at the first missing, partial, or wrong-color heart.
		local current = player:GetSoulHearts()
		local total = math.max(current, snap.soul)
		for i = 1, snap.soul, 2 do
			if current < math.min(i + 1, snap.soul) or player:IsBlackHeart(i) ~= snap.black[i] then
				local black = soulColors(player)
				if current >= i then
					player:AddSoulHearts(-(current - i + 1))
				end
				for j = i, total, 2 do
					local amount = math.min(2, total - j + 1)
					local isBlack = black[j]
					if j <= snap.soul then
						isBlack = snap.black[j]
					end
					if isBlack then
						player:AddBlackHearts(amount)
					else
						player:AddSoulHearts(amount)
					end
				end
				break
			end
		end
		if player:GetActiveCharge() + player:GetBatteryCharge() < snap.charge then
			player:SetActiveCharge(snap.charge)
		end
	end

	local function finishReset(player)
		local p = pending
		pending = nil
		if player:GetCollectibleNum(ONE_UP) > p.oneUpsBefore then
			-- Some other extra life fired first, so ours was never spent.
			player:RemoveCollectible(ONE_UP)
			ctx.log("boss reset: another revive took priority, kept for later")
			return
		end
		data.used = true
		ctx.save()
		topUp(player, snapshots[p.index])
		ctx.showText("Boss Reset used", "no more retries this run")
		ctx.log("boss reset: spent")
	end

	mod:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, function(_, player)
		if pending then
			if pending.index == playerIndex(player) and not player:IsDead() then
				finishReset(player)
			end
			return
		end
		if data.used or not player:IsDead() or not inBossFight() then
			return
		end
		if player:GetExtraLives() > 0 or player:WillPlayerRevive() then
			return -- let the vanilla extra life go first
		end
		pending = {
			index = playerIndex(player),
			oneUpsBefore = player:GetCollectibleNum(ONE_UP),
		}
		player:AddCollectible(ONE_UP, 0, false)
		ctx.log("boss reset: death during boss fight, granting reset")
	end)

	mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function()
		-- Bosses can spawn after entry. Preserve the original snapshot during revival.
		if not pending then
			takeSnapshots()
		end
	end)

	mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, isContinued)
		pending = nil
		if isContinued then
			return
		end
		data.used = false
		ctx.save()
		ctx.showText("Boss Reset", "one boss retry this run")
	end)
end
