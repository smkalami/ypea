# Migrating from version 1.1 to 2.0

Version 2.0 is a redesign of the toolbox. The `ypea_*` functions and classes of version 1.1 are
gone, and their work is done by classes in the `ypea` namespace. This page maps every function
and setting of version 1.1 to its replacement, with code before and after.

Version 2.0 also fixes the known defects of version 1.1 and follows the published version of
each algorithm, so some defaults differ and results are not the same run for run. The
[changes from the original toolbox](https://smkalami.github.io/ypea-docs/changes/) lists every
behavior change. That page is written for the Python library, which has the same algorithms,
settings and defaults as version 2.0, except that indices are 0 based there.

To keep using version 1.1, get it from
[release v1.1](https://github.com/smkalami/ypea/releases/tag/v1.1). The two versions have
different add-on identifiers and no names in common, so both can be installed at the same time.

## A complete example

Version 1.1:

```matlab
problem = ypea_problem();
problem.type = 'min';
problem.vars = ypea_var('x', 'real', 'size', 20, 'lower_bound', -10, 'upper_bound', 10);
sphere = ypea_test_function('sphere');
problem.obj_func = @(sol) sphere(sol.x);
problem.max_nfe = 10000;

pso = ypea_pso();
pso.max_iter = 100;
pso.pop_size = 100;
pso.w = 0.5;
pso.wdamp = 1;
pso.c1 = 1;
pso.c2 = 2;

best_sol = pso.solve(problem);
disp(best_sol.solution.x)
disp(best_sol.obj_value)
pso.semilogy('nfe');
```

Version 2.0:

```matlab
problem = ypea.Problem( ...
    vars=ypea.Real("x", shape=20, lb=-10, ub=10), ...
    objective=@(sol) ypea.benchmarks.sphere(sol.x), ...
    sense="min");

pso = ypea.PSO(max_nfe=10000, max_iter=100, pop_size=100, ...
    w=0.5, w_damp=1, c1=1, c2=2, w_final=[], max_velocity=[]);

result = pso.solve(problem, seed=1);
disp(result.best.solution.x)
disp(result.best.obj_value)
ypea.plot.convergence(result, x="nfe", log=true);
```

The main differences:

- Settings are given as `name=value` arguments when the problem or algorithm is made.
  Algorithm settings can still be changed later as properties, for example `pso.w = 0.5`.
- The evaluation budget (`max_nfe`) and the goal (`target`) belong to the algorithm, not the
  problem.
- `solve` returns a result object. The best solution is `result.best`, with the same fields
  `solution`, `obj_value` and `position` as before.
- `seed=` makes a run repeatable. Version 1.1 used MATLAB's global random numbers.
- `w_final=[]` and `max_velocity=[]` turn off two PSO features that version 2.0 adds and uses by
  default. Without them, the run uses `w` and `w_damp` exactly as given.

## Problems

| Version 1.1 | Version 2.0 |
|---|---|
| `problem = ypea_problem()` | `problem = ypea.Problem(vars=..., objective=...)` |
| `problem.type = 'min'` (or `'minimize'`, `'minimization'`) | `sense="min"` (the default) |
| `problem.type = 'max'` (or `'maximize'`, `'maximization'`) | `sense="max"` |
| `problem.vars = ...` | `vars=...`: one variable, or several in braces, `{ypea.Real(...), ypea.Integer(...)}` |
| `problem.obj_func = @(sol) ...` | `objective=@(sol) ...` |
| `problem.goal = value` | `target=value`, a setting of the algorithm |
| `problem.max_nfe = n` | `max_nfe=n`, a setting of the algorithm. It is never exceeded. |
| `problem.var_count` | `problem.code_size` |
| `problem.var_size` | `[1 problem.code_size]` |
| `problem.decode(xhat)` | `problem.decode_one(x)` for one code row, `problem.decode(X)` for several rows |
| `problem.eval(sol)`, `problem.decode_and_eval(xhat)` | `[f, violation] = problem.evaluate(sol)` |
| `problem.rand_sol()`, `problem.rand_sol_eval()` | `problem.random_codes(n, rng)` with a `ypea.Rng` |
| `is_minimization`, `is_maximization`, `is_better`, `sort_direction`, `find_best`, `find_worst`, `worst_value` | No replacement: algorithms compare solutions themselves. `problem.sense` gives the direction. |

Version 1.1 had no constraints: the objective added a penalty itself. In version 2.0 the objective
may return the constraints, `[f, g] = objective(sol)` with each `g <= 0` when satisfied, or
`[f, g, h]` with equality constraints `h = 0`. YPEA then applies Deb's feasibility rules, or a
penalty with `constraints="penalty"`. See
[Objectives and constraints](https://smkalami.github.io/ypea-docs/guide/objectives/).

## Decision variables

`ypea_var(name, type, ...)` becomes one class per type. The type files of version 1.1 become classes:

| Version 1.1 | Version 2.0 |
|---|---|
| `ypea_define_var_type_real` | `ypea.Real` |
| `ypea_define_var_type_integer` | `ypea.Integer` |
| `ypea_define_var_type_binary` | `ypea.Binary` |
| `ypea_define_var_type_permutation` | `ypea.Permutation` |
| `ypea_define_var_type_selection` | `ypea.Selection` |
| `ypea_define_var_type_binary_selection` | `ypea.BinarySelection` |
| `ypea_define_var_type_partition` | `ypea.Partition` |
| `ypea_define_var_type_binary_partition` | `ypea.BinaryPartition` |
| `ypea_define_var_type_fixed_sum` | `ypea.FixedSum` |
| `ypea_define_var_type_fixed_row_sum` | `ypea.FixedSum` with `dim=2` |
| `ypea_define_var_type_fixed_column_sum` | `ypea.FixedSum` with `dim=1` |

Version 1.1 accepted `'lb'` and `'ub'` as short forms of `'lower_bound'` and `'upper_bound'`.
Version 2.0 uses `lb=` and `ub=` only. The calls map like this:

| Version 1.1 | Version 2.0 |
|---|---|
| `ypea_var('x', 'real', 'size', 20, 'lower_bound', -10, 'upper_bound', 10)` | `ypea.Real("x", shape=20, lb=-10, ub=10)` |
| `ypea_var('X', 'real', 'size', [3 5], 'lb', -3, 'ub', 8)` | `ypea.Real("X", shape=[3 5], lb=-3, ub=8)` |
| `ypea_var('z', 'real', 'lb', [-1 3 -10], 'ub', [1 5 2])` | `ypea.Real("z", lb=[-1 3 -10], ub=[1 5 2])` |
| `ypea_var('m', 'integer', 'size', 8, 'lb', -3, 'ub', 6)` | `ypea.Integer("m", shape=8, lb=-3, ub=6)` |
| `ypea_var('b', 'binary', 'size', [3 6])` | `ypea.Binary("b", shape=[3 6])` |
| `ypea_var('tour', 'permutation', 'size', 8)` | `ypea.Permutation("tour", 8)` |
| `ypea_var('p', 'permutation', 'size', [3 8])` | `ypea.Permutation("p", 8, count=3)` |
| `ypea_var('a', 'selection', 'size', 10, 'selection_count', 4)` | `ypea.Selection("a", 10, 4)` |
| `ypea_var('c', 'selection', 'size', [3 10], 'selection_count', 4)` | `ypea.Selection("c", 10, 4, count=3)` |
| `ypea_var('b', 'binary_selection', 'size', 10, 'selection_count', 4)` | `ypea.BinarySelection("b", 10, 4)` |
| `ypea_var('a', 'partition', 'size', 10, 'partition_count', 3)` | `ypea.Partition("a", 10, 3)` |
| `ypea_var('b', 'binary_partition', 'size', 10, 'partition_count', 3)` | `ypea.BinaryPartition("b", 10, 3)` |
| `ypea_var('w', 'fixed_sum', 'size', 5, 'target', 1)` | `ypea.FixedSum("w", 5, target=1)` |
| `ypea_var('A', 'fixed_row_sum', 'size', [3 4], 'target', 10)` | `ypea.FixedSum("A", [3 4], target=10, dim=2)` |
| `ypea_var('A', 'fixed_column_sum', 'size', [3 4], 'target', 10)` | `ypea.FixedSum("A", [3 4], target=10, dim=1)` |

The short type names of version 1.1, such as `'int'`, `'bin'` and `'perm'`, map the same way.
Several variables go in braces: `vars={ypea.Real("x", shape=3, lb=-2, ub=2), ypea.Integer("m", lb=0, ub=10)}`.
Each one becomes a field of the solution, `sol.x` and `sol.m`, as before.

Values changed in a few places:

- A partition is now a 1 x k cell array (a row). In version 1.1 it was a k x 1 cell array.
- An integer code of exactly 1 now decodes to `ub`. In version 1.1 it gave `ub + 1`.
- A fixed sum whose codes are all zero now shares the target equally. In version 1.1 it gave NaN.
- `FixedSum` has a target of 1 by default. In version 1.1 the default was 0.

Permutations, selections and partitions are still 1 based.

## Algorithms

Each algorithm class has the short name of version 1.1 without the prefix. Version 2.0 adds 19
more algorithms (see [all algorithms](https://smkalami.github.io/ypea-docs/algorithms/)).

| Version 1.1 | Version 2.0 |
|---|---|
| `ypea_abc()` | `ypea.ABC()` |
| `ypea_acor()` | `ypea.ACOR()` |
| `ypea_ba()` | `ypea.BA()` |
| `ypea_bbo()` | `ypea.BBO()` |
| `ypea_ca()` | `ypea.CA()` |
| `ypea_cmaes()` | `ypea.CMAES()` |
| `ypea_de()`, `ypea_de('DE/best/2/bin')` | `ypea.DE()`, `ypea.DE("DE/best/2/bin")` |
| `ypea_fa()` | `ypea.FA()` |
| `ypea_ga()` | `ypea.GA()` |
| `ypea_hs()` | `ypea.HS()` |
| `ypea_ica()` | `ypea.ICA()` |
| `ypea_iwo()` | `ypea.IWO()` |
| `ypea_pso()` | `ypea.PSO()` |
| `ypea_sa()` | `ypea.SA()` |
| `ypea_tlbo()` | `ypea.TLBO()` |
| `ypea_algorithm` (the base class) | `ypea.Algorithm` |

```matlab
ga = ypea_ga();
ga.max_iter = 200;
ga.pop_size = 50;
ga.mutation_rate = 0.05;
best_sol = ga.solve(problem);
```

```matlab
ga = ypea.GA(max_iter=200, pop_size=50, mutation_rate=0.05);
result = ga.solve(problem);
```

### Settings for every algorithm

| Version 1.1 | Version 2.0 |
|---|---|
| `max_iter` (default 100, always applied) | `max_iter` (default empty). The run stops at the first limit reached among `max_iter`, `max_nfe`, `max_time` and `target`. Only when none is set does `max_iter` default to 100. |
| `pop_size` | `pop_size` |
| `display` (default `true`) | `display` (default `false`), or `callbacks={ypea.callbacks.Print()}` in `solve` |
| `problem.goal`, `problem.max_nfe` | `target`, `max_nfe` |
| | New: `max_time`, `x0` (starting solutions) and `local_search` (memetic runs) |

### Settings with a new name

| Algorithm | Version 1.1 | Version 2.0 |
|---|---|---|
| BA | `type` (`'standard'` or `'probabilistic'`, or `'std'` and `'prob'`) | `variant`, with `"standard"` or `"probabilistic"` only |
| BBO | `mutation_prob` | `mutation_rate` |
| CMA-ES | `lambda` (another name for `pop_size`) | `pop_size` |
| DE | `ypea_de('DE/best/2/bin')`, `type` | `ypea.DE("DE/best/2/bin")`, or `strategy="DE/best/2/bin"` |
| DE | `crossover_method` `'e'`, `'ex'` or `'exponential'` | `crossover_method="exp"` |
| GA | `selection = 'roulettewheel'` (or `'rw'`, `'rws'`) | `selection="roulette"` |
| GA | `selection = 'rand'` | `selection="random"` |
| IWO | `max_pop_size` (another name for `pop_size`) | `pop_size` |
| IWO | `step_size_damp` (multiplied the step size every iteration) | `final_step_size` and `modulation_index`: the step size falls from `step_size` to `final_step_size` over the run |
| PSO | `wdamp` | `w_damp` |

Old names give an error, so a typo or an old name never passes unnoticed. All other settings of
version 1.1 keep their names. `pso.use_constriction_coeffs(phi1, phi2)` still sets the
constriction coefficients of PSO. The property `hms` of HS is still another name for `pop_size`.
The values that version 1.1 computed from other settings, such as the site and bee counts of BA
and `colony_count` of ICA, can still be read as properties. Only `emp` of ICA is gone.

### Defaults that changed

Each default of version 2.0 is the value of the algorithm's paper or the standard literature, or
a value confirmed by benchmark tests. To get the behavior of version 1.1, set the old value.
Where version 1.1 had no setting, the value in parentheses gives its behavior.

| Algorithm | Setting | Version 1.1 | Version 2.0 |
|---|---|---|---|
| ABC | `onlooker_count` | 100 | empty, which means `pop_size` |
| ABC | `trial_limit` | round(0.6 * d * `pop_size`), no setting | empty, which means `onlooker_count` * d (d is the number of codes) |
| BA | `neighborhood` | one component per bee, no setting (`"component"`) | `"patch"` |
| BBO | `alpha` | 0.9 | 1 |
| CA | `influence_type`, `beta` | 3, 1 | 4, 0.2 |
| CA | `survival` | offspring only, no setting (`"offspring"`) | `"best"` |
| CMA-ES | `pop_size` | 100 | empty, which means 4 + floor(3 ln n) |
| DE | `crossover_prob` | 0.2 | 0.9 |
| DE | `beta_min`, `beta_max` | 0.2, 0.9 | 0.5, 0.5 |
| GA | `crossover_inflation` | 0.1 | 0.5 |
| HS | `par` | 0.1 | 0.35 |
| ICA | `empire_count`, `assimilation_coeff`, `zeta` | 5, 1.5, 0.2 | 10, 2, 0.1 |
| ICA | `competition` | roulette, no setting (`"roulette"`) | `"paper"` |
| PSO | `w` | 1 | 0.9 |
| PSO | `w_final`, `max_velocity` | none | 0.4, 0.15 |

Version 2.0 has new settings in several algorithms, for example `trial_limit` and `fitness` in
ABC and `tournament_size` in GA. `help ypea.GA` (or any other class) lists the settings of an
algorithm with their defaults.

### Results

`solve` returned the best solution, and the algorithm object kept the rest of the run. Now
`solve` returns a `ypea.Result` with everything, and the algorithm object holds only settings.

| Version 1.1 | Version 2.0 |
|---|---|
| `best_sol = alg.solve(problem)`, or `alg.best_sol` | `result = alg.solve(problem)`, then `result.best` |
| `best_sol.solution`, `best_sol.obj_value`, `best_sol.position` | `result.best.solution`, `result.best.obj_value`, `result.best.position` |
| `alg.best_obj_value` | `result.best.obj_value` |
| `alg.nfe` | `result.nfe` |
| `alg.iter` | `result.iterations` |
| `alg.run_time` | `result.run_time` |
| `alg.avg_eval_time` | `result.run_time / result.nfe` |
| `alg.nfe_history` | `result.history.nfe` |
| `alg.best_obj_value_history` | `result.history.best_obj_value` |
| `alg.full_name`, `alg.name`, `alg.short_name` | `result.algorithm` (the short name) |
| `alg.problem`, `alg.pop`, `alg.params`, `alg.eff_problem`, `alg.default_problem`, `alg.empty_individual`, `alg.must_stop` | During a run, callbacks can read `problem` and `pop` of the algorithm. `result.params` holds the settings. The rest is internal. |

The histories of version 2.0 start with iteration 0, the initial population, so they have one
entry more than the iterations. `result.history.trace_nfe` and `result.history.trace_obj_value`
also record every improvement exactly.

### Plots

| Version 1.1 | Version 2.0 |
|---|---|
| `alg.plot()` or `alg.plot('iter')` | `ypea.plot.convergence(result, x="iter", log=false)` |
| `alg.plot('nfe')` | `ypea.plot.convergence(result, log=false)` |
| `alg.semilogy()`, `alg.plotlog()` | `ypea.plot.convergence(result, x="iter", log=true)` |
| `alg.semilogy('nfe')`, `alg.plotlog('nfe')` | `ypea.plot.convergence(result, log=true)` |

`ypea.plot.convergence` also draws several results in one plot: `ypea.plot.convergence(result1, result2)`.
By default it uses a log scale when all values are positive.

### Events and stopping a run

The event methods of version 1.1 become callbacks: an object of a subclass of
`ypea.callbacks.Callback`, passed to `solve`.

| Version 1.1 | Version 2.0 |
|---|---|
| `alg.on_start(handler)` | `on_start(obj, alg)` |
| `alg.on_iteration_start(handler)` | No replacement: use `on_iteration` of the previous iteration, or `on_start` |
| `alg.on_iteration_end(handler)` | `on_iteration(obj, alg)`, called after every iteration |
| `alg.on_end(handler)` | `on_end(obj, alg, result)` |
| `alg.stop()` | Return `true` from `on_iteration` |

```matlab
classdef StopAtTen < ypea.callbacks.Callback
    methods
        function stop = on_iteration(obj, alg)
            fprintf("iteration %d, best %g\n", alg.iter, alg.best.obj_value);
            stop = alg.iter >= 10;
        end
    end
end
```

```matlab
result = ypea.GA(max_nfe=20000).solve(problem, callbacks={StopAtTen()});
```

## Benchmark functions

| Version 1.1 | Version 2.0 |
|---|---|
| `f = ypea_test_function('sphere')` | `f = @ypea.benchmarks.sphere` |
| `ypea_test_function('ackley')` | `@ypea.benchmarks.ackley` |
| `ypea_test_function('rosenbrock')` | `@ypea.benchmarks.rosenbrock` |
| `ypea_test_function('rastrigin')` | `@ypea.benchmarks.rastrigin` |

Version 2.0 has 26 classic functions, the CEC 2017 and CEC 2022 suites, and the ZDT, DTLZ
and WFG problems. `ypea.benchmarks.problem("rastrigin", 10)` builds a whole problem in one line.
See [Benchmarks](https://smkalami.github.io/ypea-docs/guide/benchmarks/).

## Helper functions

Version 1.1 had helper functions that the algorithms used inside. Most have no public
replacement in version 2.0, because the classes do this work themselves.

| Version 1.1 | Version 2.0 |
|---|---|
| `ypea_decode_solution(vars, xhat)` | `problem.decode_one(x)` |
| `ypea_generate_sample(var)`, `var.generate_sample()` | `var.sample()` |
| `ypea_generate_sample_code(var)`, `var.generate_sample_code()` | `rand(1, var.code_size)` |
| `ypea_get_total_code_length(vars)` | `problem.code_size` |
| `ypea_get_var_code_size(var)` | `var.code_size` (a number) |
| `var.decode(xhat)` | `var.decode(x)`, with one row of codes per solution |
| `ypea_get_var_type(name)`, `ypea_get_defined_var_types()` | The variable classes. To add a type, write a subclass of `ypea.Variable`. |
| `ypea_clip(x, lb, ub)` | `min(max(x, lb), ub)` |
| `ypea_uniform_rand(lb, ub)` | `lb + (ub - lb) .* rand(size(lb + ub))` |
| `ypea_is_in_range`, `ypea_normalize_probs`, `ypea_rand_sample`, `ypea_roulette_wheel_selection`, `ypea_simplify_string`, `ypea_path` | No replacement (internal) |
| `ypea_version()` | The Add-On Manager shows the version of the installed toolbox. |

## Documentation files

Version 1.1 had its help pages as MATLAB scripts (`doc_ypea.m`, `doc_ypea_problem.m`,
`doc_ypea_var.m`, `doc_ypea_algorithms.m`, `doc_ypea_abc.m`, `doc_ypea_acor.m`,
`doc_ypea_ba.m`, `doc_ypea_bbo.m`, `doc_ypea_ca.m`, `doc_ypea_cmaes.m`, `doc_ypea_de.m`,
`doc_ypea_fa.m`, `doc_ypea_ga.m`, `doc_ypea_hs.m`, `doc_ypea_ica.m`, `doc_ypea_iwo.m`,
`doc_ypea_pso.m`, `doc_ypea_sa.m`, `doc_ypea_tlbo.m`, `publish_all.m`, `doc_publish_all.m` and
`plot_tsp_results.m`) and a `Contents.m`. Version 2.0
replaces them with the [online documentation](https://smkalami.github.io/ypea-docs/), where every
example has real output, and with help text in every class: type `help ypea.Problem` or
`help ypea.PSO`. The TSP example of version 1.1 is now `ypea.problems.circle_tsp`, and
`ypea.problems.plot_tour` draws a tour.
