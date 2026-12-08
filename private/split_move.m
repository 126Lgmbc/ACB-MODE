function [moves, feasibleCount] = split_move(problem, solution, repairOnly)
%SPLIT_MOVE Try order-preserving cuts when another driver is available.
moves = solution([]);
feasibleCount = 0;
for kind = 1:2
    group = solution.routes{kind};
    if numel(group) >= problem.limits(kind)
        continue
    end
    for routeIndex = 1:numel(group)
        route = group{routeIndex};
        if numel(route) < 2
            continue
        end
        original = evaluate_route(problem,kind,route);
        if repairOnly && original(4) <= problem.tol
            continue
        end
        for cut = 1:numel(route)-1
            first = route(1:cut);
            second = route(cut+1:end);
            a = evaluate_route(problem,kind,first);
            b = evaluate_route(problem,kind,second);
            if a(4) > problem.tol || b(4) > problem.tol
                continue
            end
            groups = solution.routes;
            groups{kind}{routeIndex} = first;
            groups{kind}{end+1} = second;
            candidate = evaluate_plan(problem,groups);
            feasibleCount = feasibleCount + (candidate.violation == 0);
            if repairOnly
                if candidate.violation < solution.violation - problem.tol
                    moves(end+1) = candidate; %#ok<AGROW>
                end
            elseif candidate.violation == 0 && ~dominates(solution,candidate)
                moves(end+1) = candidate; %#ok<AGROW>
            end
        end
    end
end
end
