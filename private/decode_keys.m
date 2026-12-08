function groups = decode_keys(problem, target)
%DECODE_KEYS Turn DE keys into a customer order and routes within each fixed group.
groups = cell(1,2);
for kind = 1:2
    group = problem.groups{kind};
    [~, order] = sort(target(group));
    groups{kind} = split_routes(problem, kind, group(order));
end
end
