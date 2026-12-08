function [stats, stops] = evaluate_route(problem, kind, route)
%EVALUATE_ROUTE Simulate one open or closed route and check its constraints.
% Stats are [distance, duration, load, violation]. The optional stop matrix
% has [node index, arrival, service start, departure, delivered load].
stats = zeros(1,4);
stops = zeros(0,5);
if isempty(route)
    return
end
started = depot_departure(problem, kind, route(1));
time = started;
distance = 0;
load = 0;
late = 0;
previous = 1;
if nargout > 1
    stops = zeros(1 + numel(route) + (kind == 1),5);
    stops(1,:) = [1 started started started 0];
end
for i = 1:numel(route)
    customer = route(i);
    leg = problem.dist(previous, customer);
    distance = distance + leg;
    arrival = time + leg;
    service = max(max(arrival, problem.data(customer,5)), problem.start(kind));
    time = service + problem.data(customer,7);
    late = late + max(0, service - problem.data(customer,6));
    load = load + problem.data(customer,4);
    previous = customer;
    if nargout > 1
        stops(i+1,:) = [customer arrival service time load];
    end
end
if kind == 1
    leg = problem.dist(previous, 1);
    time = time + leg;
    distance = distance + leg;
    if nargout > 1
        stops(end,:) = [1 time time time load];
    end
end
stats = [distance time-started load late + max(0, load - problem.capacity(kind)) + ...
    max(0, time - problem.finish(kind))];
end

function start = depot_departure(problem, kind, first)
start = problem.start(1);
if kind == 2
    start = max(start, problem.start(2) - problem.dist(1,first));
end
end
