function [result, routeFigure] = ACB_MODE_main(instance, varargin)
%ACB_MODE_MAIN Solve a fixed-group crowdsourced vehicle routing instance.
%   ACB_MODE_MAIN runs RC101 with the default options and shows its routes.
%   RESULT = ACB_MODE_MAIN('rc102','Seed',42) selects an instance and seed.
%   RESULT = ACB_MODE_MAIN('rc101','ProgressiveSeeding','fill','Seed',42)
%   runs the guarded two-track solver with duplicate replacement enabled.
%   [RESULT,ROUTEFIGURE] also returns the figure handle when ShowFigure is true.
%   See README.md for available options and the output files.

if nargin == 0
    instance = 'rc101';
end
here = fileparts(mfilename('fullpath'));
options = parse_options(varargin{:});
instance = char(instance);
if ~isfile(instance)
    [~, label] = fileparts(instance);
    instance = fullfile(here, 'data', [lower(label) '.txt']);
end
assert(isfile(instance), 'Instance not found: %s', instance);
problem = load_vrpc(instance, options);
comparison = struct();
legacy = [];
track = [];

if isempty(char(options.RouteFile))
    previousRng = rng;
    restoreRng = onCleanup(@() rng(previousRng)); %#ok<NASGU>
    if strcmp(options.Initialization,'guarded')
        legacyOptions = options;
        legacyOptions.ConstraintHandling = 'cdp';
        legacyOptions.ArchiveEvaluation = false;
        legacy = solve_track(problem,legacyOptions,'original','existing');
        baseline = legacy.front;
        baselineSelected = legacy.selected;
        try
            track = solve_track(problem,options,'progressive',options.Neighborhood);
        catch failure
            if ~any(strcmp(failure.identifier,{'ACMODE:ProgressiveInitialization','ACMODE:NoFeasibleFront'}))
                rethrow(failure);
            end
            warning('ACMODE:GuardedFallback','Progressive track unavailable: %s',failure.message);
        end
        front = baseline;
        if ~isempty(track)
            front = pareto_front([baseline track.front]);
        end
    else
        track = solve_track(problem,options,options.Initialization,options.Neighborhood);
        baseline = track.beforeRefinement;
        baselineSelected = track.beforeSelected;
        front = track.front;
    end
    [selected, covered] = protected_selection(front,baseline,baselineSelected,options.Representative);
    if ~isempty(track) && strcmp(options.ConstraintHandling,'hybrid')
        if isempty(legacy)
            selected = track.selected;
        else
            previous = pareto_front([legacy.front track.protected]);
            previousSelected = protected_selection(previous,legacy.front,legacy.selected,options.Representative);
            [selected, previousCovered] = protected_selection(front,previous,previousSelected,options.Representative);
        end
    end
    old = objective_values(baseline);
    new = objective_values(front);
    comparison = struct('baseline_min',min(old,[],1), 'final_min',min(new,[],1), ...
        'baseline_selected',baseline(baselineSelected).obj, 'baseline_front_size',numel(baseline), ...
        'baseline_covered',covered, 'refine_passes',options.RefinePasses, ...
        'fallback',isempty(track));
    if ~isempty(track)
        comparison.track = track.statistics;
    end
    if ~isempty(legacy)
        comparison.original = legacy.statistics;
        if ~isempty(track) && strcmp(options.ConstraintHandling,'hybrid')
            comparison.previous_guarded_selected = previous(previousSelected).obj;
            comparison.previous_guarded_covered = previousCovered;
        end
    else
        comparison.initialization = track.statistics.initialization;
        comparison.baseline_seconds = track.statistics.evolution_seconds;
        comparison.refinement_seconds = track.statistics.refinement_seconds;
    end
    defaultOutput = sprintf('%s_matlab_seed%d', problem.name, options.Seed);
    if ~strcmp(options.Representative, 'balanced')
        defaultOutput = [defaultOutput '_' strrep(options.Representative,'-','_')];
    end
    if options.RefinePasses == 0
        defaultOutput = [defaultOutput '_baseline'];
    else
        defaultOutput = sprintf('%s_refined%d',defaultOutput,options.RefinePasses);
    end
    if ~strcmp(options.Initialization,'original')
        defaultOutput = [defaultOutput '_' options.Initialization];
    end
    if ~strcmp(options.Neighborhood,'existing')
        defaultOutput = [defaultOutput '_' options.Neighborhood];
    end
    if strcmp(options.ConstraintHandling,'adaptive')
        defaultOutput = [defaultOutput '_adaptive'];
    elseif strcmp(options.ConstraintHandling,'hybrid')
        defaultOutput = [defaultOutput '_hybrid'];
    end
    if options.ArchiveEvaluation
        defaultOutput = [defaultOutput '_archive'];
    end
    if ~strcmp(options.Initialization,'original') && ~strcmp(options.ProgressiveSeeding,'original')
        defaultOutput = [defaultOutput '_' options.ProgressiveSeeding '_seed'];
    end
    mode = 'optimize';
