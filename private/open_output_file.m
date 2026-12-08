function [fid, closer] = open_output_file(path, mode)
[fid,message] = fopen(path,mode,'n','UTF-8');
assert(fid >= 0, 'Cannot open %s: %s', path, message);
closer = onCleanup(@() fclose(fid));
end
