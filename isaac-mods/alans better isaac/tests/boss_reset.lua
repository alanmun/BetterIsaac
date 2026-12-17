-- Run from the mod directory with lua tests/boss_reset.lua.
RoomType = { ROOM_BOSS = 5, ROOM_BOSSRUSH = 17 }
CollectibleType = { COLLECTIBLE_1UP = 11 }
ModCallbacks = { MC_POST_PLAYER_UPDATE = 1, MC_POST_NEW_ROOM = 2, MC_POST_GAME_STARTED = 3 }
function GetPtrHash(p) return p end

local function check(kind, bosses, eligible, challenge)
	local callbacks, room, player = {}, {}, {}
	local dead, lives, oneUps, hearts, charge = false, 1, 0, "BBSSB", 4
	local alive = 0
	function room:GetType() return kind end
	function room:GetAliveBossesCount() return alive end
	function player:IsDead() return dead end
	function player:GetExtraLives() return lives end
	function player:WillPlayerRevive() return false end
	function player:GetCollectibleNum() return oneUps end
	function player:AddCollectible(id)
		assert(id == 11)
		oneUps = oneUps + 1
	end
	function player:GetHearts() return 0 end
	function player:GetSoulHearts() return #hearts end
	function player:IsBlackHeart(i) return hearts:sub(i, i) == "B" end
	function player:AddSoulHearts(n)
		if n < 0 then
			hearts = hearts:sub(1, #hearts + n)
		else
			hearts = hearts .. string.rep("S", n)
		end
	end
	function player:AddBlackHearts(n) hearts = hearts .. string.rep("B", n) end
	function player:GetActiveCharge() return charge end
	function player:GetBatteryCharge() return 0 end
	function player:SetActiveCharge(n) charge = n end
	Isaac = { GetPlayer = function() return player end }
	local function noop() end
	local ctx = {
		data = {}, log = noop, save = noop, showText = noop,
		mod = { AddCallback = function(_, event, fn) callbacks[event] = fn end },
		game = {
			Challenge = challenge,
			GetRoom = function() return room end,
			GetNumPlayers = function() return 1 end,
		},
	}
	dofile("features/boss_reset.lua")(ctx)
	callbacks[3](nil, false)
	callbacks[2]()
	alive, dead, hearts, charge = bosses, true, "", 0
	callbacks[1](nil, player)
	assert(oneUps == 0, "vanilla life takes priority")
	lives = 0
	callbacks[1](nil, player)
	assert(oneUps == (eligible and 1 or 0))
	if not eligible then return end
	kind, alive = 1, 0
	callbacks[2]() -- 1UP takes the player outside before the next update
	oneUps, dead, hearts = 0, false, "SS"
	callbacks[1](nil, player)
	assert(ctx.data.boss_reset.used and hearts == "BBSSB" and charge == 4)
	alive, dead = 1, true
	callbacks[1](nil, player)
	assert(oneUps == 0, "only one reset per run")
end

for _, challenge in ipairs({ 0, 1 }) do
	check(1, 5, true, challenge) -- The Chest, room 1.79
	check(1, 0, false, challenge)
	check(11, 1, true, challenge)
	check(11, 0, false, challenge)
	check(5, 0, true, challenge)
	check(17, 0, true, challenge)
end
print("12 boss reset cases passed")
