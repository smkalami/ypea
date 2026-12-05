# Data of three application examples

The inventory, supply chain and system identification examples load their data from these files, so every run uses the same numbers. The numbers were drawn once with NumPy's default generator (`numpy.random.default_rng`), and each file has one header line.

| File | Contents | How the numbers were drawn |
|---|---|---|
| `inventory_demand.csv` | 60 scenarios of 130 days: scenario, day, demand at shops 1 to 4 | Poisson, means 4, 6, 8 and 10, seed 2026 |
| `inventory_fresh.csv` | 300 new scenarios of 130 days, the same columns, to check a policy | the same, seed 99 |
| `supply_chain_sites.csv` | 12 candidate sites: x and y in km, green (1 for green energy) | seed 7, see below |
| `supply_chain_customers.csv` | 40 customers: x and y in km, demand in units per day | seed 7, see below |
| `system_identification_estimation.csv` | 500 samples of the input u and the output y | seed 21, see below |
| `system_identification_validation.csv` | 300 new samples of u and y | the same generator, drawn right after the estimation data |

The supply chain numbers were drawn in this order: the site positions, the customer positions (uniform on [0, 100]), the demands (integers from 10 to 59) and the green sites (each with probability 0.4).

The system identification input keeps 98 percent of its last value at each step and adds normal noise with standard deviation 0.1 (the first 200 steps are dropped). The output follows the true model of the system identification example, y(t) = 0.7 y(t-1) + u(t-1) - u(t-2) + 0.3 y(t-1) u(t-1) - 0.2 y(t-2)^2 + e(t), with y = 0 for the first two samples and normal noise e of standard deviation 0.05.

Numbers with decimals are written with 17 significant digits, so they read back exactly.
