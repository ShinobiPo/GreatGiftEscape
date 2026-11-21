## What
<!-- One milestone task. Link the issue: Closes #N -->

## Why

## Files / instances touched

## How Claude should test this in Studio
<!-- Exact steps, expected Output lines, expected numbers (e.g. carry 5/5, +25 coins). -->

## Checklist
- [ ] Server validates every client argument (type, range, rate, distance, round state)
- [ ] New remotes added to `src/shared/Remotes.luau` only
- [ ] Tunables in `GameConfig.luau`
- [ ] No external asset IDs, no paid assets, no DataStore other than `GGE_Profiles_DEV_v1`
- [ ] `selene src` and `stylua --check src` pass
