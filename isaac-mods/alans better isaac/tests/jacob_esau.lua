-- Run from the mod directory with lua tests/jacob_esau.lua.
local function enum() return setmetatable({}, {__index = function(_, k) return k end}) end
ModCallbacks, ButtonAction, EntityType, PlayerType = enum(), enum(), enum(), enum()
HeartSubType, PickupVariant, CollectibleType, EntityCollisionClass = enum(), enum(), enum(), enum()
GridCollisionClass, GridEntityType, EntityPartition, EntityFlag = enum(), enum(), enum(), enum()
DamageFlag = { DAMAGE_FAKE = 1, DAMAGE_NOKILL = 2, DAMAGE_CLONES = 4 }
CacheFlag = { CACHE_DAMAGE = 1, CACHE_SPEED = 2, CACHE_FIREDELAY = 4, CACHE_FLYING = 8 }
local function noop() end
Color = noop
local held, frame, blocked = false, 1, false
Input = { IsActionPressed = function() return held end }
local vec = {}
vec.__index = vec
local function v(x,y) return setmetatable({x=x,y=y}, vec) end
function vec.__add(a,b) return v(a.x+b.x,a.y+b.y) end
function vec.__sub(a,b) return v(a.x-b.x,a.y-b.y) end
function vec.__mul(a,n) return v(a.x*n,a.y*n) end
function vec:Length() return math.sqrt(self.x^2+self.y^2) end
function vec:Distance(b) return (self-b):Length() end
function vec:Resized(n) return self*(n/self:Length()) end
Vector = {Zero=v(0,0)}
local callbacks = {}
local function fire(name, filter, ...)
	for _, sub in ipairs(callbacks["MC_"..name]) do
		if not sub.filter or sub.filter == filter then
			local result = sub.fn(nil, ...)
			if result ~= nil then return result end
		end
	end
end
local game = {}
function game:GetNumPlayers() return 2 end
function game:GetRoom() return self end
function game:GetFrameCount() return frame end
function game:GetSpawnSeed() return 1 end
function game:GetGridWidth() return 5 end
function game:GetGridSize() return 15 end
function game:GetGridIndex(pos) return math.floor(pos.x/40)+5*math.floor(pos.y/40) end
function game:GetGridPosition(n) return v(n%5*40+20, n//5*40+20) end
function game:IsPositionInRoom(p) return p.x>=0 and p.x<200 and p.y>=0 and p.y<120 end
function game:GetGridEntityFromPos(p)
	if blocked and self:GetGridIndex(p)==7 then
		return {GetType=function() return GridEntityType.GRID_ROCK end, CollisionClass=2}
	end
end
local function player(kind, pos)
	local p = {kind=kind, InitSeed=kind, Position=pos, Velocity=Vector.Zero, Size=10, data={},
		ControlsEnabled=true, ControlsCooldown=0, red=4, native=false}
	function p:GetOtherTwin() return self.twin end
	function p:GetData() return self.data end
	function p:GetPlayerType() return self.kind end
	function p:GetName() return self.kind end
	function p:ToPlayer() return self end
	function p:Exists() return true end
	function p:IsDead() return false end
	function p:IsVulnerableEnemy() return false end
	function p:GetHearts() return self.red end
	function p:GetMaxHearts() return 6 end
	function p:GetBoneHearts() return 0 end
	function p:GetSoulHearts() return 0 end
	function p:GetEternalHearts() return 0 end
	function p:CanPickRedHearts() return self.red<6 end
	function p:CanPickSoulHearts() return true end
	function p:AddHearts(n) self.red=math.min(6,self.red+n) end
	function p:GetDamageCooldown() return 0 end
	function p:GetEffects() return self end
	function p:HasCollectibleEffect() return false end
	p.SetColor, p.AddSoulHearts = noop, noop
	function p:AddCacheFlags(flags) self.flags=flags end
	function p:EvaluateItems()
		for _, f in pairs(CacheFlag) do
			if self.flags & f ~= 0 then
				if f==8 then self.CanFly=self.native
				elseif f==1 then self.Damage=10
				elseif f==2 then self.MoveSpeed=1
				else self.MaxFireDelay=11 end
				fire("EVALUATE_CACHE", nil, self, f)
			end
		end
	end
	return p
end
local j,e = player(PlayerType.PLAYER_JACOB,v(140,60)), player(PlayerType.PLAYER_ESAU,v(60,60))
j.twin,e.twin=e,j
Isaac = { GetPlayer=function(i) return i==0 and j or e end, FindInRadius=function() return {} end }
local ctx={game=game, data={}, save=noop, showText=noop, log=noop, mod={}}
function ctx.mod:AddCallback(event, fn, filter)
	callbacks[event]=callbacks[event] or {}
	table.insert(callbacks[event], {fn=fn,filter=filter})
end
dofile("features/jacob_esau.lua")(ctx)
fire("POST_GAME_STARTED",nil,false)
held=true
fire("POST_UPDATE")
assert(j.Damage==10 and e.Damage==10 and e.Velocity:Length()==0)
held=false
fire("POST_UPDATE")
assert(e.Velocity.x>0)
frame,blocked=10,true
fire("POST_UPDATE")
assert(e.Velocity.y~=0 and e.Velocity.x==0)
for _, value in ipairs({true,false}) do
	e.native=value
	e:AddCacheFlags(8)
	e:EvaluateItems()
	fire("POST_UPDATE")
	assert(j.CanFly==value and e.CanFly==value)
end

local heart={Price=0,Wait=0,OptionsPickupIndex=0,IsShopItem=noop,IsDead=noop}
local function collect(kind)
	heart.Position,heart.SubType=j.Position,kind
	return fire("PRE_PICKUP_COLLISION",PickupVariant.PICKUP_HEART,heart,j)
end
e.red=1
assert(collect(HeartSubType.HEART_FULL) and heart.Position==e.Position)
assert(collect(HeartSubType.HEART_SOUL) and heart.Position==e.Position)
assert(not collect(HeartSubType.HEART_ETERNAL))
held=true
assert(not collect(HeartSubType.HEART_FULL))
held=false
heart.Price=5
assert(not collect(HeartSubType.HEART_FULL))

local enemy={data={}}
function enemy:GetData() return self.data end
function enemy:IsVulnerableEnemy() return true end
enemy.SetColor=noop
function enemy:TakeDamage(n, flags, src, cd)
	assert(not fire("ENTITY_TAKE_DMG",nil,self,n,flags,src,cd))
	self.damage=n
end
local function hit(p)
	enemy.damage=0
	local result=fire("ENTITY_TAKE_DMG",nil,enemy,10,0,{Entity=p},0)
	return result==false and enemy.damage or 10
end
assert(hit(j)==10 and hit(j)==10)
frame=25
assert(hit(e)==12)
frame=84
assert(hit(e)==12)
frame=85
assert(hit(e)==10)
assert(hit(j)==12)
assert(fire("ENTITY_TAKE_DMG",EntityType.ENTITY_PLAYER,e,1,0)==false)
fire("POST_UPDATE")
assert(j.Damage==14 and j.MaxFireDelay==9 and j.MoveSpeed==1.2 and not e.Visible)
assert(hit(j)==10)
fire("POST_GAME_STARTED",nil,true)
fire("POST_UPDATE")
assert(j.Damage==14)
fire("POST_NEW_LEVEL")
fire("POST_UPDATE")
assert(e.Visible and e.red==6 and j.Damage==10 and j.MaxFireDelay==11 and j.MoveSpeed==1)
print("Twin formation, flight, heart routing, Crossfire and Vengeance passed")
