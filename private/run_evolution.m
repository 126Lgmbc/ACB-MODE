function [front, initialPopulation, initialization, splitStats, trace, selectionStats, auxiliary, hybridTrace] = ...
        run_evolution(problem, options, splitEnabled)
%RUN_EVOLUTION Run the generation loop with the selected constraint-handling policy.
sizeP = options.Population;
iterations = options.Generations;
timer = tic;
[population, initialization] = construct_initial(problem,sizeP,options.Initialization,options.ProgressiveSeeding);
initialization.seconds = toc(timer);
initialization.method = options.Initialization;
initialization.feasible_count = nnz([population.violation] == 0);
initialization.unique_count = numel(unique({population.key}));
initialPopulation = population;
feasibleObj = objective_values(population([population.violation] == 0));
initialization.mean_feasible = mean(feasibleObj,1);
initialization.min_feasible = min(feasibleObj,[],1);
fprintf('Initial %s: %d/%d feasible, %d distinct, %.3f seconds\n',options.Initialization, ...
    initialization.feasible_count,sizeP,initialization.unique_count,initialization.seconds);
splitStats = zeros(1,3);
adaptive = strcmp(options.ConstraintHandling,'adaptive');
hybrid = strcmp(options.ConstraintHandling,'hybrid');
useArchive = adaptive || options.ArchiveEvaluation;
trace = zeros(0,13);
hybridTrace = zeros(0,9);
auxiliary = population([]);
hybridSeconds = 0;
stale = 0;
archive = population([]);
state = [];
trialVectors = 0;
if useArchive
    trace = zeros(iterations,13);
    archive = pareto_front(population([population.violation] == 0));
end
if adaptive
    modeStream = RandStream('mt19937ar','Seed',mod(double(options.Seed)+104729,2^32));
end
for generation = 1:iterations
    violation = [population.violation];
    feasible = violation == 0;
    neighborhood = parent_neighborhood(population,feasible);
    vmax = max(violation);
    if vmax == 0
        vmax = 1;
    end
    factor = options.F0 + 0.01 * rand;
    cr = min(1, options.Cr0 + 0.01 * rand);
    offspring = population;
    repaired = population([]);
    repairSlots = [];
    refinedSlots = [];
    generated = 0;
    for i = 1:sizeP
        if violation(i) / vmax <= 0.5
            offspring(i) = de_trial(problem,population,i,neighborhood(i,:),factor,cr);
            generated = generated+1;
            if splitEnabled && offspring(i).violation > 0
                splitStats(1) = splitStats(1) + 1;
                repair = split_move(problem,offspring(i),true);
                if ~isempty(repair)
                    order = cdp_order(repair);
                    repaired(end+1) = repair(order(1)); %#ok<AGROW>
                    repairSlots(end+1) = i; %#ok<AGROW>
                end
            end
        end
    end
    if useArchive
        rawFeasible = offspring([offspring.violation] == 0);
    end
    probe = hybrid && mod(generation,5) == 0;
    if probe
        rawInfeasible = offspring([offspring.violation] > 0);
    end
    if nnz(feasible)/sizeP > 0.9 || rand < 1 - (generation-1)/iterations
        n = numel(problem.customers);
        if n > 10
            amount = floor(0.2 * rand * n);
        else
            amount = n;
        end
        refinedParents = population;
        for i = 1:sizeP
            offspring(i) = local_search(problem,offspring(i),amount);
            refinedParents(i) = local_search(problem,population(i),amount);
        end
        offspring = [offspring refinedParents];
        refinedSlots = 1:sizeP;
    end
    trials = [offspring repaired];
    if adaptive
        parentPhi = arrayfun(@(solution) constraint_state(problem,solution),population);
        trialPhi = arrayfun(@(solution) constraint_state(problem,solution),trials);
        slots = [1:sizeP refinedSlots repairSlots];
        [winner, state, stats] = adaptive_constraint_selection(objective_values(population),parentPhi, ...
            objective_values(trials),trialPhi,slots,generation-1,iterations,state,rand(modeStream,numel(slots),1));
        pool = [population trials];
        population = pool(winner);
    else
        population = environmental_selection(population,trials,neighborhood,sizeP);
    end
    trialVectors = trialVectors + generated;
    if useArchive
        found = [rawFeasible trials([trials.violation] == 0)];
        if ~isempty(found)
            archive = pareto_front([archive found]);
        end
        if ~adaptive
            stats = [generation-1 mean(feasible) NaN NaN NaN 0 0 0 0 0 mean([population.violation] == 0)];
        end
        trace(generation,:) = [stats numel(archive) generated];
    end
    if probe
        probeTimer = tic;
        candidates = [rawInfeasible trials([trials.violation] > 0)];
        guide = pareto_front([population([population.violation] == 0) auxiliary]);
        [explored, stale, row] = hybrid_acb(problem,guide,candidates,zeros(1,numel(candidates)), ...
            stale,generation/iterations,4);
        isNew = ~ismember(objective_values(explored),objective_values(guide),'rows');
        auxiliary = pareto_front([auxiliary explored(isNew)]);
        hybridTrace(end+1,:) = [0 generation row]; %#ok<AGROW>
        hybridSeconds = hybridSeconds + toc(probeTimer);
    end
    if ~isempty(repaired)
        splitStats(2) = splitStats(2) + numel(repaired);
        splitStats(3) = splitStats(3) + nnz(ismember(unique({repaired.key}),{population.key}));
    end
    if mod(generation,10) == 0 || generation == iterations
        current = population([population.violation] == 0);
        best = [inf inf];
        if ~isempty(current)
            best = min(objective_values(current),[],1);
        end
        fprintf('gen %3d/%d  feasible %d/%d  min f1 %.2f  min f2 %.2f\n', ...
            generation,iterations,numel(current),sizeP,best(1),best(2));
    end
end
feasible = population([population.violation] == 0);
selectionStats = struct('method',options.ConstraintHandling,'feasible_archive',useArchive, ...
    'de_trial_vectors',trialVectors,'final_population_feasible',numel(feasible), ...
    'hybrid_evolution_seconds',hybridSeconds);
if adaptive
    selectionStats.objective_priority_comparisons = sum(trace(:,6));
    selectionStats.constraint_priority_comparisons = sum(trace(:,7));
    selectionStats.accepted_infeasible = sum(trace(:,9));
    selectionStats.feasible_to_infeasible = sum(trace(:,10));
    selectionStats.min_feasible_fraction = min(trace(:,11));
end
if useArchive
    feasible = archive;
end
if isempty(feasible)
    error('ACMODE:NoFeasibleFront','No feasible route plan found. Lowest violation: %.4f',min([population.violation]));
end
front = pareto_front(feasible);
end
