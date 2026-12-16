# YPEA: Yarpiz Evolutionary Algorithms for MATLAB

![YPEA: Yarpiz Evolutionary Algorithms](assets/ypea-hero.png)

[![Docs](https://img.shields.io/badge/docs-online-blue)](https://smkalami.github.io/ypea-docs/)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24840979.svg)](https://doi.org/10.5281/zenodo.24840979)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

**Define your optimization problem once. Solve it with any of 30+ metaheuristics.**

Genetic algorithms, particle swarms, CMA-ES, L-SHADE, NSGA-II, ant colonies, tabu search and
more all take the same problem and return the same result. Switching methods is one line, so you
can find what works for your problem and compare methods fairly.

This is version 2.0, a complete redesign. Version 1.1 code does not run on it: see
[Upgrading from version 1.1](#upgrading-from-version-11).

### 📖 [Read the documentation](https://smkalami.github.io/ypea-docs/)

[Getting started](https://smkalami.github.io/ypea-docs/getting-started/) ·
[User guide](https://smkalami.github.io/ypea-docs/guide/problems/) ·
[All algorithms](https://smkalami.github.io/ypea-docs/algorithms/) ·
[Applications](https://smkalami.github.io/ypea-docs/applications/) ·
[Examples](examples) ·
[API reference](https://smkalami.github.io/ypea-docs/api/core/)

The documentation covers both YPEA for MATLAB and YPEA for Python.

## Install

MATLAB R2021a or newer (tested on R2026b). No other toolbox is needed.

- **Toolbox file:** download `ypea-2.2.0.mltbx` from the
  [latest release](https://github.com/smkalami/ypea/releases/latest) and open it in MATLAB.
- **From the source:** clone this repository and add its folder (the one that holds `+ypea`)
  to the path:

  ```matlab
  addpath("path/to/ypea")
  ```

The Parallel Computing Toolbox is optional. With it, experiments, tuning and the evaluation of
a slow objective (`solve(..., parallel=true)`) run in parallel.

## A first run

Find 20 numbers in [-10, 10] that minimize the sphere function:

```matlab
problem = ypea.Problem( ...
    vars=ypea.Real("x", shape=20, lb=-10, ub=10), ...
    objective=@(sol) ypea.benchmarks.sphere(sol.x));

result = ypea.GA(max_nfe=20000).solve(problem, seed=1);
disp(result.best.obj_value)
```

```
   5.5400e-08
```

Want another method? Replace `ypea.GA` with `ypea.LSHADE`, `ypea.PSO`, `ypea.CMAES` or any other.
The [Getting started](https://smkalami.github.io/ypea-docs/getting-started/) page takes you from
here to your own problem in a few minutes. Type `help ypea.GA` (or any other class) for help
without a connection.

## Why YPEA

- **One problem model for every algorithm.** Real, integer, binary, permutation, selection,
  partition and fixed sum variables are all encoded in [0, 1], so an algorithm made for real
  vectors also solves orders, selections and groupings. Only the three ant colony methods and
  GRASP, which build discrete solutions, do not take real and fixed sum variables.
  [Problems and variables](https://smkalami.github.io/ypea-docs/guide/problems/)
- **Constraints built in.** Return `[f, g]` and YPEA applies Deb's feasibility rules, or a
  penalty if you prefer. Equality constraints too.
  [Objectives and constraints](https://smkalami.github.io/ypea-docs/guide/objectives/)
- **Results you can trust.** The same seed gives the same result, the evaluation budget is never
  exceeded, and every improvement is recorded.
  [Results and plots](https://smkalami.github.io/ypea-docs/guide/results/)
- **Research ready.** Run many algorithms on many problems, in parallel when the Parallel
  Computing Toolbox is installed. Resume interrupted studies, and get Wilcoxon, Friedman and
  Holm tests with LaTeX, Markdown and HTML tables.
  [Experiments and statistics](https://smkalami.github.io/ypea-docs/guide/experiments/)
- **Benchmarks included.** 26 classic functions with shift and rotation, the CEC 2017 and
  CEC 2022 suites, and the ZDT, DTLZ and WFG problems with several objectives.
  [Benchmarks](https://smkalami.github.io/ypea-docs/guide/benchmarks/)
- **Real problems included.** TSP, knapsack, QAP, vehicle routing, assignment, hub location and
  engineering design, with readers for the standard instance libraries.
  [Test problems](https://smkalami.github.io/ypea-docs/guide/test-problems/)
- **Worked applications.** Job shop scheduling, economic dispatch, PID tuning, portfolio selection,
  vehicle routing with time windows, supply chain design, system identification and more, each
  with the model, the code and a comparison against the best known result.
  [Applications](https://smkalami.github.io/ypea-docs/applications/)
- **Fits your workflow.** Vectorized objectives, callbacks, and ask and tell when your simulator
  drives the loop.
  [Ask and tell](https://smkalami.github.io/ypea-docs/guide/ask-tell/)
- **Tuning built in.** Find good settings for your problem with iterated racing.
  [Tuning](https://smkalami.github.io/ypea-docs/tuning/)

## The algorithms

More than 30 metaheuristics, three reference methods for comparisons (Hill Climbing, Nelder-Mead
and Random Search), and two ways to combine them:

| Abbreviation | Full name | MATLAB class | Family |
|---|---|---|---|
| GA | [Genetic Algorithm](https://smkalami.github.io/ypea-docs/algorithms/ga/) | `ypea.GA` | Evolutionary |
| DE | [Differential Evolution](https://smkalami.github.io/ypea-docs/algorithms/de/) | `ypea.DE` | Evolutionary |
| JADE | [Adaptive Differential Evolution with Optional External Archive](https://smkalami.github.io/ypea-docs/algorithms/jade/) | `ypea.JADE` | Evolutionary |
| SHADE | [Success-History Based Adaptive Differential Evolution](https://smkalami.github.io/ypea-docs/algorithms/shade/) | `ypea.SHADE` | Evolutionary |
| L-SHADE | [SHADE with Linear Population Size Reduction](https://smkalami.github.io/ypea-docs/algorithms/lshade/) | `ypea.LSHADE` | Evolutionary |
| CMA-ES | [Covariance Matrix Adaptation Evolution Strategy](https://smkalami.github.io/ypea-docs/algorithms/cmaes/) | `ypea.CMAES` | Evolutionary |
| IPOP-CMA-ES | [CMA-ES with Restarts and Increasing Population Size](https://smkalami.github.io/ypea-docs/algorithms/ipop-cmaes/) | `ypea.IPOPCMAES` | Evolutionary |
| BBO | [Biogeography-Based Optimization](https://smkalami.github.io/ypea-docs/algorithms/bbo/) | `ypea.BBO` | Evolutionary |
| CA | [Cultural Algorithm](https://smkalami.github.io/ypea-docs/algorithms/ca/) | `ypea.CA` | Evolutionary |
| ICA | [Imperialist Competitive Algorithm](https://smkalami.github.io/ypea-docs/algorithms/ica/) | `ypea.ICA` | Evolutionary |
| IWO | [Invasive Weed Optimization](https://smkalami.github.io/ypea-docs/algorithms/iwo/) | `ypea.IWO` | Evolutionary |
| HS | [Harmony Search](https://smkalami.github.io/ypea-docs/algorithms/hs/) | `ypea.HS` | Evolutionary |
| TLBO | [Teaching-Learning-Based Optimization](https://smkalami.github.io/ypea-docs/algorithms/tlbo/) | `ypea.TLBO` | Evolutionary |
| PSO | [Particle Swarm Optimization](https://smkalami.github.io/ypea-docs/algorithms/pso/) | `ypea.PSO` | Swarm intelligence |
| ABC | [Artificial Bee Colony](https://smkalami.github.io/ypea-docs/algorithms/abc/) | `ypea.ABC` | Swarm intelligence |
| BA | [Bees Algorithm](https://smkalami.github.io/ypea-docs/algorithms/ba/) | `ypea.BA` | Swarm intelligence |
| FA | [Firefly Algorithm](https://smkalami.github.io/ypea-docs/algorithms/fa/) | `ypea.FA` | Swarm intelligence |
| ACOR | [Ant Colony Optimization for Continuous Domains](https://smkalami.github.io/ypea-docs/algorithms/acor/) | `ypea.ACOR` | Swarm intelligence |
| AS | [Ant System (with Elitist and Rank-Based AS)](https://smkalami.github.io/ypea-docs/algorithms/ant-system/) | `ypea.AntSystem` | Ant colonies (discrete problems) |
| ACS | [Ant Colony System](https://smkalami.github.io/ypea-docs/algorithms/ant-colony-system/) | `ypea.AntColonySystem` | Ant colonies (discrete problems) |
| MMAS | [MAX-MIN Ant System](https://smkalami.github.io/ypea-docs/algorithms/max-min-ant-system/) | `ypea.MaxMinAntSystem` | Ant colonies (discrete problems) |
| TS | [Tabu Search](https://smkalami.github.io/ypea-docs/algorithms/tabu-search/) | `ypea.TabuSearch` | Local search |
| VNS | [Variable Neighborhood Search](https://smkalami.github.io/ypea-docs/algorithms/vns/) | `ypea.VNS` | Local search |
| ILS | [Iterated Local Search](https://smkalami.github.io/ypea-docs/algorithms/ils/) | `ypea.ILS` | Local search |
| GRASP | [Greedy Randomized Adaptive Search Procedure](https://smkalami.github.io/ypea-docs/algorithms/grasp/) | `ypea.GRASP` | Local search |
| SA | [Simulated Annealing](https://smkalami.github.io/ypea-docs/algorithms/sa/) | `ypea.SA` | Local search |
| NSGA-II | [Non-dominated Sorting Genetic Algorithm II](https://smkalami.github.io/ypea-docs/algorithms/nsga2/) | `ypea.NSGAII` | Multiple objectives |
| NSGA-III | [Non-dominated Sorting Genetic Algorithm III](https://smkalami.github.io/ypea-docs/algorithms/nsga3/) | `ypea.NSGAIII` | Multiple objectives |
| MOEA/D | [Multi-Objective Evolutionary Algorithm Based on Decomposition](https://smkalami.github.io/ypea-docs/algorithms/moead/) | `ypea.MOEAD` | Multiple objectives |
| MOPSO | [Multi-Objective Particle Swarm Optimization](https://smkalami.github.io/ypea-docs/algorithms/mopso/) | `ypea.MOPSO` | Multiple objectives |
| SPEA2 | [Strength Pareto Evolutionary Algorithm 2](https://smkalami.github.io/ypea-docs/algorithms/spea2/) | `ypea.SPEA2` | Multiple objectives |
| HC | [Hill Climbing](https://smkalami.github.io/ypea-docs/algorithms/hill-climbing/) | `ypea.HillClimbing` | Reference methods |
| RS | [Random Search](https://smkalami.github.io/ypea-docs/algorithms/random-search/) | `ypea.RandomSearch` | Reference methods |
| NM | [Nelder-Mead Simplex](https://smkalami.github.io/ypea-docs/algorithms/nelder-mead/) | `ypea.NelderMead` | Reference methods |
| Sequence | [Several algorithms one after another on one budget](https://smkalami.github.io/ypea-docs/algorithms/sequence/) | `ypea.Sequence` | Hybrids |
| Memetic | [Local search inside any population algorithm](https://smkalami.github.io/ypea-docs/algorithms/memetic/) | `local_search=` setting | Hybrids |

`ypea.HC`, `ypea.TS`, `ypea.AS`, `ypea.ACS` and `ypea.MMAS` are short names for the classes above.
Each algorithm page explains the method, lists its settings with their sources, and shows a run
with real output. Not sure where to start? See
[choosing an algorithm](https://smkalami.github.io/ypea-docs/algorithms/).

## Where to find what

| I want to | Go to |
|---|---|
| Solve my first problem | [Getting started](https://smkalami.github.io/ypea-docs/getting-started/) |
| Model integers, tours, selections or groups | [Problems and variables](https://smkalami.github.io/ypea-docs/guide/problems/) |
| Add constraints | [Objectives and constraints](https://smkalami.github.io/ypea-docs/guide/objectives/) |
| Optimize several objectives | [Multiple objectives](https://smkalami.github.io/ypea-docs/guide/multi-objective/) |
| Compare algorithms for a paper | [Experiments and statistics](https://smkalami.github.io/ypea-docs/guide/experiments/) |
| Plot convergence and fronts | [Results and plots](https://smkalami.github.io/ypea-docs/guide/results/) |
| Use my own simulator | [Ask and tell](https://smkalami.github.io/ypea-docs/guide/ask-tell/) |
| See real problems solved step by step | [Applications](https://smkalami.github.io/ypea-docs/applications/) |
| See complete scripts | [examples folder](examples) |
| Move my code from version 1.1 | [Migration guide](docs/migration.md) |

## Upgrading from version 1.1

Version 2.0 replaces the `ypea_*` functions with classes in the `ypea` namespace, such as
`ypea.Problem`, `ypea.Real` and `ypea.PSO`. The old names are gone, so version 1.1 code needs
changes. The [migration guide](docs/migration.md) maps every old function and setting to the new
one, with code before and after.

Version 2.0 also fixes the known defects of version 1.1 and follows the published version of each
algorithm, so some defaults and results differ. The
[changes from the original toolbox](https://smkalami.github.io/ypea-docs/changes/) lists them.

To keep using version 1.1, get it from
[release v1.1](https://github.com/smkalami/ypea/releases/tag/v1.1). The two versions have
different add-on identifiers, so both can be installed at the same time.

## The YPEA ecosystem

YPEA is a set of separate projects that share one design. Each has its own releases.

| Project | Links |
|---|---|
| YPEA for Python, the library | [GitHub](https://github.com/smkalami/ypea-python), [PyPI](https://pypi.org/project/ypea/), DOI [10.5281/zenodo.24744973](https://doi.org/10.5281/zenodo.24744973) |
| YPEA for MATLAB, the toolbox | [GitHub](https://github.com/smkalami/ypea), DOI [10.5281/zenodo.24840979](https://doi.org/10.5281/zenodo.24840979) |
| YPEA Studio, the browser app | [ypea.yarpiz.com](https://ypea.yarpiz.com/), [GitHub](https://github.com/smkalami/ypea-studio), DOI [10.5281/zenodo.25031349](https://doi.org/10.5281/zenodo.25031349) |
| Documentation for Python and MATLAB | [smkalami.github.io/ypea-docs](https://smkalami.github.io/ypea-docs/) |

Each DOI covers all versions of its project.

## MATLAB and Python

Indices are 1 based in MATLAB and 0 based in Python, and each language uses its own random
numbers, so the same seed gives different runs.

## Author

YPEA was created and is maintained by Mostapha Kalami Heris
([ORCID](https://orcid.org/0000-0002-2425-3796), [Yarpiz](https://yarpiz.com)).
Follow him on [GitHub](https://github.com/smkalami), [LinkedIn](https://linkedin.com/in/smkalami), [X](https://x.com/smkalami).

## Citing

If YPEA helps your research, please cite it:

Mostapha Kalami Heris, YPEA: Yarpiz Evolutionary Algorithms for MATLAB, version 2.2.0, 2026. https://doi.org/10.5281/zenodo.24840979

[Citing](https://smkalami.github.io/ypea-docs/citing/) also gives the citation of the Python
library and of version 1.1.

## License

[MIT](LICENSE)

MATLAB is a registered trademark of The MathWorks, Inc.
