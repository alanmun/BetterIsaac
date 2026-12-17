local C, F = CollectibleType, TearFlags
local effects = {
	{ C.COLLECTIBLE_COMMON_COLD, F.TEAR_POISON, 42 },
	{ C.COLLECTIBLE_SPIDER_BITE, F.TEAR_SLOW, 43 },
	{ C.COLLECTIBLE_MOMS_PERFUME, F.TEAR_FEAR, 44 },
}
return function(api)
	api.mod:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, function(_, tear)
		if not api.active() or not tear.SpawnerEntity then return end
		local p = tear.SpawnerEntity:ToPlayer()
		if not p then return end
		local s = api.state.tears
		for _, effect in ipairs(effects) do
			local item, flag, shift = table.unpack(effect)
			local key = p.InitSeed .. ":" .. item
			if not p:HasCollectible(item) or tear:HasTearFlags(flag) then
				s[key] = nil
			elseif api.miss(s, key, 12, .04, tear.InitSeed, shift) then
				tear:AddTearFlags(flag)
			end
		end
	end)
end
