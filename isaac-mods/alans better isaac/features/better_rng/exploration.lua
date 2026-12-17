local R, G = RoomType, GridEntityType
local optional = {
	[R.ROOM_LIBRARY] = true, [R.ROOM_DICE] = true, [R.ROOM_CHEST] = true,
	[R.ROOM_ARCADE] = true, [R.ROOM_PLANETARIUM] = true,
}
return function(api)
	local game = api.game
	api.mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function()
		local room = game:GetRoom()
		if not api.active() or not room:IsFirstVisit() or room:GetType() ~= R.ROOM_DEFAULT then return end
		local level = game:GetLevel()
		if level:GetStage() > 8 or level:IsAscent() then return end
		local s = api.state.exploration
		local seed = room:GetSpawnSeed()
		-- Scan generated rooms, so ignoring a library cannot earn a bonus.
		-- Defer until a non-starting room, after saved state has loaded.
		local floor = level:GetDungeonPlacementSeed()
		if s.floor ~= floor and level:GetCurrentRoomIndex() ~= level:GetStartingRoomIndex() then
			s.floor = floor
			local rooms = level:GetRooms()
			local seen = false
			for i = 0, rooms.Size - 1 do
				local desc = rooms:Get(i)
				if desc.Data and optional[desc.Data.Type] then seen = true break end
			end
			if seen then
				s.rooms = 0
			elseif api.miss(s, "rooms", 3, .25, floor, 40) then
				-- Let the player choose a red room without rewriting the map.
				api.drop(PickupVariant.PICKUP_TAROTCARD, Card.CARD_CRACKED_KEY, room:GetCenterPos())
			end
		end
		local rocks = {}
		for i = 0, room:GetGridSize() - 1 do
			local grid = room:GetGridEntity(i)
			if grid then
				local kind = grid:GetType()
				if kind == G.GRID_ROCKT or kind == G.GRID_ROCK_SS then
					s.rocks = 0
					return
				end
				if kind == G.GRID_ROCK and grid.State < 2 then
					rocks[#rocks + 1] = grid
				end
			end
		end
		if #rocks > 0 and api.miss(s, "rocks", 10, .06, seed, 41) then
			local rock = rocks[1 + seed % #rocks]
			rock:SetType(G.GRID_ROCKT)
			rock:ToRock():UpdateAnimFrame()
		end
	end)
end
