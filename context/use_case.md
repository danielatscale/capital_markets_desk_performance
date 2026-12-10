# Capital Markets Desk Performance

## Scenario

A global investment bank's institutional securities business wants analysts and finance users to ask questions in
plain language and get the same answer from any tool or agent. The test is four questions from the business, one
per kind of data: market data, risk, revenue and headcount, and sales. Each is easy to state and easy for a model
to get wrong. The model's SQL is usually valid; the answer is wrong because the model does not know the
definition: which index series and which "high", which date fixes a top-10 list, how replacement cost nets, how
two fact tables at different grains combine, and what counts as electronic.

The demo shows each question answered twice: by an LLM writing SQL against the raw tables, then through AtScale,
where the definitions live in the semantic model. Both answers are exact and verified (`nlq_smoke_tests.sql`).

The data is fictional:
- three equity indexes (Meridian 500, Atlas Composite, Meridian SmallCap 600);
- 160 institutional clients with OTC derivatives booked across five legal entities;
- PnL by region and headcount by office (metro);
- client trading flow by execution channel.

No company name appears in any identifier or data value. In the demo, "S&P 500" is the Meridian 500,
"Nasdaq Composite" is the Atlas Composite, and the UK broker-dealer is `UKBD`.

**As-of date:** 2026-11-30. The last closed quarter for PnL and headcount is 2026-Q3. Currency: USD.

## The four headline questions

| # | Theme | Question (as the business asked it, with the fictional names) |
|---|---|---|
| M1 | Market data | What was the Meridian 500's week-on-week change from 11/12 to 11/19/2026, and how far was the Atlas Composite below its October 2026 high at the 11/19 close? |
| R1 | Risk data | For our top 10 Real Money clients by total RWA on 2026-11-20, what was the day-on-day change from 2026-11-19 to 2026-11-20 in the unmargined RC on their UKBD-booked FX forwards maturing after 2026 year-end? |
| P1 | Revenue / headcount | Based on a 6-year lookback, how many times did the EMEA region underperform the global average of PnL to metro headcount ratio? |
| S1 | Sales data | Which Sales region has seen the most electronification from 2021 to 2025, and which client industry is it concentrated in? |

## All 24 questions (48 smoke-test queries: governed + LLM alone)

| Area | Questions |
|---|---|
| M. Market: time series and period calculations | M1 headline · M2 YTD return of each index at 11/30 · M3 QTD vs the same point last year · M4 largest one-day drop in October · M5 monthly returns for 2026 · M6 trading days in November and the holiday |
| R. Risk: ranking, filters and point-in-time snapshots | R1 headline · R2 top 10 Real Money clients by total RWA · R3 unmargined RC by booking entity · R4 netting sets whose RC went from zero to positive · R5 RWA share by client segment · R6 FX forward notional maturing after year-end by currency pair |
| P. Revenue / headcount: a ratio across two facts | P1 headline · P2 PnL per head by region, 2026-Q3 · P3 London vs Frankfurt headcount · P4 firm PnL per head by year · P5 region that improved PnL per head most · P6 the headline by year |
| S. Sales: governed electronification | S1 headline · S2 electronic share by product · S3 share by notional vs trade count · S4 EMEA electronic flow by industry · S5 fastest-growing channel · S6 voice share decline by region |

## Governed definitions (what the model must know)

- **Index level:** the price-return series (`dim_index.is_headline_level`); each index family also has a total-return series.
- **Period high:** the highest close in the period; the intraday high only when asked.
- **Period bases:**
  - Week on week: same weekday a week earlier.
  - Day on day: the prior trading day (`dim_date.prior_us_trading_day`).
  - YTD: prior year's last trading day.
  - QTD: prior quarter's last trading day.
  - Monthly: month-end close to month-end close.
- **Trading days:** `dim_date.is_us_trading_day`, not weekdays.
- **Real Money:** `client_segment = 'Real Money'` (asset managers, pension funds, insurers, endowments and foundations).
- **Total RWA:** sum over every legal entity and risk type on one business date. A top-N list is fixed on the stated date and kept for comparisons.
- **Booking filters** (for example UKBD) apply to the trades, not to the client ranking.
- **Replacement cost (RC):** max(net MTM − collateral, 0) per netting set, then summed. For a subset of trades, net the selected trades' MTM within each netting set before flooring. Unmargined means no CSA, so no collateral.
- **After 2026 year-end:** `maturity_date > 2026-12-31`.
- **PnL per head:**
  - Quarterly net revenue ÷ the average of the quarter's month-end employee headcounts.
  - Metros roll up to regions; contractors are excluded.
  - The global ratio is firm PnL ÷ firm headcount (ratio of sums).
  - A 6-year lookback is the 24 closed quarters 2020-Q4 to 2026-Q3.
