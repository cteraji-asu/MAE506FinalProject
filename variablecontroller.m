function [x_pos, theta, u, T, smallAngleCheck, analysis, performance] = variablecontroller(m,M,l,Ts,OS,targetDistance,duration,initialAngleDeg)
%VARIABLECONTROLLER Simulate the observer-based cart-pendulum controller.
%   [x_pos, theta, u, T] = variablecontroller(m,M,l,Ts,OS) uses a 1 m
%   target, a 6 s simulation, and a 5 degree initial pendulum angle.
%   variablecontroller(m,M,l,Ts,OS,targetDistance,duration,initialAngleDeg)
%   sets these values explicitly. Target distance is measured from x = 0
%   and may be negative or zero. The initial angle is measured from upright.
%   OS is a fraction (e.g. 0.05 for 5%); Ts and duration are in seconds.
%   Returned theta is in radians. Requires Control System Toolbox.
%   A fifth output, smallAngleCheck, flags any simulated sample outside
%   +/-acos(1/1.01) rad (about 8.07 deg). Within this band, sin(theta) ~ theta
%   and cos(theta) ~ 1 each have at most 1% relative error near upright.
%   This is a trigonometric check, not a bound on the full model error.
%   Optional sixth and seventh outputs return pole/rank analysis and sampled
%   response performance. See assessCartPerformance for metric definitions.
    if nargin < 6
        targetDistance = 1;
    end
    if nargin < 7
        duration = 6;
    end
    if nargin < 8
        initialAngleDeg = 5;
    end
    validateattributes(m, {'numeric'}, {'scalar', 'real', 'finite', 'positive'}, mfilename, 'm');
    validateattributes(M, {'numeric'}, {'scalar', 'real', 'finite', 'positive'}, mfilename, 'M');
    validateattributes(l, {'numeric'}, {'scalar', 'real', 'finite', 'positive'}, mfilename, 'l');
    validateattributes(Ts, {'numeric'}, {'scalar', 'real', 'finite', 'positive'}, mfilename, 'Ts');
    validateattributes(OS, {'numeric'}, {'scalar', 'real', 'finite', '>', 0, '<', 1}, mfilename, 'OS');
    validateattributes(targetDistance, {'numeric'}, {'scalar', 'real', 'finite'}, mfilename, 'targetDistance');
    validateattributes(duration, {'numeric'}, {'scalar', 'real', 'finite', 'positive'}, mfilename, 'duration');
    validateattributes(initialAngleDeg, {'numeric'}, {'scalar', 'real', 'finite'}, mfilename, 'initialAngleDeg');
    g = 9.81;

    A = [0 1 0 0;
    0 0 -(m*g/M) 0;
    0 0 0 1;
    0 0 ((M+m)*g/(M*l)) 0];

    B = [0; 1/M; 0; -1/(M*l)];

    C = [1 0 0 0];

    zeta = -log(OS)/sqrt(pi^2+log(OS)^2);
    sigma = 4/Ts;
    Wn = sigma/zeta;
    Wd = Wn*sqrt(1-zeta^2);

    p1 = -sigma + 1j*Wd;
    p2 = -sigma - 1j*Wd;
    p3 = -10 * sigma;
    p4 = -11 * sigma;

    p_ctrl = [p1 p2 p3 p4];

    K = place(A, B, p_ctrl);

    p_obs = [-20, -22, -24, -26];

    L = place(A', C', p_obs)';

    G = -1 / (C * ((A - B*K) \ B));

    A_cl = [A - B*K,    B*K;
            zeros(4,4), A - L*C];
    B_cl = [B * G;
            zeros(4,1)];
    C_cl = eye(8);
    D_cl = zeros(8,1);

    sys_cl = ss(A_cl, B_cl, C_cl, D_cl);

    % Use uniform samples at most 0.01 s apart and include the exact end time.
    t = linspace(0, duration, max(2, ceil(duration / 0.01) + 1));
    r = targetDistance * ones(size(t));

    x0 = [0; 0; deg2rad(initialAngleDeg); 0];
    xhat0 = [0; 0; 0; 0];
    e0 = x0 - xhat0;

    [Y, T] = lsim(sys_cl, r, t, [x0; e0]);

    x_pos = Y(:, 1);
    theta = Y(:, 3);
    x_hat = Y(:, 1:4) - Y(:, 5:8);
    u = -(K * x_hat')' + G * r';

    % Cosine is the stricter condition: (1 - cos(theta))/cos(theta) <= 0.01.
    % Check the entire sampled trajectory, even if it returns to upright.
    limitRad = acos(1 / 1.01);
    outside = abs(theta) > limitRad;
    firstOutside = find(outside, 1);
    [peakAngleRad, peakIndex] = max(abs(theta));
    smallAngleCheck = struct('errorTolerance', 0.01, ...
        'limitRad', limitRad, 'limitDeg', rad2deg(limitRad), ...
        'exceeded', any(outside), 'peakAngleDeg', rad2deg(peakAngleRad), ...
        'peakTime', T(peakIndex), 'firstExceedanceTime', NaN);
    if ~isempty(firstOutside)
        smallAngleCheck.firstExceedanceTime = T(firstOutside);
    end
    analysis = struct('openLoopPoles', eig(A), 'controllerPoles', eig(A-B*K), ...
        'observerPoles', eig(A-L*C), 'combinedPoles', eig(A_cl), ...
        'controllabilityRank', rank(ctrb(A,B)), ...
        'observabilityRank', rank(obsv(A,C)), 'stateCount', size(A,1));
    performance = assessCartPerformance(T, x_pos, theta, u, targetDistance, Ts, OS);
end
