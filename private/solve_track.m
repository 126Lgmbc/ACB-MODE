function track = solve_track(problem, options, method, neighborhood)
%SOLVE_TRACK Run one search track and its sequence of refinement stages.
rng(options.Seed,'twister');
options.Initialization = method;
splitEnabled = any(strcmp(neighborhood,{'split','extended'}));
relayEnabled = any(strcmp(neighborhood,{'relay','extended'}));
timer = tic;
[before, initialPopulation, initialization, splitStats, trace, selectionStats, auxiliary, hybridTrace] = ...
    run_evolution(problem,options,splitEnabled);
evolutionSeconds = toc(timer);
beforeSelected = choose_solution(before,options.Representative);
timer = tic;
refined = refine_front(problem,before,beforeSelected,options.RefinePasses);
beforeRelay = refined;
splitTrials = 0;
relayTrials = 0;
splitRetained = 0;
relayRetained = 0;
if splitEnabled && options.RefinePasses > 0
    [beforeRelay, splitTrials, splitRetained] = expand_front(problem,refined,'split',options.RefinePasses);
end
front = beforeRelay;
if relayEnabled && options.RefinePasses > 0
    [front, relayTrials, relayRetained] = expand_front(problem,beforeRelay,'relay',options.RefinePasses);
end
refinementSeconds = toc(timer);
[protectedSelected, ~] = protected_selection(front,before,beforeSelected,options.Representative);
[beforeRelaySelected, ~] = protected_selection(beforeRelay,before,beforeSelected,options.Representative);
protected = front;
hybridSeconds = selectionStats.hybrid_evolution_seconds;
if strcmp(options.ConstraintHandling,'hybrid')
    timer = tic;
    front = pareto_front([front auxiliary]);
    passes = 2*options.RefinePasses;
    [front, postTrace] = refine_hybrid_front(problem,front,passes);
    hybridTrace = [hybridTrace; postTrace];
    hybridSeconds = hybridSeconds + toc(timer);
end
[selected, protectedCoverage] = protected_selection(front,protected,protectedSelected,options.Representative);
statistics = struct('initialization',initialization, 'neighborhood',neighborhood, ...
    'evolution_seconds',evolutionSeconds, 'refinement_seconds',refinementSeconds, ...
    'split_repair_calls',splitStats(1), 'split_repair_offered',splitStats(2), ...
    'split_repair_survived',splitStats(3), 'split_post_feasible',splitTrials, ...
    'split_post_retained',splitRetained,'relay_post_feasible',relayTrials, ...
    'relay_post_retained',relayRetained, 'selection',selectionStats);
if strcmp(options.ConstraintHandling,'hybrid')
    statistics.hybrid = struct('seconds',hybridSeconds,'cdp_covered',protectedCoverage, ...
        'cdp_selected',protected(protectedSelected).obj, ...
        'cdp_size',numel(protected),'repair_attempts',sum(hybridTrace(:,6)), ...
        'repair_successes',sum(hybridTrace(:,7)),'kept_repaired',sum(hybridTrace(:,8)), ...
        'introduced_points',nnz(~ismember(objective_values(front),objective_values(protected),'rows')));
end
track = struct('front',front,'selected',selected,'beforeRefinement',before, ...
    'beforeSelected',beforeSelected,'beforeRelay',beforeRelay,'beforeRelaySelected',beforeRelaySelected, ...
    'initialPopulation',initialPopulation,'statistics',statistics,'trace',trace, ...
    'protected',protected,'protectedSelected',protectedSelected,'hybridTrace',hybridTrace);
end

function [front, feasibleCount, retainedCount] = expand_front(problem, front, operator, passes)
feasibleCount = 0;
retainedKeys = {};
for pass = 1:passes
    parents = crowding_select(front,min(8,numel(front)));
    batches = cell(1,numel(parents));
    for i = 1:numel(parents)
        if strcmp(operator,'split')
            [batches{i}, count] = split_move(problem,parents(i),false);
        else
            [batches{i}, count] = relay_move(problem,parents(i),pass);
        end
        feasibleCount = feasibleCount + count;
    end
    proposals = [batches{:}];
    if ~isempty(proposals)
        retainedKeys = union(retainedKeys,setdiff({proposals.key},{front.key}));
        front = pareto_front([front proposals]);
    end
end
retainedCount = nnz(ismember({front.key},retainedKeys));
end
