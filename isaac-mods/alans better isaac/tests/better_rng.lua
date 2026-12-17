-- Run from the mod folder. Simulation uses independent seeded uniforms
-- as stand-ins for native rewards and the mod's private RNG streams.
local function enum()
	return setmetatable({}, { __index = function(_, key) return key end })
end
ModCallbacks, EntityType, PickupVariant, HeartSubType = enum(), enum(), enum(), enum()
BombSubType, KeySubType, CoinSubType, PlayerType = enum(), enum(), enum(), enum()
GridEntityType, RoomType, Card, TearFlags, CollectibleType = enum(), enum(), enum(), enum(), enum()
Vector = {}
local game = { Challenge = 0, frame = 0, floor = 1 }
local cb, drops, roll, grids, rooms = {}, {}, 0, {}, {Size = 0}
local pos = { Distance = function() return 0 end }
local p = { InitSeed = 19, Position = pos, Size = 5, coins = 0, red = 6, bombs = 0, keys = 0 }
local slot = { InitSeed = 47, Position = pos, Size = 10, Variant = 16 }
function slot:Exists() return true end
function slot:GetSprite() return self end
function slot:IsPlaying() return self.idle end
function p:IsDead() return false end
function p:Exists() return true end
function p:GetNumBombs() return self.bombs end
function p:GetNumKeys() return self.keys end
function p:GetNumCoins() return self.coins end
function p:GetHearts() return self.red end
function p:AddCoins(n) self.coins = self.coins+n end
function p:AddHearts(n) self.red = self.red+n end
function p:GetPlayerType() return 0 end
function p:HasGoldenBomb() return self.gold end
function p:HasGoldenKey() return false end
function p:CanPickSoulHearts() return self.soul end
function p:GetSoulHearts() return 0 end
function p:ToPlayer() return self end
function p:HasCollectible() return true end
function game:GetNumPlayers() return 1 end
function game:GetFrameCount() return self.frame end
function game:GetLevel() return self end
function game:GetRoom() return self end
function game:GetType() return RoomType.ROOM_DEFAULT end
function game:IsFirstVisit() return not self.revisit end
function game:IsGreedMode() return self.greed end
function game:GetStage() return 2 end
function game:IsAscent() return false end
function game:GetSpawnSeed() return 10 end
function game:GetAwardSeed() return 13 end
function game:GetDungeonPlacementSeed() return self.floor end
function game:GetCurrentRoomIndex() return 5 end
function game:GetStartingRoomIndex() return 2 end
function game:GetGridSize() return #grids end
function game:GetGridEntity(i) return grids[i+1] end
function game:GetRooms() return rooms end
function game:GetCenterPos() return pos end
function game:FindFreePickupSpawnPosition() return pos end
local rng = {}
function RNG() return rng end
function rng:SetSeed() end
function rng:RandomFloat() return roll or math.random() end
Isaac = {
	GetPlayer = function() return p end,
	Spawn = function(_, v, sub) drops[#drops+1] = sub end,
	FindByType = function() return {slot} end,
}
local ctx = { mod = {}, data = {}, game = game }
function ctx.mod:AddCallback(name, f)
	cb[name] = cb[name] or {}
	table.insert(cb[name], f)
end
local function fire(name, arg)
	for _, f in ipairs(cb["MC_" .. name]) do assert(f(nil, arg) == nil) end
end
dofile("features/better_rng.lua")(ctx)
local s = ctx.data.better_rng
local function clear(v)
	drops[1] = nil
	fire("PRE_SPAWN_CLEAN_AWARD")
	if v then fire("POST_PICKUP_INIT", {Variant=v, SubType=BombSubType.BOMB_NORMAL}) end
	fire("POST_UPDATE")
	return drops[1]
end
local V = PickupVariant
fire("POST_GAME_STARTED", false)
for i = 1, 7 do assert(not clear(V.PICKUP_HEART)) end
fire("POST_GAME_STARTED", true)
assert(clear(V.PICKUP_HEART) == BombSubType.BOMB_NORMAL)
assert(clear(V.PICKUP_BOMB) == KeySubType.KEY_NORMAL)
for i = 1, 2 do assert(not clear(V.PICKUP_BOMB)) end
assert(s.rewards.bomb == 0)
fire("POST_GAME_STARTED", false)
assert(not clear() and not clear() and clear() == CoinSubType.COIN_PENNY)
p.gold, p.keys, p.soul = true, 1, true
for i = 1, 23 do assert(not clear(V.PICKUP_COIN)) end
assert(clear(V.PICKUP_COIN) == HeartSubType.HEART_HALF_SOUL)
game.greed = true
for i = 1, 25 do assert(not clear()) end
game.greed = false
local rock = { State = 1, kind = GridEntityType.GRID_ROCK }
function rock:GetType() return self.kind end
function rock:SetType(kind) self.kind = kind end
function rock:ToRock() return self end
function rock:UpdateAnimFrame() self.updated = true end
grids[1] = rock
drops = {}
for i = 1, 10 do fire("POST_NEW_ROOM") end
assert(rock.updated and rock.kind == GridEntityType.GRID_ROCKT and #drops == 0)
for i = 2, 3 do game.floor = i fire("POST_NEW_ROOM") end
assert(drops[1] == Card.CARD_CRACKED_KEY)
local tear = { InitSeed = 20, SpawnerEntity = p }
function tear:HasTearFlags(f) return self[f] end
function tear:AddTearFlags(f) self[f] = true end
for i = 1, 11 do fire("POST_FIRE_TEAR", tear) end
assert(not tear.TEAR_FEAR)
tear.TEAR_POISON = true
fire("POST_FIRE_TEAR", tear)
assert(tear.TEAR_POISON and tear.TEAR_FEAR and tear.TEAR_SLOW)
for variant, first in pairs({[16]=6,[4]=12,[5]=10,[2]=18}) do
	slot.Variant = variant
	local cost = variant == 16 and 5 or (variant == 4 and 1 or 0)
	local hp = cost == 0 and 1 or 0
	p.coins, p.red = 80, 40
	fire("POST_NEW_ROOM")
	fire("POST_UPDATE")
	for i = 1, first do
		slot.idle = false
		p.coins, p.red = p.coins-cost, p.red-hp
		fire("POST_UPDATE")
		game.frame, slot.idle = game.frame+4, true
		fire("POST_UPDATE")
	end
	assert(p.coins == 80-cost*(first-1) and p.red == 40-hp*(first-1))
end
slot.idle, slot.Variant = false, 16
s.payments["47"] = 5
p.coins = p.coins-5
fire("POST_UPDATE")
fire("POST_PICKUP_INIT", { Variant=V.PICKUP_COLLECTIBLE, Position=pos })
assert(s.payments["47"] == nil)
print("Better RNG callback tests passed")

math.randomseed(174)
roll, p.gold, p.soul, p.coins = nil, false, false, 0
local noBomb, noKey, afterB, afterK, extra = 0, 0, 0, 0, 0
for run = 1, 100000 do
	fire("POST_GAME_STARTED", false)
	p.bombs, p.keys, p.coins = 0, 0, 0
	local b, k = false, false
	for i = 1, 20 do
		local r, v = math.random()
		if r < .15 then v, b, p.bombs = V.PICKUP_BOMB, true, 1
		elseif r < .35 then v, k, p.keys = V.PICKUP_KEY, true, 1
		elseif r < .50 then v, p.coins = V.PICKUP_COIN, 1
		elseif r < .78 then v = V.PICKUP_HEART end
		local sub = clear(v)
		if sub then
			extra = extra+1
			if sub == BombSubType.BOMB_NORMAL then p.bombs = 1
			elseif sub == KeySubType.KEY_NORMAL then p.keys = 1
			else p.coins = 1 end
		end
	end
	if not b then noBomb = noBomb+1 end
	if not k then noKey = noKey+1 end
	if p.bombs == 0 then afterB = afterB+1 end
	if p.keys == 0 then afterK = afterK+1 end
end
print("No bomb", noBomb, afterB, "No key", noKey, afterK, "Extras per 20 clears", extra/100000)
assert(afterB < noBomb/2 and afterK < noKey/2 and extra < 100000)
