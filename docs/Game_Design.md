---
title: Game Design
status: planned
last_verified: 2026-11-21
source: owner kickoff brief 2026-11-21; numbers are first-pass tunables in GameConfig.luau
---

# Game Design — The Great Gift Escape

## Pitch
Short, replayable rounds in a snowy Christmas village: grab as many presents as you can carry, dodge a
gift-stealing villain, and bank them at Santa's sleigh before time runs out. Coins buy bigger sacks and
cosmetics.

## Core loop (one round, about 3 minutes)
1. **Intermission** (15 s): players gather at the sleigh plaza.
2. **Round** (180 s): presents spawn around the village. Walk up and pick one up (ProximityPrompt).
   Carrying is capped by capacity (base 5).
3. **Bank**: stand at the sleigh and bank. Each present gives coins (5 each, first pass).
4. **Villain**: The Wrapscallion chases players who carry presents; a catch steals all **unbanked** presents.
5. **Escape** (M1.5): in the last 30 s the sleigh starts boarding; players who bank and board before 0 get
   a bonus. Anyone still carrying presents at 0 loses them.
6. **Results** (8 s): leaderboard of presents banked, then back to intermission.

## Progression (M2 and later)
- Coins persist (DataStore, dev store only until launch approval).
- Capacity upgrades: 5 → 8 → 12 → 18 (100 / 300 / 800 coins, first pass).
- Cosmetics (M3): sack colours, trails and hats made from parts and particles, earned with coins. No paid
  items until the owner approves monetization.

## Villain (original character)
**The Wrapscallion**: a lanky goblin made of mismatched leftover wrapping paper and tape, with a bow for a
hat and a rustling sack. It hoards presents because nobody ever gave it one. Placeholder: a block-part rig
with a paper-coloured body and a red bow part. It is not based on any existing film, book or game character.

## Fairness rules
- Stealing takes only unbanked presents. Banked coins are never lost.
- Villain speed is 12 solo and 14 with two or more connected players. Players move at 16.
- The villain detects carriers within 55 studs and drops a continuous chase after 7 seconds.
  It ignores that carrier for 4 seconds while other carriers remain eligible.
- Catch cooldown per player (3 s), so a player is not robbed again immediately.

## Not in M1
No persistence, shop UI, cosmetics, sound or music, mobile-specific layout beyond Roblox defaults, custom
meshes or uploaded images.
