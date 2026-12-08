function front = refine_front(problem, baseline, baselineSelected, passes)
%REFINE_FRONT Refine a feasible front using spatiotemporal relatedness and cross-exchange.
front = baseline;
if passes == 0
    return
end
mismatch = spatiotemporal_mismatch(problem);
anchorObj = objective_values(baseline(baselineSelected));
for pass = 1:passes
    parents = crowding_select(front,min(8,numel(front)));
    guarded = front(all(objective_values(front) <= anchorObj,2));
    parents(end+1) = guarded(choose_solution(guarded,'min-f1'));
    [~, indices] = unique({parents.key},'stable');
    parents = parents(indices);
    found = cell(1,numel(parents));
    for i = 1:numel(parents)
        found{i} = refinement_neighbors(problem,parents(i),mismatch,pass);
    end
    front = pareto_front([front found{:}]);
end
end

function mismatch = spatiotemporal_mismatch(problem)
data = problem.data;
cluster = zeros(size(data,1),1);
for kind = 1:2
    group = problem.groups{kind};
    count = ceil(sum(data(group,4)) / problem.capacity(kind));
    cluster(group) = geographic_clusters(data(group,2:3),count);
end
ready = data(:,5);
due = data(:,6);
width = max(due-ready,(due-ready).');
overlap = max(0, min(due,due.') - max(ready,ready.'));
timeMismatch = 1 - overlap ./ max(problem.tol,width);
timeMismatch(width == 0 & ready == ready.') = 0;
distanceMismatch = problem.dist ./ max(problem.tol,max(problem.dist(:,2:end),[],2));
% Larger values indicate weaker affinity, including for different clusters.
mismatch = distanceMismatch + timeMismatch + (cluster ~= cluster.');
end

function neighbors = refinement_neighbors(problem, solution, mismatch, pass)
neighbors = solution([]);
routeIndex = zeros(1,size(problem.data,1));
position = routeIndex;
priority = routeIndex;
for kind = 1:2
    group = solution.routes{kind};
    for r = 1:numel(group)
        route = group{r};
        routeIndex(route) = r;
        position(route) = 1:numel(route);
        previous = [1 route(1:end-1)];
        next = [route(2:end) 1];
        from = sub2ind(size(mismatch),previous,route);
        to = sub2ind(size(mismatch),route,next);
        bypass = sub2ind(size(mismatch),previous,next);
        detour = problem.dist(from) + problem.dist(to) - problem.dist(bypass);
        related = mismatch(from) .* (previous ~= 1) + mismatch(to) .* (next ~= 1);
        if kind == 2
            detour(end) = problem.dist(from(end));
        end
        priority(route) = related + detour / problem.maxDistance;
    end
end
[~, order] = sort(priority(problem.customers),'descend');
ranked = problem.customers(order);
pivots = ranked(1 + mod((pass-1)*3 + (0:min(3,numel(ranked)-1)),numel(ranked)));
for pivot = pivots
    single = repair_routes(problem,solution,pivot);
    if single.violation == 0 && ~strcmp(single.key,solution.key)
        neighbors(end+1) = single; %#ok<AGROW>
    end
    swaps = cross_exchange(problem,solution,mismatch,routeIndex,position,pivot);
    neighbors = [neighbors swaps]; %#ok<AGROW>
end

pivot = pivots(1);
kind = problem.kind(pivot);
others = problem.groups{kind};
others(others == pivot) = [];
severity = priority(others) + mismatch(pivot,others) + 0.5 * (routeIndex(others) ~= routeIndex(pivot));
[~, order] = sort(severity,'descend');
counts = unique(min(numel(others)+1,[3 6 15]));
for amount = counts(counts > 1)
    removed = sort([pivot others(order(1:amount-1))]);
    repaired = repair_routes(problem,solution,removed);
    if repaired.violation == 0 && ~strcmp(repaired.key,solution.key)
        neighbors(end+1) = repaired; %#ok<AGROW>
    end
end
end

function neighbors = cross_exchange(problem, solution, mismatch, routeIndex, position, pivot)
neighbors = solution([]);
kind = problem.kind(pivot);
group = solution.routes{kind};
r = routeIndex(pivot);
a = position(pivot);
left = group{r};
others = problem.groups{kind};
others = others(routeIndex(others) ~= r);
[~, order] = sort(mismatch(pivot,others),'ascend');
for partner = others(order(1:min(6,numel(order))))
    s = routeIndex(partner);
    b = position(partner);
    right = group{s};
    for i = a:min(a+2,numel(left))
        for j = b:min(b+2,numel(right))
            newLeft = [left(1:a-1) right(b:j) left(i+1:end)];
            newRight = [right(1:b-1) left(a:i) right(j+1:end)];
            leftStats = evaluate_route(problem,kind,newLeft);
            rightStats = evaluate_route(problem,kind,newRight);
            if leftStats(4) > problem.tol || rightStats(4) > problem.tol
                continue
            end
            groups = solution.routes;
            groups{kind}([r s]) = {newLeft newRight};
            candidate = evaluate_plan(problem,groups);
            if candidate.violation == 0 && ~dominates(solution,candidate)
                neighbors(end+1) = candidate; %#ok<AGROW>
            end
        end
    end
end
end
