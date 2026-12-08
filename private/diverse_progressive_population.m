function [population, details] = diverse_progressive_population(problem, sizeP, original, keepOriginal)
%DIVERSE_PROGRESSIVE_POPULATION Build and select distinct three-stage seeds.

pool = original;
originalRows = [];
if ~isempty(pool)
    [~, originalRows] = unique({pool.key},'stable');
    pool = pool(originalRows);
end
originalUnique = numel(pool);
layoutCount = min(8,max(3,ceil(sizeP/6)));
layouts = cell(1,layoutCount);
labels = cell(1,layoutCount);
for i = 1:layoutCount
    [layouts{i},labels{i}] = progressive_clusters(problem,true);
end

attempts = 0;
rejected = 0;
duplicates = 0;
merged = 0;
target = 3*sizeP;
while numel(pool) < target && attempts < 6*sizeP
    layout = 1 + mod(attempts,layoutCount);
    attempts = attempts+1;
    groups = cell(1,2);
    complete = true;
    candidateMerges = 0;
    for kind = 1:2
        [routes, complete] = build_cluster_routes(problem,kind,layouts{layout}{kind},labels{layout},true);
        if ~complete
            break
        end
        [groups{kind}, count] = merge_seed_routes(problem,kind,routes);
        candidateMerges = candidateMerges+count;
    end
    if ~complete
        rejected = rejected+1;
        continue
    end
    solution = evaluate_plan(problem,groups);
    assert(solution.violation == 0, 'Diversified construction emitted an infeasible plan.');
    if isempty(pool)
        pool = solution;
    elseif any(strcmp(solution.key,{pool.key}))
        duplicates = duplicates+1;
        continue
    else
        pool(end+1) = solution; %#ok<AGROW>
    end
    merged = merged+candidateMerges;
end

anchors = [];
if keepOriginal
    anchors = 1:originalUnique;
end
population = select_initial_population(pool,sizeP,size(problem.data,1),anchors);
if keepOriginal && ~isempty(population)
    % Preserve the original index of each first occurrence for DE sampling.
    selected = population;
    population(originalRows) = original(originalRows);
    vacancies = setdiff(1:sizeP,originalRows,'stable');
    population(vacancies) = selected(originalUnique+1:end);
end
details = struct('attempts',attempts,'rejected_attempts',rejected, ...
    'duplicate_candidates',duplicates,'layout_count',layoutCount, ...
    'original_unique_count',originalUnique,'pool_unique_count',numel(pool), ...
    'accepted_route_merges',merged,'preserved_original_positions',numel(anchors), ...
    'repeated_for_population',max(0,numel(population)-numel(pool)));
end

function [routes, count] = merge_seed_routes(problem,kind,routes)
% Join compatible routes after cluster-wise construction. Keep each merge
% only when distance decreases and total duty time does not increase.
count = 0;
while count < 3 && numel(routes) > 1
    stats = cellfun(@(r) evaluate_route(problem,kind,r),routes,'UniformOutput',false);
    bestSaving = problem.tol;
    pair = [];
    for i = 1:numel(routes)
        left = routes{i};
        for j = 1:numel(routes)
            if i == j
                continue
            end
            right = routes{j};
            saving = problem.dist(1,right(1))-problem.dist(left(end),right(1));
            if kind == 1
                saving = saving+problem.dist(left(end),1);
            end
            if saving <= bestSaving
                continue
            end
            trial = evaluate_route(problem,kind,[left right]);
            if trial(4) <= problem.tol && trial(2) <= stats{i}(2)+stats{j}(2)+problem.tol
                bestSaving = saving;
                pair = [i j];
            end
        end
    end
    if isempty(pair)
        return
    end
    joined = [routes{pair(1)} routes{pair(2)}];
    routes(pair) = [];
    routes{end+1} = joined;
    count = count+1;
end
end
