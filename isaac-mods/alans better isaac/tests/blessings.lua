-- Run from the mod directory with lua tests/blessings.lua.
GridRooms = { ROOM_DEVIL_IDX = -1 }
RoomType = { ROOM_BOSS = 5, ROOM_ANGEL = 15, ROOM_DEVIL = 14 }
DoorSlot = { NUM_DOOR_SLOTS = 8 }
ModCallbacks = { MC_POST_UPDATE = 1, MC_POST_GAME_STARTED = 15, MC_PRE_GAME_EXIT = 17, MC_POST_NEW_LEVEL = 18 }

local frame = 100
local callbacks, level, room = {}, {}, {}
local bonus, index, kind, door, saves = 0, 0, 1, nil, 0
function level:GetCurrentRoomIndex() return index end
function level:GetAngelRoomChance() return bonus end
function level:AddAngelRoomChance(value) bonus = bonus + value end
function room:GetType() return kind end
function room:GetDoor(slot) return slot == 7 and door or nil end
local ctx = {
	mod = { AddCallback = function(_, event, fn) callbacks[event] = fn end },
	game = { GetFrameCount = function() return frame end, GetRoom = function() return room end, GetLevel = function() return level end },
	data = {}, save = function() saves = saves + 1 end, log = function() end,
}
dofile("features/blessings.lua")(ctx)
local data = ctx.data.blessings
local function nextFloor()
	bonus, index, kind, door = 0, 0, 1, nil
	callbacks[18]()
end
local function check(expected, seen)
	callbacks[1]()
	assert(math.abs(expected - bonus) < 0.00001)
	assert(math.abs(expected - data.bonus) < 0.00001 and data.seen == seen)
	local previous = saves
	callbacks[1]()
	assert(previous == saves, "unchanged frame rewrote save")
end
local function resume(restored)
	callbacks[17]()
	nextFloor() -- initial callback before the save loads
	bonus = restored
	callbacks[15](nil, true)
end

nextFloor()
callbacks[15](nil, false)
check(0, false)
bonus = 0.15
check(0.15, false)
kind, door = 5, { TargetRoomIndex = -5 } -- Boss Rush
check(0.15, false)
nextFloor()
check(0.15, false)
nextFloor()
check(0.15, false)
bonus = bonus + 0.5
check(0.65, false)
resume(0.65)
check(0.65, false)
resume(0)
check(0.65, false)
kind, door = 5, { TargetRoomIndex = -1, TargetRoomType = 15 }
check(0, true) -- Angel door, no entry
bonus = 0.1
check(0.1, true) -- blessing earned after that door
index = -1
check(0.1, true)
resume(0.1)
check(0.1, true)
nextFloor()
check(0.1, false)
kind, door = 5, { TargetRoomIndex = 42, TargetRoomType = 14 }
check(0, true) -- skipped Devil door
nextFloor()
check(0, false)
bonus, index = 0.5, -18 -- Stairway
check(0.5, false)
index = -1
check(0, true) -- direct teleport
nextFloor()
check(0, false)
bonus = 0.15
check(0.15, false)
callbacks[17]()
nextFloor()
callbacks[15](nil, false)
check(0, false)
bonus = 0.5
check(0.5, false)
frame = 0
nextFloor()
callbacks[15](nil, false)
check(0, false)
print("Blessing carry, door, teleport, continue and reset tests passed")
