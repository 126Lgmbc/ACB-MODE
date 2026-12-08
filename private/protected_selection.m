function [selected, covered] = protected_selection(front, baseline, baselineSelected, method)
old = objective_values(baseline);
new = objective_values(front);
covered = all(arrayfun(@(i) any(all(new <= old(i,:),2)),1:size(old,1)));
safe = find(all(new <= old(baselineSelected,:),2));
assert(covered && ~isempty(safe), 'Search lost baseline Pareto coverage.');
selected = safe(choose_solution(front(safe),method));
end
