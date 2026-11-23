# Level design and encounter geometry

## Design principles
1. **Topology before decoration**: connect meaningful loops and shortcuts; keep multiple escape routes and navigable doors/windows. Dead ends must provide reward or an explicitly signaled risk.
2. **Encounter density before acreage**: scale the world only if travel, cover and player encounters improve. Dense landmarks, objectives and extraction routes matter more than raw studs.
3. **Asymmetry with readability**: varied building footprints, offset roads, height changes, visual landmarks and color-coded districts; maintain recognizable path hierarchy and enough orientation cues.
4. **Sightline rhythm**: open approach → breakable LOS → cover → side route → exposure near high-value loot. A sniper needs meaningful sightlines; scatter/SMG need close-range routes.
5. **Interiors as game objects**: at least two viable ways out of key buildings; player vaults and villain pathfinding each verified. Door interactions have time limits and counterplay.
6. **Environmental traps**: warn, activate, recover, prevent grief-locks. Mimic trees need tell and readable release; knockback/stun must avoid overlaps that make a player helpless indefinitely.
7. **Risk zones**: safe neighborhood → contested factory → dangerous vault with different silhouettes, path pressures and reward *distribution*. Tune after observing routes.
8. **Exfil space**: two or more approach vectors, emergency cover, a contested funnel, space to juke AI and players; protect route against impossible multi-guard camping.
9. **Performance**: reuse modular MeshParts, simple collision proxies, cheap decor LOD, prioritize mobile; keep art density visible from player camera.

## GGE environment acceptance
- Take one screenshot from each district at player camera height. Can a player identify district by silhouette/color without reading HUD?
- Perform one chase that crosses a building: enter door → break LOS → vault out → villain takes viable route.
- Approach each exfil by two routes; no single permanent choke dominates.
- Count dead travel spans (>10s no loot, cover, enemy, traversal choice): reduce them.
- Profile on a low-end actual device before public launch; Studio device emulator is for layout/controls, not definitive memory testing.

## Source basis
bytecauldron/awesome-level-design catalogues The Level Design Book, readability and guiding-player articles, combat resources, and practical tools. Roblox official strategy warns that oversize multiplayer spaces may spread players too thin.
