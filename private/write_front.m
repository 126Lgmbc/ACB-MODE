function write_front(problem, front, selected, path)
[fid, closer] = open_output_file(path,'w'); %#ok<ASGLU>
fprintf(fid,'solution_id,f1,f2,violation,full_drivers,part_drivers,plotted,full_encoding,part_encoding\n');
for i = 1:numel(front)
    groups = front(i).routes;
    full = strtrim(sprintf('%d ', problem.data(encode_route_group(groups{1},1),1)));
    part = strtrim(sprintf('%d ', problem.data(encode_route_group(groups{2},2),1)));
    plotted = 'False';
    if i == selected
        plotted = 'True';
    end
    fprintf(fid,'%d,%.9f,%.9f,%.9f,%d,%d,%s,%s,%s\n',i,front(i).obj,front(i).violation, ...
        numel(groups{1}),numel(groups{2}),plotted,full,part);
end
end
