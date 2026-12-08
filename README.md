# ACB-MODE for Fixed-Group Crowdsourced Vehicle Routing

This MATLAB implementation solves a bi-objective vehicle routing problem with full-time and part-time drivers. It minimizes total travel distance (`f1`) and total driver payment (`f2`) subject to customer time windows, driver availability, vehicle capacity, and fleet limits. The solver uses fixed customer groups, multi-objective differential evolution, and route-level refinement.

在 MATLAB 中将当前文件夹设为仓库根目录，运行 `ACB_MODE_main`。运行结束后会显示配送路径图，并在 `results/` 中保存 f1、f2、帕累托解集和配送时刻表。复现下方 RC101 示例时，请显式传入 `'Seed',42` 和 `'ProgressiveSeeding','fill'`。

## Quick start

Open the repository root in MATLAB. The package was verified in MATLAB R2022b.

```matlab
% Default run: RC101, seed 43, population 50, 100 generations.
[result, routeFigure] = ACB_MODE_main;

% Short run to check the installation and route plotting.
check = ACB_MODE_main('rc101', 'Population', 8, 'Generations', 3, ...
    'RefinePasses', 0);
```

Use an instance name such as `'rc102'` to load a bundled file from `data/`. For a custom file, pass the path and specify `'Family','rc1'` or `'Family','rc2'` when its filename does not start with that family. The seven columns are ID, X, Y, demand, ready time, due time, and service time, in that order. Depot ID is `0`. Both driver groups must contain customers under the fixed grouping rule. The package includes the 16 RC instances from the Solomon benchmark in seven-column text format. [Solomon benchmark data](https://www.sintef.no/projectweb/top/vrptw/100-customers/)

## Model and search

- **Fixed customer groups.** A customer is assigned to the part-time group when its entire service time window lies within the part-time driver window. All other customers belong to the full-time group. The assignments stay fixed throughout the search. Full-time routes return to the depot. Part-time routes end at the last customer.
- **Default two-track search.** `guarded` combines a Clarke–Wright track using the Constraint Dominance Principle (CDP) with a three-stage track using fixed grouping, spatiotemporal clustering, and greedy route construction. The three-stage track uses expanded neighborhoods and a hybrid adaptive constraint-balancing mechanism by default.
- **Progressive seeding variants.** `original` uses the existing single clustering layout. `fill` keeps the first occurrence of each distinct initial route plan in its original position and fills duplicate positions from a multi-layout pool of feasible plans. `diverse` reselects the whole initial population from that pool using both objectives and differences between directed route arcs. `ProgressiveSeeding` applies only to the three-stage track.
- **Route refinement.** The solver applies local search and feasibility checks within each driver group. The expanded neighborhoods include split, relay, and route exchanges. The default payment objective sums route durations weighted by driver type. `PayMode='group-total'` applies an additional multiplier equal to the number of drivers in each group.

## Common options

| Option | Default | Values or purpose |
| --- | --- | --- |
| `Seed` | `43` | Random seed. Pass it explicitly to reproduce a run. |
| `Population` / `Generations` | `50` / `100` | Population size and number of generations. In `guarded` mode, each track uses these settings. |
| `Initialization` | `guarded` | `guarded` runs both tracks. `original` runs Clarke–Wright. `progressive` runs the three-stage track. |
| `ProgressiveSeeding` | `original` | `original`, `fill`, or `diverse` for the three-stage track. |
| `ConstraintHandling` | `auto` | `cdp`, `adaptive`, or `hybrid`. `auto` resolves to `cdp` for the original mode and `hybrid` for the progressive track. The reference track in `guarded` always uses CDP. |
| `Neighborhood` | `auto` | `existing`, `split`, `relay`, or `extended`. `auto` uses the existing neighborhood for the original mode and the extended one for the progressive track. |
| `RefinePasses` | `4` | Number of refinement passes. Use `0` for a quick run. |
| `Representative` | `min-f1` | Select a plotted solution using `min-f1`, `min-f2`, or `balanced`. Protected selection can favor a baseline-compatible point. |
| `ShowFigure` | `true` | Keep the route figure open. Set to `false` to save the files in batch mode. |
| `OutputDir` | `results/` | Override the default per-run subdirectory. |

To change the default seed in the source, edit `Seed` in `private/parse_options.m`. A `Seed` value passed to the entry point takes precedence.

## Reproduce the RC101 example

```matlab
result = ACB_MODE_main('rc101', 'ProgressiveSeeding', 'fill', 'Seed', 42);
disp([result.f1, result.f2]);
```

The run uses the two-track solver with a population of 50 and 100 generations per track. The figure shows one feasible schedule with **f1 = 1912.306430** and **f2 = 8422.134987**. Full-time routes use solid blue lines and circular customer markers. Part-time routes use dashed pink lines and square markers. The objectives shown in the figure belong to the same schedule. Different seeds and instances can favor different initializers.

![RC101 route map with solid blue full-time routes and dashed pink part-time routes](examples/rc101_seed42_fill.png)

## Output files

| File | Contents |
| --- | --- |
| `summary.json` | Run settings, objectives and violation of the plotted solution, and search statistics. |
| `pareto.csv` | Feasible nondominated solutions with route encodings and a flag for the plotted solution. |
| `schedule.csv` | Stops, arrival and service times, departure times, and accumulated load for the plotted solution. |
| `customer_groups.csv` | Fixed driver assignment for each customer. |
| `initial_population.csv` | Initial plans for the selected search track. The reference track is also exported as `original_initial_population.csv` in two-track runs. |
| `routes.png` / `routes.fig` | Route map and editable MATLAB figure. |

To redraw the selected plan from a previous run, pass the path to its `pareto.csv` through `'RouteFile'`.

## Repository layout

| Path | Purpose |
| --- | --- |
| `ACB_MODE_main.m` | Public MATLAB entry point, track orchestration, selection, and export. |
| `private/solve_track.m`, `private/run_evolution.m` | Search and refinement loop. |
| `private/construct_initial.m`, `private/progressive_initial_population.m`, `private/diverse_progressive_population.m` | Initial population construction. |
| `private/hybrid_acb.m`, `private/adaptive_constraint_selection.m` | Adaptive constraint balancing and selection. |
| `private/evaluate_plan.m`, `private/evaluate_route.m` | Objectives, route simulation, and constraint checks. |
| `private/local_search.m`, `private/split_move.m`, `private/relay_move.m` | Neighborhood operators. |
| `private/draw_vrpc_routes.m`, `private/export_results.m` | Route visualization and output. |
| `data/`, `examples/` | Benchmark instances and an example route figure. |

## References

This fixed-group implementation draws on the VRP-C model and ACMODE search in Hou et al. and the progressive initialization, constraint balancing, and route refinement ideas in Tang et al. The example above reports this implementation's own run.

- Hou et al. (2025). *Adaptive constrained multi-objective differential evolution algorithm for vehicle routing problem considering crowdsourcing delivery*. Applied Soft Computing, 169, 112517. [Publisher](https://www.sciencedirect.com/science/article/pii/S1568494624012912)
- Tang et al. (2026). *Adaptive Constraint-Balancing Multi-Objective Differential Evolution Algorithm for Vehicle Routing Problem Considering Crowdsourced Delivery*. Algorithms, 19(12), 1075. [Publisher](https://www.mdpi.com/1999-4893/19/12/1075)
