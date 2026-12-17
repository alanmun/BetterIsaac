local WINDOW, DURATION = 15, 60 -- 30 game updates per second
local function owner(entity)
	-- Follow tears, lasers and bombs back to the firing player.
	for _ = 1, 4 do
		if not entity or not entity:Exists() then return end
		local player = entity:ToPlayer()
		if player then return player end
		entity = entity.SpawnerEntity
	end
end

return function(ctx, pair)
	local replacing = false
	ctx.mod:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, function(_, target, amount, flags, source, countdown)
		if replacing or amount <= 0 or not target:IsVulnerableEnemy()
			or flags & (DamageFlag.DAMAGE_FAKE | DamageFlag.DAMAGE_CLONES) ~= 0 then return end
		local p = owner(source.Entity)
		local twin = p and pair(p)
		if not twin then return end
		local id = p:GetPlayerType() == PlayerType.PLAYER_JACOB and p.InitSeed or twin.InitSeed
		local data, frame = target:GetData(), ctx.game:GetFrameCount()
		local mark = data.abiCrossfire
		if not mark or mark.id ~= id then
			mark = { id = id }
			data.abiCrossfire = mark
		end
		local other = mark[twin:GetPlayerType()]
		mark[p:GetPlayerType()] = frame
		if other and frame - other <= WINDOW then
			mark.expires = frame + DURATION
			target:SetColor(Color(1, .72, .72, 1, .25, .08, .08), DURATION, 1, false, false)
		end
		if mark.expires and frame < mark.expires then
			-- Stock Repentance cannot edit the amount in place.
			replacing = true
			target:TakeDamage(amount * 1.2, flags, source, countdown)
			replacing = false
			return false
		end
	end)
end
