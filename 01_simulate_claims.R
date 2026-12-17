# 01_simulate_claims.R
# Simulates 5 years (2021-2025) of commercial property claims, deflates to historical nominal terms,
# and runs a 10,000-year stochastic pricing simulation for the 2026 treaty year.
# Outputs: simulated_property_claims.csv, portfolio_exposure_summary.csv, stochastic_layer_pricing_2026.csv

set.seed(2026)

# 1. Portfolio assumptions (monetary values in INR Lakhs)
years <- 2021:2025
annual_exposure <- c(1000, 1080, 1020, 1140, 1200) # Insured properties (with 2023 dip)
base_rate_2026  <- 2.80                            # 2026 on-level premium per property (INR Lakhs)
inflation_rate  <- 0.06                            # Annual claims severity trend (6%)
rate_trend      <- 0.03                            # Annual premium rate trend (3%)

claims_list <- list()

# 2. Frequency-severity simulation by accident year (stationary in 2026 cost terms)
for (i in seq_along(years)) {
  yr <- years[i]
  exp_units <- annual_exposure[i]
  
  # Poisson frequency (base rate: 0.12 claims per property)
  n_claims <- rpois(1, lambda = exp_units * 0.12)
  
  # Severity regime split: 90% attritional (Gamma), 10% large/catastrophe (Pareto)
  is_large <- rbinom(n_claims, size = 1, prob = 0.10)
  
  # Attritional claims in 2026 terms: mean = 15 Lakhs (shape = 2, scale = 7.5)
  attritional_2026 <- rgamma(n_claims, shape = 2, scale = 7.5)
  
  # Large claims in 2026 terms: Pareto via inverse transform (threshold = 40 Lakhs, alpha = 2.1)
  u <- runif(n_claims)
  large_2026 <- 40 / (u^(1 / 2.1))
  
  loss_2026 <- ifelse(is_large == 1, large_2026, attritional_2026)
  
  # 3. Deflate 2026-level losses backward to historical nominal amounts
  years_to_2026 <- 2026 - yr
  trend_factor <- (1 + inflation_rate)^years_to_2026
  hist_loss <- loss_2026 / trend_factor
  
  claims_list[[i]] <- data.frame(
    Claim_ID = paste0("CLM-", yr, "-", sprintf("%04d", 1:n_claims)),
    Accident_Year = yr,
    Loss_Type = ifelse(is_large == 1, "Large/Cat", "Attritional"),
    Historical_Loss_Lakhs = round(hist_loss, 2),
    Trend_Factor = round(trend_factor, 4),
    Trended_Loss_2026_Lakhs = round(loss_2026, 2)
  )
}

all_claims <- do.call(rbind, claims_list)

# 4. Exposure and on-level GWP summary (consistent with exposure & 3% rate trend)
onlevel_gwp_2026 <- annual_exposure * base_rate_2026
rate_factor      <- (1 + rate_trend)^(2026 - years)
hist_gwp         <- onlevel_gwp_2026 / rate_factor

portfolio_summary <- data.frame(
  Accident_Year = years,
  Insured_Properties = annual_exposure,
  Historical_GWP_Lakhs = round(hist_gwp, 2),
  Rate_Trend_Factor = round(rate_factor, 4),
  OnLevel_GWP_2026_Lakhs = round(onlevel_gwp_2026, 2)
)

# 5. Export historical datasets for Excel pricing model
write.csv(all_claims, "simulated_property_claims.csv", row.names = FALSE)
write.csv(portfolio_summary, "portfolio_exposure_summary.csv", row.names = FALSE)

# 6. 10,000-Year Stochastic Simulation for 2026 Projected Exposure
props_2026 <- 1250
gwp_2026_projected <- props_2026 * base_rate_2026 # 3,500.00 INR Lakhs

n_sims <- 10000
sim_counts <- rpois(n_sims, lambda = props_2026 * 0.12)
total_sim_claims <- sum(sim_counts)

sim_is_large <- rbinom(total_sim_claims, size = 1, prob = 0.10)
sim_sev_2026 <- ifelse(
  sim_is_large == 1,
  40 / (runif(total_sim_claims)^(1 / 2.1)),
  rgamma(total_sim_claims, shape = 2, scale = 7.5)
)

calc_stochastic_layer <- function(ret, lim) {
  ceded <- pmin(pmax(sim_sev_2026 - ret, 0), lim)
  sum(ceded) / n_sims
}

stochastic_pricing <- data.frame(
  Layer = c("Option A (500L xs 50L)", "Option B (500L xs 100L)", "Option C (500L xs 200L)"),
  Retention_Lakhs = c(50, 100, 200),
  Limit_Lakhs = c(500, 500, 500),
  Projected_2026_GWP = gwp_2026_projected,
  Stochastic_Expected_Loss_Lakhs = round(c(
    calc_stochastic_layer(50, 500),
    calc_stochastic_layer(100, 500),
    calc_stochastic_layer(200, 500)
  ), 2)
)
stochastic_pricing$Stochastic_Pure_Rate_Pct <- round(
  100 * stochastic_pricing$Stochastic_Expected_Loss_Lakhs / gwp_2026_projected, 2
)

write.csv(stochastic_pricing, "stochastic_layer_pricing_2026.csv", row.names = FALSE)

# Summary diagnostics
cat("Total Simulated Claims:", nrow(all_claims), "\n")
cat("Max Trended Claim (INR Lakhs):", max(all_claims$Trended_Loss_2026_Lakhs), "\n")
cat("Claims exceeding 100 Lakhs (1 Cr):", sum(all_claims$Trended_Loss_2026_Lakhs > 100), "\n\n")
print(stochastic_pricing)