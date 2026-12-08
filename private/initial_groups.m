function [groups, kind] = initial_groups(data, customers, partWindow)
%INITIAL_GROUPS Assign customers to full-time or part-time drivers by time-window containment.
count = size(data,1);
kind = ones(1,count);
matched = customers(data(2:end,5) >= partWindow(1) & data(2:end,6) <= partWindow(2));
kind(matched) = 2;
groups = {customers(kind(2:end) == 1), matched};
assert(all(~cellfun(@isempty, groups)), 'The fixed grouping left one fleet empty.');
end
