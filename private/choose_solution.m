function index = choose_solution(front, mode)
obj = objective_values(front);
switch mode
    case 'min-f1'
        [~, order] = sortrows(obj,[1 2]);
        index = order(1);
    case 'min-f2'
        [~, order] = sortrows(obj,[2 1]);
        index = order(1);
    otherwise
        ideal = min(obj,[],1);
        span = max(obj,[],1) - ideal;
        span(span == 0) = 1;
        shifted = (obj - ideal)./span;
        [~, index] = min(hypot(shifted(:,1),shifted(:,2)));
end
end
