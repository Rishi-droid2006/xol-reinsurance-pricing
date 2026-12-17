# Per-Risk Excess-of-Loss (XoL) Reinsurance Pricing

Pricing a per-risk excess-of-loss reinsurance treaty for a simulated commercial property portfolio, using R for the simulation and Excel for the pricing model.

**Tools:** R, Excel
**Note:** all data is simulated. Every assumption below is illustrative and is not fitted to real claims.

## The question

An insurer writes commercial property business and wants to buy per-risk XoL reinsurance for 2026. It is choosing between three retentions, each with a ₹500L limit:

| Option | Layer | Insurer keeps |
|---|---|---|
| A | ₹500L xs ₹50L | losses up to ₹50L per claim |
| B | ₹500L xs ₹100L | losses up to ₹100L per claim |
| C | ₹500L xs ₹200L | losses up to ₹200L per claim |

For each option the project answers two questions:
1. What should the reinsurer charge (the technical rate and premium)?
2. How much does the cover reduce the volatility of the insurer's loss ratio, after paying for it?

All amounts are in INR lakhs (L).

## Method

1. **Simulate claims (R).** For each of 2021 to 2025, the number of claims is Poisson with mean = properties × 0.12. Each claim is flagged large with probability 10%. Routine claims follow a Gamma distribution (mean ₹15L) and large claims follow a Pareto distribution above ₹40L (α = 2.1). Losses are drawn in 2026 money and divided by the trend factor to give the historical amounts.
2. **Trend claims and on-level premium.** Claims are trended at 6% a year to 2026 terms. Premium is built from exposure × a ₹2.80L base rate, then on-levelled for a 3% annual rate change so that all years are on 2026 rate levels.
3. **Layer losses.** For each claim, the layer pays `MIN(MAX(claim − retention, 0), limit)`.
4. **Price by burning cost (Excel).** Burning cost rate = 5-year ceded losses ÷ 5-year on-level premium. Technical rate = burning cost × 1.25 (15% risk margin plus 10% expenses and brokerage). Premium = technical rate × projected 2026 premium (₹3,500L = 1,250 properties × ₹2.80L).
5. **Cross-check by simulation (R).** The 2026 portfolio is simulated 10,000 times. The expected layer loss is the total ceded loss divided by 10,000. The same loading is applied.
6. **Compare layers.** Net loss ratio = (claims − recoveries) ÷ on-level premium + reinsurance technical rate. Average, volatility (sample standard deviation), worst year and volatility reduction versus gross are compared. A switch on the `Assumptions` sheet selects the experience rate or the simulation rate.

## Results

**Claims:** 658 simulated claims over 5,440 property-years. The number of claims above each retention was 49 (₹50L), 8 (₹100L) and 1 (₹200L).

**Pricing**

| | Option A | Option B | Option C |
|---|---|---|---|
| 5-year ceded losses (L) | 1,481.41 | 447.76 | 87.10 |
| Burning cost rate | 9.73% | 2.94% | 0.57% |
| Technical rate, experience | 12.16% | 3.67% | 0.71% |
| 2026 premium, experience (L) | 425.50 | 128.61 | 25.02 |
| Expected annual layer loss, simulation (L) | 407.40 | 170.19 | 68.13 |
| Pure rate, simulation | 11.64% | 4.86% | 1.95% |
| Technical rate, simulation | 14.55% | 6.08% | 2.43% |
| 2026 premium, simulation (L) | 509.25 | 212.74 | 85.16 |
| Simulation ÷ experience pure rate | 1.20x | 1.65x | 3.40x |

The simulated price is higher than the burning cost, and the gap widens for higher layers. Few claims reach a high layer in five years (a single claim for Option C), so burning cost is based on very little data there. The simulation reflects what 10,000 possible years would produce under the stated assumptions.

**Loss ratio comparison** (net of reinsurance, using the simulation rate)

| | Gross | Option A | Option B | Option C |
|---|---|---|---|---|
| 5-year average loss ratio | 88.62% | 93.60% | 91.84% | 90.53% |
| Annual volatility | 8.30% | 5.32% | 7.25% | 8.41% |
| Worst single year | 96.39% | 98.70% | 99.38% | 98.82% |
| Volatility reduction vs gross | n/a | 35.9% | 12.7% | −1.4% |

## What the results show

- **Lower retention reduces volatility more but costs more.** Option A cuts volatility the most and has the highest price. Option C is cheap but barely changes the result.
- **Per-risk cover protects against large single claims, not a bad year made of many ordinary claims.** In the worst year (2024) most of the loss came from claims below the retention, so the reinsurance fee exceeded the recoveries for B and C.
- **There is no single best option in this model.** The choice depends on how much volatility the insurer wants to remove and how much it is willing to pay.

## Limitations

- **Illustrative assumptions.** Claim frequency (0.12), the 10% large-claim share, the Gamma and Pareto parameters, the 6% inflation, the 3% rate trend and the 25% loading are not calibrated to market data.
- **Sums insured are not modelled.** All properties are identical (₹2.80L premium each) and claims are not capped at a sum insured.
- **Independence.** Claim counts are Poisson, so claims are assumed independent. Catastrophe events that hit many properties are out of scope for a per-risk treaty.
- **No discounting.** Losses are trended for inflation but not discounted for the time value of money. Property claims are short-tail: they are reported and paid within a year or two, so the investment income lost by ignoring the delay is small. Not discounting makes the prices slightly higher than they would otherwise be, which is the cautious direction. It would matter much more for long-tail classes, where claims can take many years to settle.
- **Short history.** Burning cost for high layers is noisy because it depends on very few claims.
- **Volatility** is the sample standard deviation of only five annual loss ratios, so it is itself a noisy estimate.
- **Not tested for sensitivity.** The effect of changing the frequency, large-claim share or tail parameter has not been run yet.

## Possible extensions

- **Sensitivity analysis.** Re-run the pricing for different claim frequencies (0.08 / 0.12 / 0.16), large-claim shares and Pareto tail parameters, to see how much the prices depend on the assumptions.
- **Retention grid.** Price a range of retentions over the 10,000-year simulation and compare cost against volatility and tail risk, to look for an efficient retention instead of three fixed options.

## Files

| File | Purpose |
|---|---|
| `01_simulate_claims.R` | Simulates 2021 to 2025 claims, then runs the 10,000-year simulation for 2026. Uses `set.seed(2026)`. |
| `simulated_property_claims.csv` | The 658 simulated claims (historical and trended amounts). |
| `portfolio_exposure_summary.csv` | Exposure, historical and on-level premium by year. |
| `stochastic_layer_pricing_2026.csv` | Expected layer loss and pure rate from the 10,000-year simulation. |
| `XoL_Treaty_Pricing_Model.xlsx` | Excel model: `Claims_data`, `Assumptions`, `Layer_Pricing`, `Executive_Summary`. |

## How to reproduce

1. Run `01_simulate_claims.R` in R. It writes the three CSV files.
2. The workbook already contains the claims data and the simulated layer losses. To rebuild it, paste `simulated_property_claims.csv` into `Claims_data` and the simulation values into `Layer_Pricing` row 17.
3. In `Assumptions`, cell D11 switches between the experience rate (1) and the simulation rate (2).
