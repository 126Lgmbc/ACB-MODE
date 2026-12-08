function population = environmental_selection(parents, children, neighbors, sizeP)
%ENVIRONMENTAL_SELECTION Select the next CDP population using Pareto rank and crowding.
pool = [parents children];
[~, index] = unique({pool.key},'stable');
uniquePool = pool(index);
feasible = uniquePool([uniquePool.violation] == 0);
if numel(feasible) >= sizeP
    ranks = objective_ranks(objective_values(feasible));
    population = parents([]);
    for level = 1:max(ranks)
        front = feasible(ranks == level);
        remaining = sizeP - numel(population);
        if numel(front) >= remaining
            population = [population crowding_select(front,remaining)];
            return
        end
        population = [population front]; %#ok<AGROW>
    end
end
population = feasible;
mid = floor(size(neighbors,2)/2);
reserve = parents(unique(neighbors(:,mid+1:end),'stable'));
reserve = reserve([reserve.violation] > 0);
[~, distinct] = unique({reserve.key},'stable');
reserve = reserve(distinct);
if ~isempty(reserve)
    order = cdp_order(reserve);
    take = min([sizeP-numel(population),size(neighbors,2)-mid,numel(reserve)]);
    population = [population reserve(order(1:take))];
end
rest = uniquePool(~ismember({uniquePool.key}, {population.key}));
if ~isempty(rest)
    order = cdp_order(rest);
    take = min(sizeP-numel(population), numel(rest));
    population = [population rest(order(1:take))];
end
if numel(population) < sizeP
    order = cdp_order(pool);
    population = [population pool(order(1:sizeP-numel(population)))];
end
end
