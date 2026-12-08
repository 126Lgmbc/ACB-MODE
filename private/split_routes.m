function routes = split_routes(problem, kind, order)
routes = {};
route = [];
for customer = order
    next = [route customer];
    stats = evaluate_route(problem, kind, next);
    if ~isempty(route) && stats(4) > problem.tol
        routes{end+1} = route; %#ok<AGROW>
        route = customer;
    else
        route = next;
    end
end
if ~isempty(route)
    routes{end+1} = route;
end
end
