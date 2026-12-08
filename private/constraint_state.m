function severity = constraint_state(problem, solution)
%CONSTRAINT_STATE Compute the normalized constraint violation used by ACB.
% Eq. (36) on the established service-start model. Early arrival can wait,
% early depot departure is allowed, and group membership is exact.
severity = 0;
if solution.violation == 0
    return
end
horizon = problem.fleetPenalty;
customerSum = 0;
completionSum = 0;
overloadSum = 0;
fleetSum = 0;
peak = 0;
routeCount = 0;
for kind = 1:2
    group = solution.routes{kind};
    routeCount = routeCount+numel(group);
    excess = max(0,numel(group)-problem.limits(kind))/problem.limits(kind);
    fleetSum = fleetSum+excess;
    peak = max(peak,excess);
    for r = 1:numel(group)
        route = group{r};
        [stats, stops] = evaluate_route(problem,kind,route);
        late = 2*max(0,stops(2:numel(route)+1,3)-problem.data(route,6))/horizon;
        finish = 2*max(0,stops(end,4)-problem.finish(kind))/horizon;
        load = max(0,stats(3)-problem.capacity(kind))/problem.capacity(kind);
        customerSum = customerSum+sum(late);
        completionSum = completionSum+finish;
        overloadSum = overloadSum+load;
        peak = max([peak; late; finish; load]);
    end
end
severity = 0.7*(customerSum/numel(problem.customers)+completionSum/routeCount+overloadSum+fleetSum)+0.3*peak;
end
