function order = cdp_order(solutions)
[~, order] = sortrows([[solutions.violation].' objective_values(solutions)], [1 2 3]);
end
