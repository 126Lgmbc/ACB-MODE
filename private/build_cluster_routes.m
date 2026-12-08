function [routes, complete] = build_cluster_routes(problem, kind, clusters, timeLabels, diversify)
%BUILD_CLUSTER_ROUTES Greedily build feasible routes within a cluster layout.
routes = {};
complete = false;
if diversify
    distanceWeight = 0.70 + 0.27*rand;
    openingUrgency = 0.20 + 0.50*rand;
    jitter = 0.005 + 0.025*rand;
else
    distanceWeight = 0.50 + 0.35*rand;
    openingUrgency = 0.35 + 0.40*rand;
    jitter = 0;
end
order = randperm(numel(clusters));
for cluster = order
    pending = clusters{cluster};
    pending = pending(randperm(numel(pending)));
    route = [];
    base = zeros(1,4);
    while ~isempty(pending)
        if isempty(route) && numel(routes) >= problem.limits(kind)
            return
        end
        [position, next, stats] = least_cost_cluster_insertion( ...
            problem,kind,pending,route,base,timeLabels,distanceWeight,openingUrgency,jitter);
        if isempty(position)
            if isempty(route)
                return
            end
            routes{end+1} = route; %#ok<AGROW>
            route = [];
            base = zeros(1,4);
        else
            route = next;
            base = stats;
            pending(position) = [];
        end
    end
    if ~isempty(route)
        routes{end+1} = route; %#ok<AGROW>
    end
end
complete = true;
end

function [index, best, bestStats] = least_cost_cluster_insertion( ...
        problem,kind,pending,route,base,timeLabels,distanceWeight,openingUrgency,jitter)
index = [];
best = [];
bestStats = [];
bestScore = inf;
horizon = max(1,problem.finish(kind)-problem.start(kind));
bias = zeros(size(pending));
if jitter > 0
    bias = jitter*rand(size(pending));
end
for i = 1:numel(pending)
    customer = pending(i);
    if base(3) + problem.data(customer,4) > problem.capacity(kind) + problem.tol
        continue
    end
    for p = 0:numel(route)
        trial = [route(1:p) customer route(p+1:end)];
        stats = evaluate_route(problem,kind,trial);
        if stats(4) > problem.tol
            continue
        end
        travel = stats(1)-base(1);
        wait = max(0,stats(2)-base(2)-travel-problem.data(customer,7)) / horizon;
        if isempty(route)
            timeCost = wait + openingUrgency * (problem.data(customer,6)-problem.start(kind)) / horizon;
        else
            adjacent = route(max(1,p):min(numel(route),p+1));
            timeCost = wait + 0.15 * mean(timeLabels(adjacent) ~= timeLabels(customer));
        end
        score = distanceWeight * travel/(2*problem.maxDistance) + (1-distanceWeight)*timeCost;
        score = score + bias(i);
        if score < bestScore
            index = i;
            best = trial;
            bestStats = stats;
            bestScore = score;
        end
    end
end
end
