function fig = animateCartPendulum(x_pos, theta, t, l, varargin)
%ANIMATECARTPENDULUM Animate the cart and pendulum mass in real time.
%   animateCartPendulum(x_pos, theta, t) takes equal-length position (m),
%   angle (rad), and time (s) vectors. Time must be strictly increasing.
%   Theta is measured from upright, positive toward the right.
%   animateCartPendulum(x_pos, theta, t, l) sets the pendulum length (m).
%   The default length is 0.5 m, matching ControllerAnalysis.m.
%   fig = animateCartPendulum(...) returns the animation figure handle.
%   Close the figure to stop playback early.
%   Optional name/value arguments:
%       'Parent'  - existing axes or UIAxes for embedded playback.
%       'StopFcn' - function handle returning true to stop playback.
%
%   Example, after running ControllerAnalysis.m:
%       animateCartPendulum(x_pos, theta, T, l);

if nargin < 4
    l = 0.5;
end
options = inputParser;
addParameter(options, 'Parent', [], ...
    @(value) isempty(value) || (isscalar(value) && isgraphics(value, 'axes')));
addParameter(options, 'StopFcn', @() false, ...
    @(value) isa(value, 'function_handle'));
parse(options, varargin{:});
stopFcn = options.Results.StopFcn;
validateattributes(x_pos, {'numeric'}, ...
    {'vector', 'real', 'finite', 'nonempty'}, mfilename, 'x_pos', 1);
validateattributes(theta, {'numeric'}, ...
    {'vector', 'real', 'finite', 'nonempty'}, mfilename, 'theta', 2);
validateattributes(t, {'numeric'}, ...
    {'vector', 'real', 'finite', 'nonempty'}, mfilename, 't', 3);
validateattributes(l, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'positive'}, mfilename, 'l', 4);
if numel(x_pos) ~= numel(t) || numel(theta) ~= numel(t)
    error('animateCartPendulum:SizeMismatch', ...
        'x_pos, theta, and t must contain the same number of samples.');
end
x_pos = double(x_pos(:));
theta = double(theta(:));
t = double(t(:));
l = double(l);
if numel(t) < 2 || any(diff(t) <= 0)
    error('animateCartPendulum:InvalidTime', ...
        't must contain at least two strictly increasing time samples.');
end

% Interpolate to about 30 frames/s, including both endpoints. This also
% supports nonuniform simulation output times.
frameTimes = linspace(t(1), t(end), ...
    max(2, ceil(30 * (t(end) - t(1))) + 1))';
frameX = interp1(t, x_pos, frameTimes, 'linear');
frameTheta = interp1(t, theta, frameTimes, 'linear');

cartWidth = 0.6 * l;
cartHeight = 0.3 * l;
wheelRadius = 0.06 * l;
pivotY = cartHeight;
bobX = frameX + l * sin(frameTheta);
bobY = pivotY + l * cos(frameTheta);
padding = 0.3 * l;
xLimits = [min([frameX; bobX]) - cartWidth/2 - padding, ...
           max([frameX; bobX]) + cartWidth/2 + padding];
yLimits = [min(-2 * wheelRadius, pivotY - l) - padding, ...
           pivotY + l + padding];

ax = options.Results.Parent;
if isempty(ax)
    fig = figure('Name', 'Cart and Pendulum Animation', 'Color', 'w');
    ax = axes('Parent', fig);
else
    fig = ancestor(ax, 'figure');
    cla(ax);
end
hold(ax, 'on');
axis(ax, 'equal');
xlim(ax, xLimits);
ylim(ax, yLimits);
grid(ax, 'on');
xlabel(ax, 'Horizontal position (m)');
ylabel(ax, 'Height (m)');
plot(ax, xLimits, [-2 * wheelRadius, -2 * wheelRadius], 'k-');
cart = rectangle('Parent', ax, ...
    'Position', [frameX(1) - cartWidth/2, 0, cartWidth, cartHeight], ...
    'FaceColor', [0.2, 0.5, 0.85], 'LineWidth', 1.5);
wheelOffsets = [-0.3, 0.3] * cartWidth;
wheels = gobjects(1, 2);
for j = 1:2
    wheels(j) = rectangle('Parent', ax, 'Curvature', [1, 1], ...
        'Position', [frameX(1) + wheelOffsets(j) - wheelRadius, ...
        -2 * wheelRadius, 2 * wheelRadius, 2 * wheelRadius], ...
        'FaceColor', [0.2, 0.2, 0.2]);
end
rod = plot(ax, [frameX(1), bobX(1)], [pivotY, bobY(1)], ...
    'k-', 'LineWidth', 2);
mass = plot(ax, bobX(1), bobY(1), 'o', 'MarkerSize', 16, ...
    'MarkerFaceColor', [0.9, 0.3, 0.15], 'MarkerEdgeColor', 'k');
timeLabel = title(ax, sprintf('Time: %.2f s', frameTimes(1)));
drawnow;

playbackClock = tic;
for k = 1:numel(frameTimes)
    delay = frameTimes(k) - frameTimes(1) - toc(playbackClock);
    if delay > 0
        pause(delay);
    end
    if ~isgraphics(fig) || ~isgraphics(ax) || stopFcn()
        return;
    end
    cart.Position = [frameX(k) - cartWidth/2, 0, cartWidth, cartHeight];
    for j = 1:2
        wheels(j).Position = [frameX(k) + wheelOffsets(j) - wheelRadius, ...
            -2 * wheelRadius, 2 * wheelRadius, 2 * wheelRadius];
    end
    rod.XData = [frameX(k), bobX(k)];
    rod.YData = [pivotY, bobY(k)];
    mass.XData = bobX(k);
    mass.YData = bobY(k);
    timeLabel.String = sprintf('Time: %.2f s', frameTimes(k));
    drawnow;
end
end
