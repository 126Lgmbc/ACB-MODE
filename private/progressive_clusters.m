function [spatialGroups, timeLabels, clusterCounts, tau, distanceLimits] = progressive_clusters(problem, diversify)
%PROGRESSIVE_CLUSTERS Build geographic clusters and opening-time labels in each fixed group.
spatialGroups = cell(1,2);
timeLabels = zeros(size(problem.data,1),1);
clusterCounts = zeros(2,3);
tau = zeros(1,2);
distanceLimits = zeros(1,2);
for kind = 1:2
    ids = problem.groups{kind};
    stops = problem.data(ids,:);
    requested = ceil(sum(stops(:,4)) / problem.capacity(kind));
    geo = geographic_clusters(stops(:,2:3),requested);
    time = geographic_clusters([stops(:,5), zeros(numel(ids),1)],requested);
    timeLabels(ids) = time;
    tau(kind) = median(stops(:,6)-stops(:,5));
    distances = problem.dist(ids,ids);
    positive = distances(distances > 0);
    if ~isempty(positive)
        distanceLimits(kind) = median(positive);
    end
    spatialGroups{kind} = split_incompatible_clusters(problem,ids,geo,tau(kind),distanceLimits(kind),diversify);
    clusterCounts(kind,:) = [numel(unique(geo)), numel(unique(time)), numel(spatialGroups{kind})];
end
end

function clusters = split_incompatible_clusters(problem, ids, labels, tau, distanceLimit, diversify)
clusters = {};
for label = unique(labels).'
    group = ids(labels == label);
    priority = problem.data(group,[5 1]);
    if diversify
        priority(:,1) = priority(:,1) + 0.5*max(1,tau)*(rand(numel(group),1)-0.5);
    end
    [~, order] = sortrows(priority,[1 2]);
    pieces = {};
    for customer = group(order)
        fit = [];
        bestDistance = inf;
        for i = 1:numel(pieces)
            members = pieces{i};
            closeInTime = abs(problem.data(members,5) - problem.data(customer,5)) <= tau;
            tooFar = problem.dist(customer,members).' > distanceLimit;
            if ~any(closeInTime & tooFar)
                if ~diversify
                    fit = i;
                    break
                end
                distance = mean(problem.dist(customer,members));
                if distance < bestDistance
                    fit = i;
                    bestDistance = distance;
                end
            end
        end
        if isempty(fit)
            pieces{end+1} = customer; %#ok<AGROW>
        else
            pieces{fit}(end+1) = customer;
        end
    end
    clusters = [clusters pieces]; %#ok<AGROW>
end
end
