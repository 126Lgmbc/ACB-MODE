function [front, trace] = refine_hybrid_front(problem,front,passes)
%REFINE_HYBRID_FRONT Explore and repair relocations near the feasible front.
trace = zeros(passes,9);
stale = 0;
for pass = 1:passes
    elites = crowding_select(front,min(6,numel(front)));
    batches = cell(1,numel(elites));
    pins = batches;
    for i = 1:numel(elites)
        [batches{i}, pins{i}] = elite_relocations(problem,elites(i),pass);
    end
    [front, stale, row] = hybrid_acb(problem,front,[batches{:}],[pins{:}], ...
        stale,(pass-1)/passes,12);
    trace(pass,:) = [1 pass row];
end
end

function [trials, pins] = elite_relocations(problem, solution, pass)
% Generate some explicitly near-feasible moves from elite routes. Test both
% a distance-oriented and a pay-oriented insertion for each receiver.
trials = solution([]);
pins = [];
for kind = 1:2
    group = solution.routes{kind};
    if numel(group) < 2
        continue
    end
    source = repelem(1:numel(group),cellfun(@numel,group));
    customers = [group{:}];
    detours = cellfun(@(r) leg_detours(problem,kind,r),group,'UniformOutput',false);
    [~, order] = sort([detours{:}],'descend');
    selected = order(1+mod(2*(pass-1)+(0:min(1,numel(order)-1)),numel(order)));
    for index = selected
        pivot = customers(index);
        from = source(index);
        shorter = group{from}(group{from} ~= pivot);
        for to = nearest_routes(problem,group,pivot,from)
            route = group{to};
            base = evaluate_route(problem,kind,route);
            choices = cell(1,numel(route)+1);
            cost = inf(numel(choices),2);
            for p = 0:numel(route)
                trial = [route(1:p) pivot route(p+1:end)];
                stats = evaluate_route(problem,kind,trial);
                if stats(4) > base(4)+0.2*problem.fleetPenalty
                    continue
                end
                delta = (stats(1:2)-base(1:2))./[problem.maxDistance problem.fleetPenalty];
                choices{p+1} = trial;
                cost(p+1,:) = [delta(1)+0.25*delta(2), 0.25*delta(1)+delta(2)];
            end
            [values, indices] = min(cost,[],1);
            for best = unique(indices(isfinite(values)),'stable')
                groups = solution.routes;
                groups{kind}([from to]) = {shorter choices{best}};
                groups{kind} = groups{kind}(~cellfun(@isempty,groups{kind}));
                trials(end+1) = evaluate_plan(problem,groups); %#ok<AGROW>
                pins(end+1) = pivot; %#ok<AGROW>
            end
        end
    end
end
end
