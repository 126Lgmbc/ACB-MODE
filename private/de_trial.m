function child = de_trial(problem, population, i, neighbors, factor, cr)
%DE_TRIAL Generate a DE offspring using neighborhood parents and a route move.
cut = floor(numel(neighbors)/2);
r3 = neighbors(randi(cut));
r2 = neighbors(cut + randi(numel(neighbors)-cut));
remaining = neighbors(~ismember(neighbors,[r2 r3]));
r1 = remaining(randi(numel(remaining)));
n = size(problem.data,1);
target = backward_map(population(i), n);
trial = backward_map(population(r1),n) + factor .* ...
    (backward_map(population(r2),n) - backward_map(population(r3),n));
changed = rand(1,n) < cr;
changed(problem.customers(randi(numel(problem.customers)))) = true;
target(changed) = trial(changed);
groups = decode_keys(problem,target);
child = evaluate_plan(problem, intra_route_move(groups));
end

function keys = backward_map(solution, n)
keys = zeros(1,n);
for kind = 1:2
    routes = solution.routes{kind};
    order = randperm(numel(routes));
    routes = routes(order);
    customers = [routes{:}];
    keys(customers) = sort(rand(1,numel(customers)));
end
end

function groups = intra_route_move(groups)
candidates = zeros(0,2);
for kind = 1:2
    eligible = find(cellfun(@numel, groups{kind}) >= 2);
    candidates = [candidates; repmat(kind,numel(eligible),1), eligible(:)]; %#ok<AGROW>
end
if isempty(candidates)
    return
end
choice = candidates(randi(size(candidates,1)),:);
route = groups{choice(1)}{choice(2)};
positions = sort(randperm(numel(route),2));
a = positions(1);
b = positions(2);
switch randi(3)
    case 1
        route(a:b) = route(b:-1:a);
    case 2
        route([a b]) = route([b a]);
    otherwise
        route(a:b) = [route(a+1:b) route(a)];
end
groups{choice(1)}{choice(2)} = route;
end
