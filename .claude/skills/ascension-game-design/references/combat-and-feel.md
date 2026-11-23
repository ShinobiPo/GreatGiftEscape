# Combat, movement, extraction and game feel

## Feedback hierarchy (single action)
**Before**: anticipation/aim/target clarity → **on action**: responsive animation + sound + projectile visibility → **on impact**: distinct hit, shield hit/break, stagger where appropriate → **after**: reward/state confirmation. Avoid persistent particle spam and camera obstruction.

## Weapons
- North Star: precision identity, stable scope/aim, distinct cyan effect, slow deliberate shot, long sightline role.
- Gingerbread Breaker: four-port fantasy body, readable scatter falloff, crunchy impact, room-clearing role.
- Jingle Blitz: toy-SMG cadence, compact scale, short-range control, clear reload/ammo state.
- Fit R15 grip and avatar camera before adding more attachments. Weapon mesh must be legible at game camera distance; all weapons have original audio or licensed audio.
- Client asks to fire; server validates ammo, cadence, origin/range, LOS and damage. No extrapolation from VFX to damage.

## Threat design
- Distinct silhouette and behavior for basic, hunter, brute, tree mimic; never just faster versions everywhere.
- Escalate at exfil using controlled **threat budget**: noise attraction, warning, approach route; reserve a fair counter-route.
- Pursuit must communicate state changes; a no-wallhack AI can still follow last-known point and investigate.
- Nonlethal stun/freeze must have a firm max duration, immunity window or diminishing returns as needed; do not allow grief-locks.

## Extraction fantasy
Call Santa → warn nearby players/villains → sleigh overhead and rope/elf arrives → gifts handed off → server confirms secured payout once. If spectacle assets lag, maintain server-authoritative payout path and show simple fallback; animation never grants rewards independently. Make the final seconds exciting rather than an uninterruptible animation.

## Movement
- Start with sprint feel, jump/vault readability, responsive camera and subtle animation/VFX; prioritize collision fairness over acrobatic feature count.
- Ensure MovementGuard respects legitimate faster movement from shield tiers, supported vaults, and status effects; never disable checks globally.

## Source basis
rondorkerin/gamestack distinguishes input/feel foundations from cosmetic 'juice' and advocates testable verbs. Game-feel sources are linked from curated catalogs. Nystrom's game programming patterns are useful engineering architecture, not game design recipes.
