function result = export_results(problem, front, selected, options, folder, mode, comparison)
%EXPORT_RESULTS Write the selected schedule, fixed groups and optimization summary.
[fid, closer] = open_output_file(fullfile(folder,'customer_groups.csv'),'w');
fprintf(fid,'customer_id,driver_type,ready,due,part_window_start,part_window_end\n');
labels = {'full-time','part-time'};
for c = problem.customers
    fprintf(fid,'%d,%s,%g,%g,%g,%g\n',problem.data(c,1),labels{problem.kind(c)}, ...
        problem.data(c,5:6),problem.partWindow);
end
clear closer

write_front(problem, front, selected, fullfile(folder,'pareto.csv'));

solution = front(selected);
groups = solution.routes;
[fid, closer] = open_output_file(fullfile(folder,'schedule.csv'),'w');
fprintf(fid,'driver,step,node_id,arrival,service_start,departure,cumulative_delivered_load\n');
prefix = 'FP';
for kind = 1:2
    for i = 1:numel(groups{kind})
        [~, stops] = evaluate_route(problem,kind,groups{kind}{i});
        for step = 1:size(stops,1)
            row = stops(step,:);
            fprintf(fid,'%c%02d,%d,%d,%.9f,%.9f,%.9f,%.9f\n',prefix(kind),i,step-1, ...
                problem.data(row(1),1),row(2:end));
        end
    end
end
clear closer

result = struct('instance',problem.name, 'mode',mode, 'customers',numel(problem.customers), ...
    'pay_mode',options.PayMode, 'pareto_size',numel(front), 'solution_id',selected, ...
    'f1',solution.obj(1), 'f2',solution.obj(2), 'violation',solution.violation, ...
    'full_customers',numel(problem.groups{1}), 'part_customers',numel(problem.groups{2}), ...
    'full_drivers',numel(groups{1}), 'part_drivers',numel(groups{2}), ...
    'part_window',problem.partWindow, 'fleet_limits',problem.limits);
if strcmp(mode,'optimize')
    result.seed = options.Seed;
    result.population = options.Population;
    result.generations = options.Generations;
    result.F0 = options.F0;
    result.Cr0 = options.Cr0;
    result.selection = options.Representative;
    result.initialization = options.Initialization;
    if ~strcmp(options.Initialization,'original')
        result.progressive_seeding = options.ProgressiveSeeding;
    end
    result.neighborhood = options.Neighborhood;
    result.constraint_handling = options.ConstraintHandling;
    result.comparison = comparison;
end
[fid, closer] = open_output_file(fullfile(folder,'summary.json'),'w');
fprintf(fid,'%s\n',jsonencode(result));
clear closer
end
