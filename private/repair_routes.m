function candidate = repair_routes(problem, solution, removed)
%REPAIR_ROUTES Reinsert removed customers under fleet, capacity and time-window limits.
candidate = solution;
amount = numel(removed);
kindOfRemoved = problem.kind(removed);
groups = solution.routes;
capacity = max(cellfun(@numel, groups)) + amount + 1;
delta = inf(amount,capacity);
pay = inf(amount,capacity);
proposal = cell(amount,capacity);
for kind = 1:2
    routes = groups{kind};
    routes = cellfun(@(route) route(~ismember(route,removed)), routes, 'UniformOutput',false);
    routes = routes(~cellfun(@isempty,routes));
    groups{kind} = routes;
    rows = find(kindOfRemoved == kind);
    for i = rows
        [delta(i,1),pay(i,1),proposal{i,1}] = best_insertion(problem,kind,[],removed(i),zeros(1,4));
    end
    for r = 1:numel(routes)
        base = evaluate_route(problem,kind,routes{r});
        for i = rows
            [delta(i,r+1), pay(i,r+1), proposal{i,r+1}] = ...
                best_insertion(problem,kind,routes{r},removed(i),base);
        end
    end
end

pending = true(1,amount);
for step = 1:amount
    valid = delta;
    for kind = 1:2
        if numel(groups{kind}) >= problem.limits(kind)
            valid(kindOfRemoved == kind,1) = inf;
        end
    end
    smallest = min(valid,[],2);
    if any(~isfinite(smallest(pending)))
        return
    end
    smallest(~pending) = -inf;
    [gain, row] = max(smallest);
    placements = find(valid(row,:) == gain);
    [~, choice] = min(pay(row,placements));
    slot = placements(choice);
    kind = kindOfRemoved(row);
    newRoute = proposal{row,slot};
    if slot == 1
        index = numel(groups{kind}) + 1;
    else
        index = slot - 1;
    end
    groups{kind}{index} = newRoute;
    pending(row) = false;
    base = evaluate_route(problem,kind,newRoute);
    % Only the changed route needs new trials for the remaining customers.
    for i = find(pending & kindOfRemoved == kind)
        [delta(i,index+1),pay(i,index+1),proposal{i,index+1}] = ...
            best_insertion(problem,kind,newRoute,removed(i),base);
    end
end
refined = evaluate_plan(problem, groups);
if ~dominates(solution, refined)
    candidate = refined;
end
end
