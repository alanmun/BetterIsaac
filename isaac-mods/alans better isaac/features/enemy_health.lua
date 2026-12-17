-- Enemy Health
-- Every enemy and boss has 1% more health. This is the price of the free boss
-- retry (boss_reset.lua): too small to notice most of the time, but now and
-- then it means a few more hits.

local HEALTH_MULTIPLIER = 1.01

return function(ctx)
	-- Applied on the enemy's first update rather than on init, so it stacks on
	-- top of champion and other spawn-time health changes instead of being
	-- overwritten by them. GetData() is wiped when an enemy respawns, so each
	-- spawn is scaled exactly once.
	ctx.mod:AddCallback(ModCallbacks.MC_NPC_UPDATE, function(_, npc)
		local data = npc:GetData()
		if data.betterIsaacHealthScaled then
			return
		end
		data.betterIsaacHealthScaled = true
		if npc:HasEntityFlags(EntityFlag.FLAG_FRIENDLY) then
			return
		end
		npc.MaxHitPoints = npc.MaxHitPoints * HEALTH_MULTIPLIER
		npc.HitPoints = npc.HitPoints * HEALTH_MULTIPLIER
	end)
end
