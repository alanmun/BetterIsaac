-- Jacob leads. Leave nearby twins alone so side-by-side aiming, two
-- pedestal pickups and double bombs still work without fighting the stick.
local function clear(room, pos, flying)
	if not room:IsPositionInRoom(pos, 8) then return false end
	local grid = room:GetGridEntityFromPos(pos)
	if not grid then return true end
	local t = grid:GetType()
	if t == GridEntityType.GRID_SPIKES or t == GridEntityType.GRID_SPIKES_ONOFF
		or t == GridEntityType.GRID_FIREPLACE then return false end
	return grid.CollisionClass == GridCollisionClass.COLLISION_NONE
		or (flying and (t == GridEntityType.GRID_PIT or t == GridEntityType.GRID_ROCK))
end

local function pathClear(room, from, to, flying)
	local delta = to - from
	local steps = math.ceil(delta:Length() / 10)
	for i = 1, steps do
		if not clear(room, from + delta * (i / steps), flying) then return false end
	end
	return true
end

-- Search neighboring floor tiles only when the direct path is blocked.
-- Return the first step of a route, never move the player by teleport.
local function route(room, from, to, flying)
	if pathClear(room, from, to, flying) then return to end
	local width = room:GetGridWidth()
	local start = room:GetGridIndex(from)
	local queue, visited = { start }, { [start] = true }
	local head = 1
	while head <= #queue do
		local index = queue[head]
		head = head + 1
		local pos = index == start and from or room:GetGridPosition(index)
		for _, step in ipairs({ -1, 1, -width, width }) do
			local n = index + step
			if not visited[n] and n >= 0 and n < room:GetGridSize() then
				local nextPos = room:GetGridPosition(n)
				if pos:Distance(nextPos) < 75 and pathClear(room, pos, nextPos, flying) then
					local first = index == start and nextPos or visited[index]
					if pathClear(room, nextPos, to, flying) then return first end
					visited[n] = first
					queue[#queue + 1] = n
				end
			end
		end
	end
end

local function regroup(game, leader, follower)
	if not leader.ControlsEnabled or not follower.ControlsEnabled
		or leader.ControlsCooldown > 0 or follower.ControlsCooldown > 0 then return end
	local state = follower:GetData()
	local from, to = follower.Position, leader.Position
	local distance = from:Distance(to)
	local room = game:GetRoom()
	local seed = room:GetSpawnSeed()
	local held = Input.IsActionPressed(ButtonAction.ACTION_DROP, leader.ControllerIndex)
	local regroupNow = state.abiRoom ~= seed or state.abiHeld
	state.abiRoom, state.abiHeld = seed, held
	if held or distance <= 30 then
		state.abiRegroup = nil
	elseif regroupNow or distance > 44 or state.abiRegroup then
		local frame = game:GetFrameCount()
		local plan = state.abiRegroup
		if not plan or frame >= plan.untilFrame or plan.seed ~= seed
			or (plan.goal and from:Distance(plan.goal) < 10) then
			plan = { goal = route(room, from, to, follower.CanFly),
				untilFrame = frame + 5, seed = seed }
			state.abiRegroup = plan
		end
		if plan.goal and pathClear(room, from, plan.goal, follower.CanFly) then
			local speed = math.min(leader.Velocity:Length() + 4, 12, from:Distance(plan.goal))
			local velocity = (plan.goal - from):Resized(speed)
			local ahead = from + velocity:Resized(follower.Size + speed)
			local enemies = Isaac.FindInRadius(ahead, follower.Size + 12, EntityPartition.ENEMY)
			local safe = clear(room, ahead, follower.CanFly)
			for _, enemy in ipairs(enemies) do
				if not enemy:HasEntityFlags(EntityFlag.FLAG_FRIENDLY)
					and from:Distance(enemy.Position) > ahead:Distance(enemy.Position) then
					safe = false
				end
			end
			if safe then follower.Velocity = velocity end
		end
	end
end

return function(ctx, pair)
	local game = ctx.game
	ctx.mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
		for i = 0, game:GetNumPlayers() - 1 do
			local leader = Isaac.GetPlayer(i)
			if leader:GetPlayerType() == PlayerType.PLAYER_JACOB then
				local follower = pair(leader)
				if follower then regroup(game, leader, follower) end
			end
		end
	end)
end
