function yes = dominates(a, b)
if a.violation ~= b.violation
    yes = a.violation < b.violation;
elseif a.violation > 0
    yes = false;
else
    x = round(a.obj,9);
    y = round(b.obj,9);
    yes = all(x <= y) && any(x < y);
end
end
