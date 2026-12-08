function [winner, state, trace] = adaptive_constraint_selection( ...
    parentObj, parentPhi, trialObj, trialPhi, slots, generation, limit, state, draws)
%ADAPTIVE_CONSTRAINT_SELECTION ACB-MODE Algorithm 2 and equations (33)-(39).
%   Indices in WINNER refer to [parents; trials]. Multiple challengers
%   generated for the same parent are compared in their supplied order.

parentPhi = parentPhi(:);
trialPhi = trialPhi(:);
phi = [parentPhi; trialPhi];
parentCount = numel(parentPhi);
feasibleRatio = nnz(parentPhi == 0)/parentCount;
remaining = max(0,1-generation/limit);
objectiveProbability = min(1,10*feasibleRatio*remaining);

% The paper leaves these numerical settings open. Start at the median
% positive severity in the first comparison pool (often all parents
% start feasible), and cap the growth branch by the pool's maximum.
comparison = [parentObj; trialObj];
if isempty(state)
    positive = phi(phi > 0);
    epsilon0 = 0;
    if ~isempty(positive)
        epsilon0 = median(positive);
    end
    state = struct('epsilon0',epsilon0,'epsilonMax',max(phi), ...
        'epsilon',epsilon0,'previousObj',parentObj,'previousFeasible',feasibleRatio);
end
limits = [comparison; state.previousObj];
low = min(limits,[],1);
span = max(limits,[],1)-low;
span(span == 0) = 1;
score = mean((comparison-low)./span,2);
previous = mean(mean((state.previousObj-low)./span,2));
delta = mean(score(1:parentCount))-previous;
if generation > 0
    if feasibleRatio == 0
        state.epsilon = max(min(parentPhi),0.9*state.epsilon);
    elseif feasibleRatio > state.previousFeasible && delta < 0
        state.epsilon = min(state.epsilonMax,0.9*state.epsilon);
    else
        state.epsilon = remaining*state.epsilon0;
    end
end

winner = 1:parentCount;
accepted = 0;
acceptedInfeasible = 0;
feasibleToInfeasible = 0;
objectiveMode = draws(:) <= objectiveProbability;
for i = 1:numel(slots)
    slot = slots(i);
    y = winner(slot);
    x = parentCount+i;
    sameOrUnderEpsilon = abs(phi(x)-phi(y)) <= 1e-12 || ...
        max(phi(x),phi(y)) <= state.epsilon;
    if objectiveMode(i) || sameOrUnderEpsilon
        replace = score(x) < score(y);
    else
        replace = phi(x) < phi(y);
    end
    if replace
        winner(slot) = x;
        accepted = accepted+1;
        acceptedInfeasible = acceptedInfeasible + (phi(x) > 0);
        feasibleToInfeasible = feasibleToInfeasible + (phi(x) > 0 && phi(y) == 0);
    end
end
state.previousObj = parentObj;
state.previousFeasible = feasibleRatio;
trace = [generation,feasibleRatio,objectiveProbability,state.epsilon,delta, ...
    nnz(objectiveMode),nnz(~objectiveMode),accepted,acceptedInfeasible, ...
    feasibleToInfeasible,mean(phi(winner)==0)];
end
