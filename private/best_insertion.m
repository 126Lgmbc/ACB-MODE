function [distanceDelta, payDelta, best] = best_insertion(problem, kind, route, customer, base)
distanceDelta = inf;
payDelta = inf;
best = [];
if base(3) + problem.data(customer,4) > problem.capacity(kind) + problem.tol
    return
end
for pos = 0:numel(route)
    trial = [route(1:pos) customer route(pos+1:end)];
    stats = evaluate_route(problem, kind, trial);
    if stats(4) > problem.tol
        continue
    end
    delta = stats(1) - base(1);
    pay = problem.rates(kind) * (stats(2) - base(2));
    if delta < distanceDelta || (delta == distanceDelta && pay < payDelta)
        distanceDelta = delta;
        payDelta = pay;
        best = trial;
    end
end
end
