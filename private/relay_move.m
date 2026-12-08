function [moves, feasibleCount] = relay_move(problem, solution, pass)
%RELAY_MOVE Move two customers across three routes in one driver group.
% The fixed groups make a full-time/part-time transfer inadmissible.
% Relocate A->B and then B->C within one group, with distinct routes.
moves = solution([]);
feasibleCount = 0;
for kind = 1:2
    group = solution.routes{kind};
    if numel(group) < 3
        continue
    end
    sources = repelem(1:numel(group),cellfun(@numel,group));
    customers = [group{:}];
    detours = cellfun(@(r) leg_detours(problem,kind,r),group,'UniformOutput',false);
    [~, order] = sort([detours{:}],'descend');
    pivotIndices = order(1 + mod((pass-1)*3 + (0:min(2,numel(order)-1)),numel(order)));
    for pivotIndex = pivotIndices
        pivot = customers(pivotIndex);
        from = sources(pivotIndex);
        source = group{from}(group{from} ~= pivot);
        sourceStats = evaluate_route(problem,kind,source);
        if sourceStats(4) > problem.tol
            continue
        end
        receivers = nearest_routes(problem,group,pivot,from);
        for via = receivers
            [~, displacement] = sort(detours{via},'descend');
            for pushed = group{via}(displacement(1:min(3,numel(displacement))))
                shortened = group{via}(group{via} ~= pushed);
                middleStats = evaluate_route(problem,kind,shortened);
                [~,~,middle] = best_insertion(problem,kind,shortened,pivot,middleStats);
                if isempty(middle)
                    continue
                end
                targets = nearest_routes(problem,group,pushed,[from via]);
                for to = targets
                    targetStats = evaluate_route(problem,kind,group{to});
                    [~,~,target] = best_insertion(problem,kind,group{to},pushed,targetStats);
                    if isempty(target)
                        continue
                    end
                    groups = solution.routes;
                    groups{kind}([from via to]) = {source middle target};
                    groups{kind} = groups{kind}(~cellfun(@isempty,groups{kind}));
                    candidate = evaluate_plan(problem,groups);
                    if candidate.violation == 0
                        feasibleCount = feasibleCount + 1;
                        if ~dominates(solution,candidate)
                            moves(end+1) = candidate; %#ok<AGROW>
                        end
                    end
                end
            end
        end
    end
end
end
