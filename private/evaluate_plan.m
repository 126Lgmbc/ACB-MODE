function solution = evaluate_plan(problem, groups)
%EVALUATE_PLAN Check fixed customer coverage and compute f1, f2 and constraint violation.
obj = [0 0];
violation = 0;
parts = cell(1,2);
for kind = 1:2
    group = groups{kind};
    assert(isequal(sort([group{:}]), problem.groups{kind}), ...
        'A route changed the fixed customer grouping or duplicated a customer.');
    [~, order] = sort(cellfun(@(route) route(1), group));
    group = group(order);
    groups{kind} = group;
    subtotal = [0 0];
    for i = 1:numel(group)
        stats = evaluate_route(problem, kind, group{i});
        subtotal = subtotal + stats(1:2);
        violation = violation + stats(4);
    end
    subtotal(2) = subtotal(2) * problem.rates(kind);
    if strcmp(problem.payMode, 'group-total')
        subtotal(2) = subtotal(2) * numel(group);
    end
    obj = obj + subtotal;
    violation = violation + problem.fleetPenalty * max(0, numel(group) - problem.limits(kind));
    parts{kind} = sprintf('%d ', encode_route_group(group, kind));
end
if violation <= problem.tol
    violation = 0;
end
solution = struct('routes',{groups}, 'obj',obj, 'violation',violation, 'key',[parts{:}]);
end
