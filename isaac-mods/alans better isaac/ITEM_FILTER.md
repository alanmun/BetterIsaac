# Item Filter

These are exclusions for random collectibles in Repentance. Read each row from left to right. Holding the first item can block the second without blocking the reverse order. A transformation credit alone doesn't rescue an otherwise unusable item, including Guppy's Paw for ???.

## Character rules

| Character | Excluded pickups |
| --- | --- |
| ???, Black Judas, Tainted ???, Tainted Judas, Tainted Forgotten and Tainted Soul, Tainted Bethany | Guppy's Paw, Dark Prince's Crown, Potato Peeler, Blood Oath, Candy Heart, Empty Heart |
| The Lost and Tainted Lost | Raw Liver, Transcendence, Lunch, Dinner, Dessert, Breakfast, Rotten Meat, Yum Heart, The Ladder, Super Bandage, The Wafer, Guppy's Paw, Scapular, Prayer Card, Spirit of the Night, Mitre, Fate, Holy Grail, Dead Dove, Sharp Plug, Black Lotus, Converter, Cancer, Maggy's Bow, The Body, A Snack, PJs, Dark Prince's Crown, Shard of Glass, Midnight Snack, Potato Peeler, Adrenaline, Greed's Gullet, Blood Oath, Yuck Heart, Candy Heart, Empty Heart, Supper |
| Keeper and Tainted Keeper | The Wafer, Whore of Babylon, Converter, Candy Heart, Empty Heart, Soul Locket |
| The Forgotten and The Soul | Potato Peeler, Empty Heart |
| Tainted Lilith | Neptunus |
| Tainted Forgotten and Tainted Soul | Neptunus, Trisagion |
| Azazel and Tainted Azazel | Brimstone row below when using their innate attack |
| Azazel | Flight and spectral rules below |
| Tainted Forgotten and Tainted Soul | Flight rule below |

Other characters use the inventory rules. The Forgotten and The Soul can switch forms, so an item that works for either form stays available. Keeper can turn coin hearts into flies with Guppy's Paw.

## Inventory rules

| Already held | Excluded pickups |
| --- | --- |
| The Mind | The Compass, Treasure Map, Blue Map |
| The Compass + Treasure Map + Blue Map | The Mind |
| Neptunus | Cursed Eye |
| Any of Transcendence, Lord of the Pit, Spirit of the Night, Fate, Holy Grail, Dead Dove, Dogma, Revelation | Transcendence, The Ladder |
| Flight above plus one of Ouija Board, Spirit of the Night, Dead Dove, Tiny Planet, Dead Onion, The Wiz, Continuum, Pupula Duplex | Dead Dove, Spirit of the Night |
| Any of Spoon Bender, Godhead | Spoon Bender |
| Any of Cupid's Arrow, Dead Onion, Eye of Belial | Cupid's Arrow |
| Dr. Fetus | Technology, Chocolate Milk, Brimstone, A Lump of Coal, Cursed Eye, Dead Eye, Evil Eye, Sinus Infection, Jacob's Ladder, Pop!, Lachryphagy, Trisagion, Mucormycosis, Neptunus |
| Technology | Dead Eye, Evil Eye, Parasitoid, Jacob's Ladder, Technology Zero, Trisagion, Flat Stone, Neptunus |
| Mom's Knife | Dr. Fetus, A Lump of Coal, Cursed Eye, Dead Eye, Explosivo, Evil Eye, Kidney Stone, Parasitoid, Euthanasia, Pop!, Lachryphagy, Trisagion, Neptunus |
| Brimstone | Cursed Eye, Dead Eye, Evil Eye, Kidney Stone, Parasitoid, Technology Zero, Trisagion, Flat Stone, Neptunus |
| Epic Fetus | Dr. Fetus, Chocolate Milk, The Parasite, Rubber Cement, Cursed Eye, The Ludovico Technique, Dead Eye, Evil Eye, Sinus Infection, Parasitoid, Jacob's Ladder, Technology Zero, Trisagion, Mucormycosis, Neptunus, C Section |
| Monstro's Lung | Cursed Eye, Neptunus |
| The Ludovico Technique | Chocolate Milk, Cursed Eye, Evil Eye, Lachryphagy, Neptunus |
| Tech X | Loki's Horns, Cursed Eye, The Ludovico Technique, Dead Eye, Evil Eye, Parasitoid, Technology Zero, Pop!, Lachryphagy, Trisagion, Flat Stone, Neptunus |
| Trisagion | Dead Eye, Parasitoid |
| Spirit Sword | Dr. Fetus, Brimstone, Epic Fetus, Monstro's Lung, Cursed Eye, The Ludovico Technique, Tech X, Kidney Stone, Neptunus |
| C Section | Chocolate Milk, Monstro's Lung, Cursed Eye, The Ludovico Technique, Evil Eye, Trisagion, Neptunus |

