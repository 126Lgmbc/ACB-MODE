function selected = crowding_select(front, amount)
score = zeros(numel(front),1);
obj = objective_values(front);
for m = 1:2
    [values, order] = sort(obj(:,m));
    span = values(end) - values(1);
    if span > 1e-8
        score(order([1 end])) = inf;
        gaps = (values(3:end) - values(1:end-2)) ./ span;
        score(order(2:end-1)) = score(order(2:end-1)) + gaps;
    end
end
[~, order] = sort(score, 'descend');
selected = front(order(1:amount));
end
