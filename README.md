# capital_markets_desk_performance

An AtScale SML semantic model of the `CAPITAL_MARKETS_DESK_PERFORMANCE` schema in database `SE_DEMO_LIBRARY`, through
the AtScale data connection `Snowflake Partner`.

- `catalog.yml` and `connections/` are the SML repository files.
- `context/` holds the inputs that the semantic model was built from;
  `context/manifest.yaml` says where they came from.
- `build.yaml` holds the project settings. `comodel` finds the project by this file.

Publish through git and AtScale Design Center.

To test the semantic model with Canary, start with `comodel canary info`: the steps,
the format of `canary-cases.yaml`, and what to do when a step fails.

## Semantic model

`models/capital_markets_desk_performance.yml` (catalog `capital_markets_desk_performance_catalog`): 18 datasets,
10 dimensions, 25 metrics, 11 calculations, 27 relationships. Built from `context/use_case.md`, `context/02_ddl.sql`,
`context/erd.mmd` and `context/data_profile.yaml`.

- **Dimensions:** Date (time; Year > Quarter > Month > Day, with the US exchange calendar flags and prior trading day),
  Geography (Region > Metro, snowflaked; role-played as *Sales Region* for client flow), Business Line, Legal Entity
  (by code, e.g. UKBD; role-played as *Booking Legal Entity* for client flow), Product, Execution Channel, Index,
  Client (by Segment and by Industry), Netting Set (Agreement Type > Netting Set), Trade (Maturity Year > Trade).
- **Query datasets:** the two exposure facts carry the netting set's client and legal entity, so risk slices by Client
  and Legal Entity directly; client flow carries the governed electronic and client-flow splits from the channel flags.
- **Semi-additive (last over Date):** index levels, MTM, collateral, RC, PFE, EAD, RWA, month-end headcount.

## How the four headline questions are answered

1. **Index moves.** `Close Level` by Index and Day (11/12 and 11/19), or `Close Level WoW Change %` at 11/19;
   `Period High Close` for Atlas Composite in Month 2026-10 (closing high; `Intraday High Level` only when asked).
2. **Top-10 RC.** Rank Real Money clients by `RWA` on Day 2026-11-20 (all legal entities); for those clients take
   `Netted Trade Replacement Cost` on 2026-11-19 and 2026-11-20, filtered to Legal Entity UKBD, Product FX Forward,
   Agreement Type "ISDA without CSA", Maturity Date > 2026-12-31. The calc nets selected trades' MTM per netting set
   before flooring at zero.
3. **EMEA vs firm PnL per head.** Sum `Underperforms Firm PnL per Head` for Region EMEA over Quarters 2020-Q4 to
   2026-Q3. `PnL per Head` = quarterly Net Revenue / average month-end employee headcount (ratio of sums).
4. **Electronification.** `Electronic Share` by Sales Region for Years 2021 and 2025; `Electronic Notional` by
   Client Industry (2025 minus 2021) within the leading region.

## Notes

- `unrelated_dimensions_handling: repeat` on every metric.
- Canary was not run: `canary.url` is not configured.
