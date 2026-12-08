function labels = geographic_clusters(xy, requested)
k = min(max(1,requested),size(unique(xy,'rows'),1));
labels = ones(size(xy,1),1);
if k == 1
    return
end
bestLoss = inf;
for restart = 1:3
    centers = zeros(k,2);
    centers(1,:) = xy(randi(size(xy,1)),:);
    nearest = sum((xy-centers(1,:)).^2,2);
    for j = 2:k
        indices = find(nearest > 0);
        weights = cumsum(nearest(indices));
        choice = find(weights > rand * weights(end),1);
        centers(j,:) = xy(indices(choice),:);
        nearest = min(nearest, sum((xy-centers(j,:)).^2,2));
    end
    assignment = zeros(size(xy,1),1);
    for iteration = 1:100
        squared = (xy(:,1)-centers(:,1).').^2 + (xy(:,2)-centers(:,2).').^2;
        [~, next] = min(squared,[],2);
        if isequal(next,assignment)
            break
        end
        assignment = next;
        for j = 1:k
            if any(assignment == j)
                centers(j,:) = mean(xy(assignment == j,:),1);
            end
        end
    end
    squared = (xy(:,1)-centers(:,1).').^2 + (xy(:,2)-centers(:,2).').^2;
    [cost, assignment] = min(squared,[],2);
    if sum(cost) < bestLoss
        bestLoss = sum(cost);
        labels = assignment;
    end
end
end
