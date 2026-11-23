# Source ledger — reviewed 2026-11-23

These links are evidence and further reading, not dependencies to install. We synthesized short original design procedures; we did not copy third-party skill files or code.

## High confidence / official Roblox
1. **Roblox/creator-docs — Game strategies**. Core loop, first minutes, multiplayer social design, cross-platform and analytics. https://github.com/Roblox/creator-docs/blob/main/content/en-us/get-started/strategies.md
2. **Roblox/creator-docs — Design for performance**. Low-end baseline, Studio simulator limitations, materials and asset packaging. https://github.com/Roblox/creator-docs/blob/main/content/en-us/performance-optimization/design.md

## Design catalogs / indexes (curation, not validation of linked works)
3. **bytecauldron/awesome-level-design**. Level flow, navigation and reference materials. https://github.com/bytecauldron/awesome-level-design
4. **Roobyx/awesome-game-design**. Public GDDs, postmortems, level design, UX and game-feel references. https://github.com/Roobyx/awesome-game-design
5. **kjaylee/awesome-game-design**. GDD examples, balancing frameworks, production/QA and live-ops. https://github.com/kjaylee/awesome-game-design

## Design-process inspirations; not adopted wholesale
6. **rondorkerin/gamestack**. Design/process separation, testable action verbs, game feel, procedural review. Mostly engine agnostic and Godot-oriented; adapt rather than import engine assumptions. https://github.com/rondorkerin/gamestack
7. **AshExplained/roblox-skills**. Narrow AI skill routing, vertical slices, QA and retention. Its documented Studio-cloud/Git division conflicts with GGE's Rojo source-in-Git architecture; DO NOT install its workflow blindly. https://github.com/AshExplained/roblox-skills
8. **emiliancristea/roblox-dev-skills (roblox-game-design)**. Explicit feature contracts, inputs/outputs, edge cases, authority, acceptance; not copied. https://github.com/emiliancristea/roblox-dev-skills/blob/main/.agents/skills/roblox-game-design/SKILL.md
9. **jestermaxdelta/roblox-building-skill**. Broad Roblox topic skill index; strong art standards but its blanket “no primitive parts” rule does not suit GGE graybox FastTrack. https://github.com/jestermaxdelta/roblox-building-skill
10. **Robert Nystrom — Game Programming Patterns**. Useful patterns for state, event queues, spatial partitioning and object pooling; code organization, not direct game-feel proof. https://gameprogrammingpatterns.com/

## Evidence standard
- Official docs = authoritative for documented platform behaviors at review date; check again for changes.
- Curation = pointer to further reading, NOT proof of success or measurable uplift.
- Open-source skill = useful prompts/process patterns, not guaranteed effective and often untested for GGE.
- GGE playtest report = primary evidence for whether our implementation is fun.
- No source establishes optimal map size, enemy speed, hitpoints, conversion rates, or revenue for GGE. Those require iteration.
