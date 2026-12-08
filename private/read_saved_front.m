function [front, selected] = read_saved_front(problem, path)
[fid, closer] = open_output_file(path,'r'); %#ok<ASGLU>
header = fgetl(fid);
expected = 'solution_id,f1,f2,violation,full_drivers,part_drivers,plotted,full_encoding,part_encoding';
assert(strcmp(strtrim(header),expected), 'Unexpected Pareto CSV format.');
columns = textscan(fid,'%f%f%f%f%f%f%s%s%s','Delimiter',',','Whitespace','');
count = numel(columns{1});
selected = find(strcmpi(columns{7},'true'));
assert(count > 0 && isscalar(selected), 'The CSV must identify exactly one plotted solution.');
front = cell(1,count);
for i = 1:count
    groups = cell(1,2);
    for kind = 1:2
        row = sscanf(columns{7+kind}{i},'%d').';
        assert(~isempty(row) && row(1) == 0 && (row(end) == 0) == (kind == 1), 'Invalid encoding.');
        separator = [find(row == 0), numel(row)+1];
        group = cell(1,numel(separator)-1-(kind == 1));
        for r = 1:numel(group)
            ids = row(separator(r)+1:separator(r+1)-1);
            [found, route] = ismember(ids,problem.data(:,1));
            assert(~isempty(route) && all(found), 'Invalid customer in saved encoding.');
            group{r} = route;
        end
        assert(numel(group) == columns{4+kind}(i), 'Incorrect saved route count.');
        groups{kind} = group;
    end
    solution = evaluate_plan(problem, groups);
    assert(solution.violation == 0 && columns{4}(i) == 0 && ...
        all(abs(solution.obj-[columns{2}(i) columns{3}(i)]) < 1e-6), 'Saved objectives or constraints do not match.');
    front{i} = solution;
end
front = [front{:}];
end
