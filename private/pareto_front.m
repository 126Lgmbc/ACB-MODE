function front = pareto_front(feasible)
%PARETO_FRONT Keep distinct nondominated points from feasible candidates.
front = feasible(objective_ranks(objective_values(feasible)) == 1);
[~, order] = sortrows(objective_values(front),[1 2]);
front = front(order);
[~, index] = unique(objective_values(front),'rows','stable');
front = front(index);
end
