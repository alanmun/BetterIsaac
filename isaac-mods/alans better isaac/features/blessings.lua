-- Carry the game's floor-local Angel modifier until a deal actually appears.
-- This leaves both the odds of a door and the Angel/Devil roll to Isaac.
local DEAL_ROOM = GridRooms.ROOM_DEVIL_IDX -- shared by both types, unlike the Stairway shop
local EPSILON = 0.00001

return function(ctx)
	local mod, game = ctx.mod, ctx.game
	local data = { bonus = 0, seen = false }
	ctx.data.blessings = data
	local running = false

	local function dealAppeared(level)
		if level:GetCurrentRoomIndex() == DEAL_ROOM then
			return true -- Joker, red chest or sacrifice teleport
		end
		local room = game:GetRoom()
		if room:GetType() ~= RoomType.ROOM_BOSS then
			return false
		end
		for slot = 0, DoorSlot.NUM_DOOR_SLOTS - 1 do
			local door = room:GetDoor(slot)
			if door and (door.TargetRoomIndex == DEAL_ROOM
				or door.TargetRoomType == RoomType.ROOM_ANGEL or door.TargetRoomType == RoomType.ROOM_DEVIL) then
				return true
			end
		end
		return false
	end

	local function update()
		if not running then
			return
		end
		local level = game:GetLevel()
		local bonus = math.max(0, level:GetAngelRoomChance())
		-- One deal per floor. A later blessing must survive a return to
		-- the same boss room, even if the door is still there.
		if not data.seen and dealAppeared(level) then
			data.seen = true
			if bonus > 0 then
				level:AddAngelRoomChance(-bonus)
				ctx.log("blessings: spent on deal room")
			end
			data.bonus = 0
			ctx.save()
		elseif math.abs(bonus - data.bonus) > EPSILON then
			data.bonus = bonus
			ctx.save()
		end
	end

	-- Isaac calls NEW_LEVEL before GAME_STARTED on both start and continue.
	mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, continued)
		running = true
		if not continued then
			data.bonus, data.seen = 0, false
			ctx.save()
		else
			-- A continue may already have restored the floor modifier.
			local level = game:GetLevel()
			local missing = data.bonus - level:GetAngelRoomChance()
			if data.bonus > 0 and missing > EPSILON then
				level:AddAngelRoomChance(missing)
			end
		end
		update()
	end)

	mod:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, function()
		-- Quick restarts can begin a new run before the exit handler runs.
		if not running or game:GetFrameCount() == 0 then
			return
		end
		data.seen = false
		if data.bonus > 0 then
			game:GetLevel():AddAngelRoomChance(data.bonus)
			ctx.log("blessings: carried Angel bonus " .. data.bonus)
		end
		ctx.save()
	end)

	mod:AddCallback(ModCallbacks.MC_POST_UPDATE, update)
	mod:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT, function()
		running = false
	end)
end
