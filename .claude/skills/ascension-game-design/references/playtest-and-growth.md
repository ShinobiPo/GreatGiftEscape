# FastTrack playtest, mobile, retention and progression

## Tests by risk, not by habit
- Non-gameplay docs/UI tweak: unit/format/CI + targeted visual read; no full multiplayer replay if unchanged authority.
- Movement/collision/map: one real traversal/chase + critical path check.
- Combat/economy/loot/exfil: server authorization tests + one small multiplayer smoke (isolated state, once-only payout, protected safe zone, no duplication).
- Mobile controls/HUD: device simulator for overlap/tap layout; real phone for gameplay usability; device simulator is **not** proof of actual device performance.
- Before public publishing: record whether guests can join, accidental unauthorized access is prevented, and restricted audience settings work. No new permanent data until backed-up persistence and migration are approved.

## Owner playtest prompts (limit to three)
1. What was the most fun or funniest moment?
2. What caused boredom or unfairness?
3. Would you play another round with your friends? Why/why not?

## Honest retention loop
- Observe early quits and replay; tune first 60 sec and the exfil climax.
- Unlocks, XP, skins and battle pass are **post-gameplay** loops: never use friction/purchases to hide boring mechanics.
- Preserve identity and fair access, avoid fake scarcity, paid combat advantage or pressure on minors.
- Simple progression data model should distinguish *session coins* from *persistent owned cosmetics/unlocks*; do not enable persistent ownership without tests and policy checks.

## Reporting
Record: what changed; exact SHA; one owner observation; specific impact if measured; outstanding device/test gates. Do not label inferred performance improvements as measured.

## Source basis
Roblox creator-docs: get-started/strategies and performance-optimization/design. Roblox-skills repositories illustrate vertical-slice workflows but have architecture assumptions that may conflict with our Git/Rojo implementation; adopt the workflow concept only.
