function [front, stale, log] = hybrid_acb(problem, front, trials, pins, stale, progress, quota)
%HYBRID_ACB Screen near-feasible trials with adaptive epsilon and repair them.
% Larger patience widens the mild-violation band after stalled probes.
% All points added to the archive must pass the original hard constraints.
[~, uniqueRows] = unique({trials.key},'stable');
trials = trials(uniqueRows);
pins = pins(uniqueRows);
ready = [trials.violation] == 0;
direct = trials(ready);
infeasible = trials(~ready);
pins = pins(~ready);
severity = arrayfun(@(s) constraint_state(problem,s),infeasible);
cap = 0.12*(1-0.8*progress)*(1+0.5*min(1,stale/3));
epsilon = 0;
if ~isempty(severity)
    sorted = sort(severity);
    percentile = 0.35 + 0.35*min(1,stale/3);
    epsilon = min(cap,sorted(max(1,ceil(percentile*numel(sorted)))));
end
eligible = find(severity > 0 & severity <= epsilon);
attempts = 0;
repaired = trials([]);
if ~isempty(eligible)
    targets = objective_values(infeasible(eligible));
    weights = severity(eligible).';
    [~, distanceOrder] = sortrows([targets weights],[1 3 2]);
    [~, payOrder] = sortrows([targets weights],[2 3 1]);
    [~, feasibleOrder] = sort(weights,'ascend');
    ordered = unique(reshape([distanceOrder.'; payOrder.'; feasibleOrder.'],1,[]),'stable');
    for i = eligible(ordered(1:min(quota,numel(ordered))))
        attempts = attempts + 1;
        removed = critical_removals(problem,infeasible(i),pins(i));
        if ~isempty(removed)
            trial = repair_routes(problem,infeasible(i),removed);
            if trial.violation == 0
                repaired(end+1) = trial; %#ok<AGROW>
            end
        end
    end
end
existing = objective_values(front);
front = pareto_front([front direct repaired]);
points = objective_values(front);
novel = ~ismember(points,existing,'rows');
keptRepair = nnz(novel & ismember(points,objective_values(repaired),'rows'));
if any(novel)
    stale = 0;
else
    stale = stale+1;
end
log = [epsilon numel(infeasible) numel(eligible) attempts numel(repaired) keptRepair nnz(novel)];
end

function removed = critical_removals(problem, solution, pin)
% First clear excess routes, then remove stops from routes that violate a
% capacity or time constraint. The existing repair routine reinserts them.
removed = [];
budget = min(8,numel(problem.customers)-1);
for kind = 1:2
    group = solution.routes{kind};
    while numel(group) > problem.limits(kind)
        sizes = cellfun(@numel,group);
        sizes(cellfun(@(r) any(r == pin),group)) = inf;
        [shortest, index] = min(sizes);
        if shortest > budget-numel(removed)
            removed = [];
            return
        end
        removed = [removed group{index}]; %#ok<AGROW>
        group(index) = [];
    end
    for routeIndex = 1:numel(group)
        route = group{routeIndex};
        stats = evaluate_route(problem,kind,route);
        while stats(4) > problem.tol
            choices = find(route ~= pin);
            if isempty(choices) || numel(removed) >= budget
                removed = [];
                return
            end
            score = zeros(numel(choices),2);
            for i = 1:numel(choices)
                trial = route;
                trial(choices(i)) = [];
                metrics = evaluate_route(problem,kind,trial);
                score(i,:) = metrics([4 1]);
            end
            [~, order] = sortrows(score,[1 2]);
            index = choices(order(1));
            removed(end+1) = route(index); %#ok<AGROW>
            route(index) = [];
            stats = evaluate_route(problem,kind,route);
        end
    end
end
removed = sort(removed);
end
