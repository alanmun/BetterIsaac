local H = HeartSubType
local red = { [H.HEART_FULL] = true, [H.HEART_HALF] = true, [H.HEART_DOUBLEPACK] = true }
local soul = { [H.HEART_SOUL] = true, [H.HEART_HALF_SOUL] = true, [H.HEART_BLACK] = true }

local function health(p)
	return p:GetHearts() + p:GetSoulHearts() + p:GetBoneHearts()
end

return function(ctx, pair)
	ctx.mod:AddCallback(ModCallbacks.MC_PRE_PICKUP_COLLISION, function(_, pickup, collider)
		local p = collider:ToPlayer()
		if not p or pickup.Price ~= 0 or pickup:IsShopItem() or pickup.Wait > 0
			or pickup.OptionsPickupIndex ~= 0 or pickup:IsDead() then return end
		local twin = pair(p)
		if not twin or Input.IsActionPressed(ButtonAction.ACTION_DROP, p.ControllerIndex) then return end
		local kind = pickup.SubType
		local canTake
		if red[kind] then
			canTake = function(player) return player:CanPickRedHearts() end
		elseif soul[kind] then
			canTake = function(player) return player:CanPickSoulHearts() end
		else
			return
		end
		if not canTake(twin) or (canTake(p) and health(p) <= health(twin)) then return end

		-- Move the actual heart. Native collision handles healing, black
		-- heart order, pickup sounds, item synergies and removal exactly once.
		pickup.Position = twin.Position
		pickup.Velocity = Vector.Zero
		return true
	end, PickupVariant.PICKUP_HEART)
end
