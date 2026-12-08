function ranks = objective_ranks(obj)
% A sweep sorted by [f1 f2] queries the maximum dominating front rank
% in the prefix of the compressed f2 index. Objective ties share a rank.
if isempty(obj)
    ranks = zeros(0,1);
    return
end
[sorted, order] = sortrows(obj, [1 2]);
[values, ~, ind] = unique(sorted(:,2));
prefix = zeros(numel(values),1);
ranks = zeros(numel(order),1);
depth = 0;
for i = 1:numel(order)
    if i == 1 || any(sorted(i,:) ~= sorted(i-1,:))
        pos = ind(i);
        deepest = 0;
        while pos > 0
            deepest = max(deepest, prefix(pos));
            pos = bitand(pos, pos-1);
        end
        depth = deepest + 1;
        pos = ind(i);
        while pos <= numel(prefix)
            prefix(pos) = max(prefix(pos), depth);
            pos = pos + (pos - bitand(pos, pos-1));
        end
    end
    ranks(order(i)) = depth;
end
end