- **Electronification:**
  - Notional on `counts_as_electronic` channels (platform, RFQ, algo, DMA) ÷ client-flow notional (internal crosses excluded), by sales coverage region.
  - Measured on notional, not trade count; voice-assisted electronic is not electronic.
  - "Concentrated in" = the industry contributing most of the growth in electronic notional.

## Engineered stories (seed-42 numbers)

| # | Story | Evidence |
|---|---|---|
| E1 | The Meridian 500 fell 2.13% week on week (8,612.40 to 8,429.07). The Atlas Composite closed 8.48% (2,320 points) below its October closing high of 27,360 (10-28); the intraday high of 27,612 (10-29) would give 9.31%. | M1 |
| E2 | YTD from the 2025 year-end close: Meridian 500 +4.78% (the first-2026-close base gives +3.11%). QTD −3.00% vs +1.73% a year earlier. The largest October drop is −2.72% on 10-01; a LAG inside October misses it and reports −1.35% on 10-26. | M2-M5 |
| E3 | November 2026 has 20 trading days and 21 weekdays; the exchange was closed on 2026-11-26 (Thanksgiving). | M6 |
| E4 | Ranked by total RWA, Thornbury Investors is 10th on 2026-11-20 but 11th on 2026-11-19, so re-ranking each day changes the client set. | R1, R2 |
| E5 | Unmargined RC on the top-10's UKBD FX forwards after year-end rose $17.875M day on day. The LLM-alone query (UKBD-only ranking, trade-level positive MTM, maturities on 12-31 kept) says +$29.639M. Trade-level sums overstate RC about 4x (UKBD $1,356.9M vs $321.1M). | R1, R3 |
| E6 | EMEA's PnL per head was below the firm's in 16 of the last 24 quarters. Joining PnL to metro headcount row by row (fan-out) says 0. By year it is 6 of 6, and against the simple average of regional ratios 0 of 6. | P1, P2, P6 |
| E7 | Asia Pacific improved PnL per head most from 2020 to 2025 (+7.95%) while Americas grew revenue most (+7.96%). London headcount fell from 4,215 to 3,720 as Frankfurt grew from 500 to 960. | P3, P5 |
| E8 | Governed, EMEA electronified most from 2021 to 2025: 57.9% to 67.5% (+9.55pp). Pension funds contributed 38.8% of the growth in electronic notional. Counting voice-assisted trades as electronic makes Asia Pacific the leader (+18.28pp), and trade counts put electronification near 90%. | S1-S6 |

## Grain

| Table | Grain | Rows |
|---|---|---|
| dim_date | day, 2019-01-01 to 2026-12-31, with the US exchange calendar | 2,922 |
| dim_region / dim_metro / dim_business_line | reference | 3 / 10 / 3 |
| dim_legal_entity / dim_product / dim_channel / dim_index | reference | 5 / 12 / 7 / 5 |
| dim_client | institutional client | 160 |
| dim_netting_set | client x legal entity master agreement | 222 |
| dim_trade | OTC derivative trade | 5,218 |
| fact_index_daily | index series x trading day, 2019-01-02 to 2026-11-30 | 9,945 |
| fact_trade_exposure_daily | live trade x business day, 2026-10-01 to 2026-11-30 | 192,787 |
| fact_netting_set_exposure_daily | netting set x business day | 9,546 |
| fact_client_rwa_daily | business day x client x legal entity x risk type | 22,876 |
| fact_pnl_monthly | month x region x business line, 2019-01 to 2026-09 | 837 |
| fact_headcount_monthly | month end x metro x business line | 2,790 |
| fact_client_flow_monthly | month x client x product x channel, 2020-01 to 2025-12 | 214,632 |

## Aggregate shape

- **Indexes, 2026-11-30 close:** Meridian 500 8,538.80, Atlas Composite 25,512.80, Meridian SmallCap 600 1,489.40.
- **RWA on 2026-11-20:** about $40B. Real Money 76%, hedge funds 14%, corporates 8%.
- **Unmargined RC on 2026-11-20:** $569M across 86 netting sets, of which UKBD is $321M.
- **2026-Q3 PnL:** $7.49B. Employees about 18,670; PnL per head $401K for the quarter.
- **Client flow 2025:** about $9.2T notional; 67.7% electronic by notional and 91.7% by trade count.

## Known limitations

- USD only. Indexes are fictional with synthetic levels; there are no constituents.
- SA-CCR is simplified: RC uses netting-set net MTM and collateral; the PFE add-on uses supervisory factors only.
- Client flow is monthly by client, product and channel; there are no individual trades or salespeople.
- PnL is by region and business line, not by desk or metro; per-head ratios are regional.
