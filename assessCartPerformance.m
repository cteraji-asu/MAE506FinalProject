function result = assessCartPerformance(t, x, theta, u, target, requestedTs, requestedOS)
%ASSESSCARTPERFORMANCE Metrics for the sampled cart response.
%   Overshoot is measured past the target in the commanded direction, relative
%   to the step from x(1) to target; it is undefined for a zero-size step.
%   Settling uses a 2% position band (minimum 1 mm for zero/small steps).
%   A candidate settling time is confirmed only after at least 0.5 s in band
%   through the simulation end. This finite-window check cannot prove future
%   behavior. Final error is target-x(end), not a steady-state-error estimate.
t = t(:); x = x(:); theta = theta(:); u = u(:);
step = target - x(1);
band = max(0.02 * abs(step), 0.001);
overshoot = NaN;
if abs(step) > 1e-12
    overshoot = 100 * max(0, max(sign(step) * (x-target))) / abs(step);
end
lastOutside = find(abs(x-target) > band, 1, 'last');
settlingTime = NaN;
candidate = NaN;
if isempty(lastOutside)
    candidate = t(1);
elseif lastOutside < numel(t)
    candidate = t(lastOutside+1);
end
if isnan(candidate)
    settlingStatus = 'Not settled within simulation';
elseif t(end)-candidate < 0.5-1e-12
    settlingStatus = 'In band; extend simulation to confirm';
else
    settlingTime = candidate-t(1);
    settlingStatus = 'Confirmed over simulated tail';
end
result = struct('requestedOvershootPercent', requestedOS*100, ...
    'requestedSettlingTime', requestedTs, 'overshootPercent', overshoot, ...
    'settlingTime', settlingTime, 'settlingStatus', settlingStatus, ...
    'settlingBand', band, 'minimumHoldTime', 0.5, ...
    'finalPosition', x(end), 'finalPositionError', target-x(end), ...
    'peakAngleDeg', max(abs(rad2deg(theta))), 'peakForce', max(abs(u)));
end
