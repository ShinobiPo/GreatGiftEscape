---
title: ADR-001 — Separate project, repository and Roblox universe
status: accepted
date: 2026-11-21
source: owner kickoff brief 2026-11-21
---

# ADR-001 — Separate project, repository and Roblox universe

**Decision.** The Great Gift Escape lives in its own folder (`C:\Users\juani\Projects\GreatGiftEscape`),
its own Git repository (recommended GitHub: private `ShinobiPo/GreatGiftEscape`), and its own Roblox
experience/universe when one is created. It never uses ASCENSION's place, universe or DataStores.

**Why.** The owner required no changes to production ASCENSION and no shared production DataStores. Roblox
DataStores are scoped per universe, so a separate experience guarantees separation without naming tricks.

**Consequences.** Shared tooling is copied and adapted (see [[Reuse_Audit]]), not linked. Studio tools must
pick the GGE instance explicitly.
