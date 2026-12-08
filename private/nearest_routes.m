function routes = nearest_routes(problem, group, customer, excluded)
remaining = setdiff(1:numel(group),excluded);
distances = cellfun(@(r) min(problem.dist(customer,r)),group(remaining));
[~, order] = sort(distances,'ascend');
routes = remaining(order(1:min(2,numel(order))));
end
