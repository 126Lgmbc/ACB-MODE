function [population, detail] = progressive_initial_population(problem, sizeP, variant)
%PROGRESSIVE_INITIAL_POPULATION Build the fixed-group three-stage population.
if nargin < 3
    variant = 'original';
end
[spatialGroups, timeLabels, clusterCounts, tau, distanceLimits] = progressive_clusters(problem,false);
[original, detail] = sample_single_layout(problem,sizeP,spatialGroups,timeLabels,clusterCounts,tau,distanceLimits);
if ~strcmp(variant,'original')
    % Both variants begin evolution at the same random-stream position.
    % Additional layouts and construction draws stay inside this scope.
    evolutionState = rng;
    restoreState = onCleanup(@() rng(evolutionState)); %#ok<NASGU>
    [population, extra] = diverse_progressive_population(problem,sizeP,original,strcmp(variant,'fill'));
    detail.attempts = detail.attempts + extra.attempts;
    detail.rejected_attempts = detail.rejected_attempts + extra.rejected_attempts;
    detail.diversification = extra;
else
    population = original;
end
if numel(population) ~= sizeP
    error('ACMODE:ProgressiveInitialization', ...
        'Progressive initialization built %d/%d feasible plans in %d attempts under these fleet limits.', ...
        numel(population),sizeP,detail.attempts);
end
detail.variant = variant;
end

function [population, detail] = sample_single_layout(problem,sizeP,spatialGroups,timeLabels,clusterCounts,tau,distanceLimits)
attempts = 0;
accepted = 0;
plans = cell(1,sizeP);
maxAttempts = 10*sizeP;
while accepted < sizeP && attempts < maxAttempts
    attempts = attempts + 1;
    groups = cell(1,2);
    complete = true;
    for kind = 1:2
        [groups{kind}, complete] = build_cluster_routes(problem,kind,spatialGroups{kind},timeLabels,false);
        if ~complete
            break
        end
    end
    if complete
        solution = evaluate_plan(problem,groups);
        assert(solution.violation == 0, 'Cluster construction emitted an infeasible plan.');
        accepted = accepted + 1;
        plans{accepted} = solution;
    end
end
population = [plans{1:accepted}];
detail = struct('attempts',attempts,'rejected_attempts',attempts-accepted, ...
    'cluster_counts',clusterCounts,'cluster_tau',tau,'cluster_distance_limits',distanceLimits);
end
