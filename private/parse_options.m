function options = parse_options(varargin)
parser = inputParser;
addParameter(parser, 'Family', '');
addParameter(parser, 'Population', 50, @(x) isscalar(x) && x >= 4 && rem(x,1) == 0);
addParameter(parser, 'Generations', 100, @(x) isscalar(x) && x >= 1 && rem(x,1) == 0);
addParameter(parser, 'Seed', 43, @(x) isscalar(x) && x >= 0 && x < 2^32 && rem(x,1) == 0);
addParameter(parser, 'F0', 1.0, @(x) isscalar(x) && isfinite(x) && x > 0);
addParameter(parser, 'Cr0', 0.2, @(x) isscalar(x) && x >= 0 && x <= 1);
addParameter(parser, 'MaxFull', []);
addParameter(parser, 'MaxPart', []);
addParameter(parser, 'PayMode', 'per-driver');
addParameter(parser, 'Representative', 'min-f1');
addParameter(parser, 'Initialization', 'guarded');
addParameter(parser, 'ProgressiveSeeding', 'original');
addParameter(parser, 'Neighborhood', 'auto');
addParameter(parser, 'ConstraintHandling', 'auto');
addParameter(parser, 'ArchiveEvaluation', false, @(x) islogical(x) && isscalar(x));
addParameter(parser, 'RefinePasses', 4, @(x) isnumeric(x) && isscalar(x) && ...
    isfinite(x) && x >= 0 && rem(x,1) == 0);
addParameter(parser, 'OutputDir', '');
addParameter(parser, 'RouteFile', '');
addParameter(parser, 'ShowFigure', true, @(x) isscalar(x) && ...
    (islogical(x) || (isnumeric(x) && ismember(x,[0 1]))));
parse(parser, varargin{:});
options = parser.Results;
options.PayMode = validatestring(options.PayMode, {'per-driver','group-total'});
options.Representative = validatestring(options.Representative, {'balanced','min-f1','min-f2'});
options.Initialization = validatestring(options.Initialization, {'guarded','original','progressive'});
options.ProgressiveSeeding = validatestring(options.ProgressiveSeeding, {'original','diverse','fill'});
options.Neighborhood = validatestring(options.Neighborhood, {'auto','existing','split','relay','extended'});
options.ConstraintHandling = validatestring(options.ConstraintHandling, {'auto','cdp','adaptive','hybrid'});
if strcmp(options.ConstraintHandling,'auto')
    options.ConstraintHandling = 'hybrid';
    if strcmp(options.Initialization,'original')
        options.ConstraintHandling = 'cdp';
    end
end
if strcmp(options.Neighborhood,'auto')
    options.Neighborhood = 'extended';
    if strcmp(options.Initialization,'original')
        options.Neighborhood = 'existing';
    end
end
end
