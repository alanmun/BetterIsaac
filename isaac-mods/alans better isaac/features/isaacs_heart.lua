local HEART = FamiliarVariant.ISAACS_HEART
local FOLLOW_DISTANCE = 12
local VANILLA_SPOKES = 8
local SPOKE_ANGLE = 360 / VANILLA_SPOKES

return function(ctx)
	ctx.mod:AddCallback(ModCallbacks.MC_FAMILIAR_UPDATE, function(_, heart)
		local player = heart.Player
		if not player then
			return
		end

		local data = heart:GetData()
		if player.Velocity:LengthSquared() > 0.25 then
			data.betterIsaacHeartHeading = player.Velocity:Normalized()
		end
		local heading = data.betterIsaacHeartHeading or Vector(0, 1)
		local target = player.Position - heading * FOLLOW_DISTANCE
		heart.Position = ctx.game:GetRoom():GetClampedPosition(target, heart.Size)
		heart.Velocity = Vector.Zero
	end, HEART)

	ctx.mod:AddCallback(ModCallbacks.MC_POST_TEAR_INIT, function(_, tear)
		if tear.SpawnerType ~= EntityType.ENTITY_FAMILIAR or tear.SpawnerVariant ~= HEART then
			return
		end
		local heart = tear.SpawnerEntity
		if not heart or not heart:GetSprite():IsPlaying("ChargeAttack") then
			return
		end

		-- The first native blood tear gives us the burst's origin, speed and angle.
		-- Record the frame first because each new tear also runs this callback.
		local data = heart:GetData()
		if data.betterIsaacHeartBurstFrame == heart.FrameCount then
			return
		end
		data.betterIsaacHeartBurstFrame = heart.FrameCount
		for spoke = 0, VANILLA_SPOKES - 1 do
			local velocity = tear.Velocity:Rotated((spoke + 0.5) * SPOKE_ANGLE)
			local extra = Isaac.Spawn(EntityType.ENTITY_TEAR, TearVariant.BLOOD, 0,
				tear.Position, velocity, heart):ToTear()
			if extra then
				extra.CollisionDamage = 8 -- vanilla sets this after the tear init callback
			end
		end
	end, TearVariant.BLOOD)
end
