function [population, initialization] = construct_initial(problem, sizeP, method, progressiveSeeding)
%CONSTRUCT_INITIAL Select the initializer and construct the Clarke-Wright baseline population.
if nargin < 4
    progressiveSeeding = 'original';
end
if strcmp(method,'progressive')
    [population, initialization] = progressive_initial_population(problem,sizeP,progressiveSeeding);
else
    population = clarke_wright_population(problem,sizeP);
    initialization = struct('attempts',sizeP,'rejected_attempts',0);
end
end

function population = clarke_wright_population(problem, sizeP)
population = cell(1,sizeP);
for i = 1:sizeP
    groups = cell(1,2);
    for kind = 1:2
        customers = problem.groups{kind};
        priority = [problem.data(customers,5), rand(numel(customers),1)];
        [~, order] = sortrows(priority, [1 2]);
        routes = clarke_wright(problem, kind, split_routes(problem, kind, customers(order)));
        if i > 1
            routes = inter_route_move(problem, kind, routes);
        end
        groups{kind} = routes;
    end
    population{i} = evaluate_plan(problem, groups);
end
population = [population{:}];
end

function routes = clarke_wright(problem, kind, routes)
while numel(routes) > 1
    bestGain = problem.tol;
    bestPair = [];
    for i = 1:numel(routes)
        left = routes{i};
        for j = 1:numel(routes)
            if i == j
                continue
            end
            right = routes{j};
            gain = problem.dist(1,right(1)) - problem.dist(left(end),right(1));
            if kind == 1
                gain = gain + problem.dist(left(end),1);
            end
            if gain > bestGain
                combined = [left right];
                stats = evaluate_route(problem, kind, combined);
                if stats(4) <= problem.tol
                    bestGain = gain;
                    bestPair = [i j];
                end
            end
        end
    end
    if isempty(bestPair)
        break
    end
    combined = [routes{bestPair(1)} routes{bestPair(2)}];
    routes(bestPair) = [];
    routes{end+1} = combined;
end
end

function routes = inter_route_move(problem, kind, routes)
if numel(routes) < 2
    return
end
indices = randperm(numel(routes), 2);
left = routes{indices(1)};
right = routes{indices(2)};
a = randi(numel(left));
b = randi(numel(right));
switch randi(3)
    case 1
        changed = {[left(1:a-1) right(b:end)], [right(1:b-1) left(a:end)]};
    case 2
        [left(a), right(b)] = deal(right(b), left(a));
        changed = {left, right};
    otherwise
        changed = {left([1:a-1 a+1:end]), [right(1:b-1) left(a) right(b:end)]};
end
routes(indices) = [];
routes = [routes split_routes(problem,kind,changed{1}) split_routes(problem,kind,changed{2})];
end
