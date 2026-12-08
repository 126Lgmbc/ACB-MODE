function row = encode_route_group(group, kind)
row = [];
for i = 1:numel(group)
    row = [row 1 group{i}]; %#ok<AGROW>
end
if kind == 1
    row = [row 1];
end
end
