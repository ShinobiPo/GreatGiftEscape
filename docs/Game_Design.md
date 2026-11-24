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

## Founder direction v2 (2026-11-24): Christmas PvPvE extraction
The founder playtested and approved the sleigh, reindeer, elf retrieval, blaster holds and crosshairs. GGE becomes a Christmas-themed PvPvE extraction shooter: an ARC Raiders-style loop at Fortnite-style environmental scale and presentation, with an original Christmas identity. **The feature scope below is frozen.** Polish and commercial viability come before any new system.

| # | Pillar | Requirements (summary) | Status |
|---|---|---|---|
| 1 | Social hub | Santa's Village hub; personal Christmas trees on display; collectible ornaments and decorations; storage, crafting stations, merchants, loadout prep | PLANNED (Loadout panel in the Outpost: IMPLEMENTED) |
| 2 | Expeditions | Craft or select gear before deploying; randomized safe deploy points; no automatic three-blaster kit; weapons, gear, gifts and materials found in the map; extraction secures loot and kept gear; elimination loses deployed gear and unsecured loot; respawn at the Village after a configurable penalty; a recovery kit so nobody is locked out | Slice 1 IMPLEMENTED (see Expedition loop below). Random deploy points, crafting and materials: PLANNED |
| 3 | Contested extraction | Keep the Santa, reindeer and elf animations; about 45 s extraction (first test value); visible and audible to rivals; opponents can interrupt through legitimate play; rewards only after server-validated success; no duplicates or concurrency exploits | PLANNED (today 5 s arrival + channel, server-validated, single-consume) |
| 4 | Blasters | World pickups, crafting, selection, ownership; rarity and damage tiers (Common, Uncommon, Rare, Epic, Legendary, Mythical, Unique; balance pending); a working North Star scope with zoom and input controls; server-validated hit-location damage; precision crits balanced against shields and rarity; keep responsive fire, two-handed poses, crosshairs, reloads | Ownership and selection IMPLEMENTED; field finds from Rare/Golden presents IMPLEMENTED (placeholder); the rest PLANNED |
| 5 | Consumables | Cookies heal, milk restores shields; several strengths and rarities; animated eat/drink with progress UI, sound and VFX; interruptible, server-validated; from loot, crafting and loadouts | PLANNED |
| 6 | Villains | Archetypes: corrupted snowmen, rogue gingerbread, nutcrackers, rogue elves, frozen guardians; distinct movement, attacks, sounds and behaviours; steal gifts, damage, eliminate; district difficulty and spawn policies | One archetype IMPLEMENTED; archetypes PLANNED |
| 7 | World expansion (Codex lane) | A much larger expedition map; cottages, two-story houses and multistory buildings; playable interiors, stairs, windows, rooftops, cover; elevation, forests, streets, alleys, warehouses, landmarks; preserve validated gameplay | PLANNED. Contract: [[Environment_Contract]] |
| 8 | Santa's Wish Drop | Cinematic reward: Santa swooshes overhead and drops a magic sack; rarity-specific reveal animation, audio and VFX; Common to Unique; ornaments, decorations, cosmetics, blaster skins, extraction cosmetics; earnable tickets, premium currency, guaranteed cosmetic purchases; expedition-affecting items (for example deploy-location modifiers) must have fair earnable paths | PLANNED. Paid pulls blocked until the compliance gate below |
| 9 | Presentation | Premium Fortnite-clear UI with original Christmas styling; more animation, VFX, sound, festive lighting and environmental storytelling; existing Figma, Blender, Studio and design-skill workflows | Ongoing |

**Wish Drop compliance gate (before any paid random item):**
- Roblox paid random items policy: show numerical odds for every reward before purchase.
- Use `PolicyService:GetPolicyInfoForPlayerAsync` and honour `ArePaidRandomItemsRestricted` (no paid pulls where restricted), plus the other policy flags.
- No real purchases (Developer Products, Robux) are activated without founder approval. Earnable tickets come first.

## Expedition loop (vertical slice 1, IMPLEMENTED 2026-11-24)
- **Home:**
  - Santa's Outpost is home; gear there is owned and safe.
  - The **Loadout** panel picks up to `Expedition.LOADOUT_SLOTS` (2) owned blasters.
  - Players no longer receive all three automatically.
- **Deploy:** leaving the Outpost during a round moves one of each loadout item from the stash into escrow.
- **Field finds:** Rare and Golden presents may also hold a blaster (placeholder chances). Finds stay unsecured until extraction.
- **Extraction:**
  - a server-validated extraction secures escrow plus finds into the stash;
  - Santa flies the player home, which ends the expedition;
  - gifts bank as before.
- **Elimination or leaving the server:**
  - escrow and finds are lost and the stash is untouched;
  - respawn at the Outpost after `Combat.RespawnSeconds`.
- **Recovery kit:** a player who owns no blaster deploys with a free Jingle Blitz. It becomes owned if extracted.
- **Round end:** living deployed players get escrow back; unsecured finds are lost.
- **Data:** saved in the DEV DataStore profile (E2) with a session lock; a profile that loads mid-expedition counts as lost. Schema in [[Data_Schema]].
- **Lost loadout:** if the chosen blasters are gone, owned stash blasters fill the slots before a recovery kit.
