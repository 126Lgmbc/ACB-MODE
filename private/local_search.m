function candidate = local_search(problem, solution, amount)
%LOCAL_SEARCH Destroy part of a solution and reinsert the removed customers.
candidate = solution;
if amount == 0
    return
end
customers = problem.customers;
assignment = zeros(1,size(problem.data,1));
offset = 0;
for kind = 1:2
    for i = 1:numel(solution.routes{kind})
        assignment(solution.routes{kind}{i}) = offset + i;
    end
    offset = offset + numel(solution.routes{kind});
end
anchor = customers(randi(numel(customers)));
other = customers(customers ~= anchor);
denominator = problem.dist(anchor,other)./problem.maxDistance + (assignment(other) == assignment(anchor));
[~, order] = sort(denominator);
removed = sort([anchor other(order(1:amount-1))]);
candidate = repair_routes(problem, solution, removed);
end
