# capital_markets_desk_performance

An AtScale SML semantic model of the `CAPITAL_MARKETS_DESK_PERFORMANCE` schema in database `SE_DEMO_LIBRARY`, through
the AtScale data connection `Snowflake Partner`. Built from the use case, DDL, data profile and ERD in `context/`.

- `catalog.yml` and `connections/` are the SML repository files.
- `datasets/` (18), `dimensions/` (10), `metrics/` (23), `calculations/` (14), `models/` (1 model, 23 relationships).
- `context/` holds the inputs; `context/manifest.yaml` says where they came from. `build.yaml` holds the project settings.

## Governed definitions in the model

| Question | How the model answers it |
|---|---|
| Meridian 500 week-on-week, 11/12 to 11/19 | `Close Level WoW Change %` at Date Day 2026-11-19 (same weekday a week earlier) |
| Atlas Composite below its October high at 11/19 | `Close vs Prior Month High %` at Day 2026-11-19 (highest *close* of the prior month; `Intraday High` only when asked) |
| Top 10 Real Money by total RWA on 11-20 | `RWA` by Client, Client Segment = Real Money, Day 2026-11-20 (no booking filter on the ranking) |
| DoD unmargined RC on their UKBD FX forwards maturing after 2026 | `Replacement Cost Netted Selection` for those clients, Booking Legal Entity = UKBD, Product = FX Forward, Is Margined = false, Maturity Date > 2026-12-31, on 11-19 and 11-20 |
| EMEA quarters below the global PnL per head, 6-year lookback | `Below Firm PnL per Head` by Quarter for Region = EMEA, 24 quarters 2020-Q4 to 2026-Q3, summed |
| Most electronification 2021 to 2025 and the industry | `Electronic Share` by Sales Region and Year; growth in `Electronic Notional` by Client Industry |

- Index levels: `Close Level` is semi-additive (last trading day of the period); filter the Index (headline series = price return).
- Risk snapshots (MTM, collateral, RC, PFE, EAD, RWA) are semi-additive over the date: the last business date of the period.
- RC = max(net MTM - collateral, 0) per netting set, then summed; for a subset of trades the selected trades are netted
  within each netting set before flooring. `Trade Standalone RC` is trade-level and overstates RC.
- Booking legal entity of trades comes from the netting set (role `Booking Legal Entity`), separate from the RWA `Legal Entity`,
  so a booking filter does not change the client ranking.
- PnL per head = net revenue / average of month-end employee headcounts (contractors excluded). The firm ratio is a ratio of sums.
- Electronic share = electronic notional / client-flow notional (internal crosses excluded); a query dataset applies the
  `DIM_CHANNEL` flags. Measured on notional; voice-assisted electronic is not electronic.

## Known limitations

- Day-on-day comparisons are made by querying the two business dates; there is no prior-trading-day calculation.
- `Prior Month Highest Close` and the WoW calcs are meant for the Day level.
- Client coverage region is not modeled; the Sales Region of client flow is (role `Sales Geography`).

Publish through git and AtScale Design Center. Validate with `comodel validate`.
