# Better RNG

Keep every natural win. Roll a separate, seeded rescue only after a streak of misses. Never collect a debt from later rolls. This adds some resources and can change the course of a seed. It does not reproduce an unmodded run.

Toggle components in [features/better_rng.lua](features/better_rng.lua). All four default on in ordinary runs. Greed and challenges are excluded. Counters persist across floors and use the parent mod's save and continue support. The old Supply PRD counters are ignored.

## Tuning

The first eligible miss rolls the listed chance. Each further miss adds that many percentage points until success. Native hits and rescues reset their own counters.

| Opportunity | First miss | Step | Rescue |
| --- | ---: | ---: | --- |
| No bombs or keys, tracked separately | 8 | 8% | One missing supply |
| No coins | 12 | 5% | Penny |
| No pickup at all | 3 | 25% | Penny |
| Can accept soul health and have less than one soul heart | 24 | 2.5% | Half soul heart |
| Ordinary rooms with plain rocks and no tinted or super special rock | 10 | 6% | Convert one plain rock |
| Floors without a library, arcade, chest room, dice room or planetarium | 3 | 25% | Cracked Key |
| Crane / coin beggar | 6 / 12 | 15% / 10% | Refund five / one cent |
| Devil Beggar / Blood Donation Machine | 10 / 18 | 10% / 6% | Restore half a red heart |
| Common Cold, Spider Bite, Mom's Perfume | 12 | 4% | Add the missing flag to a player-fired tear |

Room awards count first-visit ordinary clears only. At most one bonus drops per clear, with bombs and keys first. Lower priorities pause on a rescue. The room callback observes pickups until the next update, so unrelated simultaneous spawns can count. Exploration stops after stage 8 and excludes the Ascent. A Cracked Key gives an opportunity to open a red room without guaranteeing its contents.

Refunds track spending near active machines until idle or another payment. The target is a collectible, so small payouts still count toward the streak. This is an approximation. Simultaneous damage, other purchases, animation differences and leaving early can confuse detection. Only red health payments count. No collectible is forced.

## Verification

Run `lua tests/better_rng.lua` from the mod directory. Mock callbacks cover each component. The simulation holds all supplies and models ordinary single drops at zero Luck. It excludes pickups already in the room, health rescues and spending. In-game checks should include a natural double reward, save/continue, an intact tinted rock, a Crane win and loss, and rapid donations.
