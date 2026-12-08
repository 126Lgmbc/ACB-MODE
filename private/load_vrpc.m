function problem = load_vrpc(path, options)
%LOAD_VRPC Read a Solomon instance and configure the fixed-group VRP-C model.
[~, name] = fileparts(path);
family = char(options.Family);
if isempty(family)
    assert(numel(name) >= 3, 'Specify Family as rc1 or rc2 for this file name.');
    family = lower(name(1:3));
end
family = validatestring(family, {'rc1','rc2'});
lines = regexp(fileread(path), '\r?\n', 'split');
data = zeros(numel(lines), 7);
count = 0;
for i = 1:numel(lines)
    line = strrep(lines{i}, ',', ' ');
    values = sscanf(line, '%f').';
    if numel(values) == 7 && isempty(regexp(line, '[A-DF-Za-df-z]', 'once'))
        count = count + 1;
        data(count,:) = values;
    end
end
data = sortrows(data(1:count,:), 1);
assert(count >= 3 && data(1,1) == 0 && numel(unique(data(:,1))) == count, ...
    'Expected depot 0 and at least two customers with unique IDs.');
assert(all(isfinite(data(:))) && all(data(:,1) >= 0 & rem(data(:,1),1) == 0) && ...
    all(data(:,4) >= 0 & data(:,5) <= data(:,6) & data(:,7) >= 0), 'Invalid Solomon data.');
if strcmp(family, 'rc1')
    capacities = [200 150];
    partWindow = [100 200];
    maxVehicles = [43 15];
else
    capacities = [1000 800];
    partWindow = [300 700];
    maxVehicles = [43 13];
end
if ~isempty(options.MaxFull)
    validateattributes(options.MaxFull, {'numeric'}, {'scalar','integer','positive'});
    maxVehicles(1) = options.MaxFull;
end
if ~isempty(options.MaxPart)
    validateattributes(options.MaxPart, {'numeric'}, {'scalar','integer','positive'});
    maxVehicles(2) = options.MaxPart;
end
problem = struct('name',upper(name), 'data',data, 'capacity',capacities, ...
    'partWindow',partWindow, 'limits',maxVehicles, 'rates',[2 3], ...
    'start',[data(1,5) max(data(1,5),partWindow(1))], 'finish',[data(1,6) partWindow(2)], ...
    'payMode',options.PayMode, 'tol',1e-8);
assert(all(problem.start <= problem.finish), 'A driver window ends before the depot opens.');
problem.dist = hypot(data(:,2) - data(:,2).', data(:,3) - data(:,3).');
problem.maxDistance = max([1; problem.dist(:)]);
problem.fleetPenalty = max(1, data(1,6) - data(1,5));
problem.customers = 2:count;
[problem.groups, problem.kind] = initial_groups(data,problem.customers,partWindow);
for customer = problem.customers
    stats = evaluate_route(problem, problem.kind(customer), customer);
    assert(stats(4) <= problem.tol, 'Customer %d is unreachable in the assigned group.', data(customer,1));
end
end
