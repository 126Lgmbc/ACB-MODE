function detours = leg_detours(problem, kind, route)
previous = [1 route(1:end-1)];
next = [route(2:end) 1];
from = sub2ind(size(problem.dist),previous,route);
to = sub2ind(size(problem.dist),route,next);
bypass = sub2ind(size(problem.dist),previous,next);
detours = problem.dist(from) + problem.dist(to) - problem.dist(bypass);
if kind == 2
    detours(end) = problem.dist(from(end));
end
end
