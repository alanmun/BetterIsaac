-- Reroll loose hearts by character, never by current HP or container count.
local P, H, C = PlayerType, HeartSubType, CollectibleType
local plus = REPENTANCE_PLUS or FontRenderSettings ~= nil
local soulOnly = {
	[P.PLAYER_BLUEBABY] = true,
	[P.PLAYER_BLUEBABY_B] = true,
	[P.PLAYER_BLACKJUDAS] = true,
	[P.PLAYER_JUDAS_B] = true,
	[P.PLAYER_THEFORGOTTEN_B] = true,
	[P.PLAYER_THESOUL_B] = true,
}
local red = {
	[H.HEART_FULL] = true,
	[H.HEART_HALF] = true,
	[H.HEART_DOUBLEPACK] = true,
	[H.HEART_SCARED] = true,
}

local function isLost(kind)
	return kind == P.PLAYER_THELOST or kind == P.PLAYER_THELOST_B
end

local function canUse(player, kind, heart)
	if kind == P.PLAYER_BETHANY_B then
		return heart ~= H.HEART_ROTTEN or plus -- blood charges
	end
	if not isLost(kind) and not soulOnly[kind] then
		-- Includes Keeper's flies and the two forms of The Forgotten.
		return true
	end
	if red[heart] then
		return player:HasCollectible(C.COLLECTIBLE_DARK_BUM)
			or player:HasCollectible(C.COLLECTIBLE_THE_JAR)
			or player:HasTrinket(TrinketType.TRINKET_APPLE_OF_SODOM)
	end
	if heart == H.HEART_ROTTEN then
		return false
	end
	if not isLost(kind) then
		return true
	end
	if heart == H.HEART_SOUL or heart == H.HEART_HALF_SOUL
		or heart == H.HEART_BLACK or heart == H.HEART_BLENDED then
		return player:HasCollectible(C.COLLECTIBLE_SOUL_LOCKET)
			or player:HasCollectible(C.COLLECTIBLE_IMMACULATE_CONCEPTION)
			or player:HasCollectible(C.COLLECTIBLE_SPIRIT_SHACKLES)
			or (heart ~= H.HEART_BLACK and player:HasCollectible(C.COLLECTIBLE_ALABASTER_BOX))
	end
	if heart == H.HEART_GOLDEN then
		return plus -- breaks into coins in Repentance+
	end
	return heart ~= H.HEART_ETERNAL and heart ~= H.HEART_BONE
end

local function reroll(pickup, allowSoul)
	-- One ordinary pickup per drop. Never sell a penny for more than a penny.
	local paid = pickup:IsShopItem() or pickup.Price ~= 0
	local rng = RNG()
	rng:SetSeed(pickup.InitSeed ~= 0 and pickup.InitSeed or 1, 35)
	local roll = rng:RandomInt(2 + (paid and 0 or 1) + (allowSoul and 1 or 0))
	local variant, subtype
	if roll == 0 then
		variant, subtype = PickupVariant.PICKUP_KEY, KeySubType.KEY_NORMAL
	elseif roll == 1 then
		variant, subtype = PickupVariant.PICKUP_BOMB, BombSubType.BOMB_NORMAL
	elseif roll == 2 and not paid then
		variant, subtype = PickupVariant.PICKUP_COIN, CoinSubType.COIN_PENNY
	else
		variant, subtype = PickupVariant.PICKUP_HEART, H.HEART_HALF_SOUL
	end
	local choice = pickup.OptionsPickupIndex
	pickup:Morph(EntityType.ENTITY_PICKUP, variant, subtype, true, true, true)
	pickup.OptionsPickupIndex = choice
end

return function(ctx)
	-- Pickup init can run before the game assigns shop and choice data.
	ctx.mod:AddCallback(ModCallbacks.MC_POST_PICKUP_UPDATE, function(_, pickup)
		local heart = pickup.SubType
		local data = pickup:GetData()
		if heart == 0 or data.abiCheckedHeart == heart then
			return
		end
		local brothers = ctx.data.jacob_esau
		local spectre = brothers and brothers.spectre or 0
		local found, allowSoul = false, false
		for i = 0, ctx.game:GetNumPlayers() - 1 do
			local player = Isaac.GetPlayer(i)
			local kind = player:GetPlayerType()
			if not player:IsDead() and (spectre == 0 or kind ~= spectre) then
				if canUse(player, kind, heart) then
					data.abiCheckedHeart = heart
					return
				end
				found = true
				allowSoul = allowSoul or not isLost(kind)
			end
		end
		if found then
			reroll(pickup, allowSoul)
		end
	end, PickupVariant.PICKUP_HEART)
end