else
    [front, selected] = read_saved_front(problem, char(options.RouteFile));
    defaultOutput = [problem.name '_previous_routes'];
    mode = 'redraw';
end
outputDir = char(options.OutputDir);
if isempty(outputDir)
    outputDir = fullfile(here, 'results', defaultOutput);
end
if ~isfolder(outputDir)
    [ok, message] = mkdir(outputDir);
    assert(ok, 'Could not create output directory: %s', message);
end
result = export_results(problem, front, selected, options, outputDir, mode, comparison);
if strcmp(mode,'optimize')
    write_front(problem, baseline, baselineSelected, fullfile(outputDir,'baseline_pareto.csv'));
    if ~isempty(track)
        write_front(problem, track.initialPopulation, 0, fullfile(outputDir,'initial_population.csv'));
        write_front(problem, track.beforeRelay, track.beforeRelaySelected, fullfile(outputDir,'pre_relay_pareto.csv'));
        write_front(problem, track.front, track.selected, fullfile(outputDir,'track_pareto.csv'));
        if ~isempty(track.trace)
            write_constraint_trace(track.trace,fullfile(outputDir,'constraint_trace.csv'));
        end
        if strcmp(options.ConstraintHandling,'hybrid')
            write_front(problem,track.protected,track.protectedSelected,fullfile(outputDir,'cdp_track_pareto.csv'));
            write_hybrid_trace(track.hybridTrace,fullfile(outputDir,'hybrid_trace.csv'));
        end
    end
    if ~isempty(legacy)
        write_front(problem, legacy.initialPopulation, 0, fullfile(outputDir,'original_initial_population.csv'));
    end
end
fprintf('%s | solution %d of %d | f1=%.6f | f2=%.6f | violation=%.6g\n', ...
    problem.name, selected, numel(front), result.f1, result.f2, result.violation);
caption = route_caption(result);
routeFigure = draw_vrpc_routes(problem.data(:,2:3),front(selected).routes, ...
    outputDir,options.ShowFigure,caption);
fprintf('Files written to %s\n', outputDir);
end

function caption = route_caption(result)
if strcmp(result.mode,'redraw')
    selection = 'Saved route';
else
    switch result.selection
        case 'min-f1'
            selection = 'Shortest route preserving baseline objectives';
        case 'min-f2'
            selection = 'Lowest payment preserving baseline objectives';
        otherwise
            selection = 'Balanced route';
    end
end
caption = {sprintf('%s  |  %s',result.instance,selection), ...
    sprintf('f1 = %.2f  |  f2 = %.2f  |  Solution %d of %d', ...
        result.f1,result.f2,result.solution_id,result.pareto_size)};
end

function write_constraint_trace(trace,path)
[fid, closer] = open_output_file(path,'w'); %#ok<ASGLU>
fprintf(fid,['generation,feasible_before,objective_probability,epsilon,aggregate_delta,' ...
    'objective_comparisons,constraint_comparisons,accepted,accepted_infeasible,' ...
    'feasible_to_infeasible,feasible_after,feasible_archive_size,de_trial_vectors\n']);
fprintf(fid,[repmat('%.12g,',1,12) '%.12g\n'],trace.');
end

function write_hybrid_trace(trace,path)
[fid, closer] = open_output_file(path,'w'); %#ok<ASGLU>
fprintf(fid,['stage,step,epsilon,infeasible_pool,eligible,repair_attempts,' ...
    'repair_successes,kept_repaired,new_pareto_points\n']);
fprintf(fid,[repmat('%.12g,',1,8) '%.12g\n'],trace.');
end