When several listed weapons are held, only exclusions they share apply. Haemolacria skips the weapon table because its burst can restore tear interactions. Dead Eye stays available with Immaculate Heart, Saturnus, Akeldama or Dark Arts. Stat bonuses, extra resources and partial effects count, including Chocolate Milk's knockback with Spirit Sword and Eye of the Occult's stats with Technology.

## Duplicate exclusions

Only additional copies of the following items are filtered. For example, Holy Mantle and Dead Eye can still give a benefit from a second copy.

Spoon Bender, Transcendence, The Compass, Cupid's Arrow, Treasure Map, Mom's Eye, The Ladder, The Battery, Chocolate Milk, Loki's Horns, The Parasite, The Wafer, Money = Power, Whore of Babylon, A Lump of Coal, Technology 2, Habit, Spirit of the Night, Celtic Cross, Polyphemus, Dead Dove, 3 Dollar Bill, Mom's Eyeshadow, Humbleing Bundle, Rubber Cement, Gimpy, Ball of Tar, Trinity Shield, Tech.5, Blue Map, BFFS!, Hive Mind, There's Options, Isaac's Heart, Cursed Eye, Soy Milk, The Mind, Toxic Shock, Car Battery, Epiphora, Curse of the Tower, Holy Light, Host Hat, Maw of the Void, Spear of Destiny, Explosivo, Athame, Lusty Blood, Cambion Conception, More Options, Deep Pockets, Circle of Protection, Head of the Keeper, Kidney Stone, Lead Pencil, Dead Tooth, Linger Bean, Eye of Greed, Jacob's Ladder, Ghost Pepper, Euthanasia, Greed's Gullet, Technology Zero, Leprosy, Pop!, Lachryphagy, Trisagion, Schoolbag, Flat Stone, Dad's Ring, 2Spooky, Almond Milk, The Stairway, Eye Drops, Lost Soul, Bird's Eye, Purgatory, Star of Bethlehem, Options?, Candy Heart, Spirit Shackles, C Section, Isaac's Tomb.

## Scope and sources

The game applies a [room blacklist](https://wofsauge.github.io/IsaacDocs/rep/ItemPool.html#addroomblacklist) before each [random pool draw](https://wofsauge.github.io/IsaacDocs/rep/enums/ModCallbacks.html#mc_pre_get_collectible). Shared items stay available if a living player can use them. Losing an item or switching characters can leave a restriction in place until the next room. Existing pedestals, forced rewards, direct copies and scripted spawns bypass this filter. The game can still use its fallback when a pool runs out.

The starting point was the Repentance rules in [External Item Descriptions](https://github.com/wofsauge/External-Item-Descriptions/blob/master/features/eid_conditionals.lua). The mod works without EID. The tables are curated for the installed Repentance version. They do not cover every possible build, modded item or later Repentance+ change.

- Character checks include [Guppy's Paw](https://bindingofisaacrebirth.wiki.gg/wiki/Guppy%27s_Paw), [Potato Peeler](https://bindingofisaacrebirth.wiki.gg/wiki/Potato_Peeler), [Empty Heart](https://bindingofisaacrebirth.wiki.gg/wiki/Empty_Heart), [Candy Heart](https://bindingofisaacrebirth.wiki.gg/wiki/Candy_Heart) and [Neptunus](https://bindingofisaacrebirth.wiki.gg/wiki/Neptunus).
- Inventory checks include [The Mind](https://bindingofisaacrebirth.wiki.gg/wiki/The_Mind), [Dead Eye](https://bindingofisaacrebirth.wiki.gg/wiki/Dead_Eye), [Diplopia](https://bindingofisaacrebirth.wiki.gg/wiki/Diplopia), [Trisagion](https://bindingofisaacrebirth.wiki.gg/wiki/Trisagion) and [Evil Eye](https://bindingofisaacrebirth.wiki.gg/wiki/Evil_Eye).
- Weapon interactions were checked against [Brimstone](https://bindingofisaacrebirth.wiki.gg/wiki/Brimstone), [Technology](https://bindingofisaacrebirth.wiki.gg/wiki/Technology), [Mom's Knife](https://bindingofisaacrebirth.wiki.gg/wiki/Moms_Knife), [Tech X](https://bindingofisaacrebirth.wiki.gg/wiki/Tech_X), [Dr. Fetus](https://bindingofisaacrebirth.wiki.gg/wiki/Dr._Fetus), [Epic Fetus](https://bindingofisaacrebirth.wiki.gg/wiki/Epic_Fetus), [C Section](https://bindingofisaacrebirth.wiki.gg/wiki/C_Section), [Spirit Sword](https://bindingofisaacrebirth.wiki.gg/wiki/Spirit_Sword) and [Ludovico](https://bindingofisaacrebirth.wiki.gg/wiki/The_Ludovico_Technique).
