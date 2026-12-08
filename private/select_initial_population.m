function population = select_initial_population(pool, sizeP, nodeCount, anchors)
%SELECT_INITIAL_POPULATION Preserve objective extremes and favor new route arcs.
if isempty(pool)
    population = pool;
    return
end
values = objective_values(pool);
low = min(values,[],1);
span = max(values,[],1)-low;
span(span == 0) = 1;
quality = (values-low)./span;
[~,distanceOrder] = sortrows(values,[1 2]);
[~,payOrder] = sortrows(values,[2 1]);
chosen = unique([anchors distanceOrder(1) payOrder(1)],'stable');
chosen = chosen(1:min(sizeP,numel(chosen)));

arcRows = cell(1,numel(pool));
for i = 1:numel(pool)
    allArcs = [];
    for kind = 1:2
        for route = pool(i).routes{kind}
            nodes = [1 route{1}];
            if kind == 1
                nodes(end+1) = 1;
            end
            arcs = (kind-1)*nodeCount^2 + (nodes(1:end-1)-1)*nodeCount + nodes(2:end);
            allArcs = [allArcs arcs]; %#ok<AGROW>
        end
    end
    arcRows{i} = allArcs;
end
arcCounts = cellfun(@numel,arcRows);
incidence = sparse([arcRows{:}],repelem(1:numel(pool),arcCounts), ...
    ones(1,sum(arcCounts)),2*nodeCount^2,numel(pool));
distance = ones(1,numel(pool));
updated = 0;
while numel(chosen) < min(sizeP,numel(pool))
    for index = chosen(updated+1:end)
        common = full(incidence(:,index).'*incidence);
        distance = min(distance,1-common./(arcCounts(index)+arcCounts-common));
    end
    updated = numel(chosen);
    weights = [0.70;0.30];
    if mod(updated,3) == 0
        weights = [0.35;0.65];
    end
    score = 0.65*(quality*weights).'-0.35*distance;
    score(chosen) = inf;
    [~,index] = min(score);
    chosen(end+1) = index; %#ok<AGROW>
end
if numel(chosen) < sizeP
    chosen = chosen(1+mod(0:sizeP-1,numel(chosen)));
end
population = pool(chosen);
end
