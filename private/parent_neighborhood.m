function neighbors = parent_neighborhood(population, feasible)
sizeP = numel(population);
count = nnz(feasible);
if count == 0
    count = sizeP;
elseif count == sizeP
    count = nnz(objective_ranks(objective_values(population)) == 1);
end
count = min(sizeP-1, max(3,count));
obj = reshape([population.obj],2,[]).';
violation = [population.violation].';
neighbors = zeros(sizeP,count);
for i = 1:sizeP
    candidates = [1:i-1 i+1:sizeP];
    ratio = sum(obj(i,:) ./ max(1e-8,obj),2);
    ratio(violation < violation(i)) = inf;
    ratio(violation > violation(i)) = 0;
    [~, order] = sortrows([-ratio(candidates), violation(candidates)], [1 2]);
    neighbors(i,:) = candidates(order(1:count));
end
end
