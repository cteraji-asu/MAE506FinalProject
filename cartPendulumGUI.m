function fig = cartPendulumGUI
%CARTPENDULUMGUI Configure, simulate, and animate the cart-pendulum system.
%   cartPendulumGUI opens an interactive window. Enter the pendulum mass m,
%   cart mass M, length l, overshoot OS (%), and settling time Ts (s), then
%   click Run Simulation. The second tab plots x, theta, and control force u.
%   Requires Control System Toolbox and variablecontroller.m on the path.
%   Set target distance (m), duration (s), and initial angle (degrees).
%   Random initial angle mode draws uniformly from -5 to +5 degrees on each
%   run; the actual angle used is displayed and saved with the results.
%   OS and Ts are pole-design targets; the full response may differ.
%   fig = cartPendulumGUI returns the window; fig.UserData holds the latest
%   simulation's parameters, time, x_pos, theta (rad), and u (N).
%   A persistent flag above both tabs reports the full response's small-angle
%   check against the 1% trigonometric-error band (about +/-8.07 degrees).
%   Diagnostics are also stored in fig.UserData.smallAngleCheck.

stopRequested = false;
fig = uifigure('Name', 'Cart-Pendulum Controller', ...
    'Position', [100, 100, 1100, 720], 'Tag', 'CartPendulumGUI', ...
    'CloseRequestFcn', @closeWindow);
layout = uigridlayout(fig, [1, 2]);
layout.ColumnWidth = {270, '1x'};
layout.Padding = [12, 12, 12, 12];

settingsPanel = uipanel(layout, 'Title', 'Simulation Settings');
settings = uigridlayout(settingsPanel, [18, 2]);
settings.ColumnWidth = {'1x', 95};
settings.RowHeight = {24, 30, 30, 30, 24, 30, 30, 24, 30, 30, 30, 32, 32, 36, 30, 44, 48, '1x'};
settings.RowSpacing = 5;

plantLabel = uilabel(settings, 'Text', 'Plant parameters', 'FontWeight', 'bold');
plantLabel.Layout.Row = 1;
plantLabel.Layout.Column = [1, 2];
massField = addField(2, 'Mass m (kg)', 0.2, 'MassField', [0, Inf]);
cartMassField = addField(3, 'Cart mass M (kg)', 1, 'CartMassField', [0, Inf]);
lengthField = addField(4, 'Length l (m)', 0.5, 'LengthField', [0, Inf]);
controllerLabel = uilabel(settings, 'Text', 'Controller targets', 'FontWeight', 'bold');
controllerLabel.Layout.Row = 5;
controllerLabel.Layout.Column = [1, 2];
overshootField = addField(6, 'Overshoot OS (%)', 5, 'OvershootField', [0, 100]);
settlingField = addField(7, 'Settling time Ts (s)', 3, 'SettlingTimeField', [0, Inf]);
simulationLabel = uilabel(settings, 'Text', 'Simulation inputs', 'FontWeight', 'bold');
simulationLabel.Layout.Row = 8;
simulationLabel.Layout.Column = [1, 2];
targetField = addField(9, 'Target distance (m)', 1, 'TargetDistanceField', [-Inf, Inf]);
durationField = addField(10, 'Duration (s)', 6, 'DurationField', [0, Inf]);
initialAngleField = addField(11, 'Initial angle (deg)', 5, 'InitialAngleField', [-Inf, Inf]);
randomAngleButton = uibutton(settings, 'state', ...
    'Text', 'Random initial angle: OFF', 'Tag', 'RandomAngleButton', ...
    'ValueChangedFcn', @(src, ~) updateRandomAngleMode(src, initialAngleField));
randomAngleButton.Layout.Row = 12;
randomAngleButton.Layout.Column = [1, 2];
angleUsedLabel = uilabel(settings, ...
    'Text', 'Random mode draws -5 to +5 deg each run.', ...
    'Tag', 'AngleUsedLabel', 'WordWrap', 'on');
angleUsedLabel.Layout.Row = 13;
angleUsedLabel.Layout.Column = [1, 2];
runButton = uibutton(settings, 'Text', 'Run Simulation', ...
    'Tag', 'RunButton', 'ButtonPushedFcn', @runSimulation, 'BusyAction', 'cancel');
runButton.Layout.Row = 14;
runButton.Layout.Column = [1, 2];
stopButton = uibutton(settings, 'Text', 'Stop Animation', ...
    'Tag', 'StopButton', 'Enable', 'off', 'ButtonPushedFcn', @stopAnimation);
stopButton.Layout.Row = 15;
stopButton.Layout.Column = [1, 2];
status = uilabel(settings, 'Text', 'Ready. Set parameters and click Run Simulation.', ...
    'Tag', 'StatusLabel', 'WordWrap', 'on');
status.Layout.Row = 16;
status.Layout.Column = [1, 2];
designNote = uilabel(settings, 'Text', ...
    'OS and Ts set the controller poles. Actual overshoot and settling time may differ.', ...
    'WordWrap', 'on', 'FontColor', [0.4, 0.4, 0.4]);
designNote.Layout.Row = 17;
designNote.Layout.Column = [1, 2];

resultsLayout = uigridlayout(layout, [2, 1]);
resultsLayout.RowHeight = {66, '1x'};
resultsLayout.Padding = [0, 0, 0, 0];
flagPanel = uipanel(resultsLayout, 'BackgroundColor', [0.94, 0.94, 0.94]);
flagLayout = uigridlayout(flagPanel, [1, 1]);
flagLayout.Padding = [10, 5, 10, 5];
warningFlag = uilabel(flagLayout, 'Text', ...
    'Small-angle check: run a simulation to check the +/-8.07 deg band.', ...
    'Tag', 'SmallAngleFlag', 'FontWeight', 'bold', 'WordWrap', 'on');
warningFlag.Tooltip = ['Checks every simulated theta sample against the 1% relative-error ' ...
    'band for sin(theta) ~ theta and cos(theta) ~ 1. ' ...
    'This does not bound the full linear-model error or check omitted velocity terms.'];
tabs = uitabgroup(resultsLayout, 'Tag', 'ResultsTabs');
animationTab = uitab(tabs, 'Title', 'Animation');
animationLayout = uigridlayout(animationTab, [1, 1]);
animationAxes = uiaxes(animationLayout, 'Tag', 'AnimationAxes');
title(animationAxes, 'Run a simulation to animate the cart and mass');
xlabel(animationAxes, 'Horizontal position (m)');
ylabel(animationAxes, 'Height (m)');
grid(animationAxes, 'on');
responsesTab = uitab(tabs, 'Title', 'Responses');
responsesLayout = uigridlayout(responsesTab, [3, 1]);
positionAxes = uiaxes(responsesLayout, 'Tag', 'PositionAxes');
angleAxes = uiaxes(responsesLayout, 'Tag', 'AngleAxes');
forceAxes = uiaxes(responsesLayout, 'Tag', 'ForceAxes');
configureAxes(positionAxes, 'Cart position x', 'x (m)');
configureAxes(angleAxes, 'Pendulum angle theta', 'theta (deg)');
configureAxes(forceAxes, 'Control force u', 'u (N)');
inputFields = [massField, cartMassField, lengthField, overshootField, ...
    settlingField, targetField, durationField, initialAngleField];

    function field = addField(row, labelText, value, tag, limits)
        label = uilabel(settings, 'Text', labelText);
        label.Layout.Row = row;
        label.Layout.Column = 1;
        field = uieditfield(settings, 'numeric', 'Value', value, ...
            'Limits', limits, 'Tag', tag);
        if isfinite(limits(1))
            field.LowerLimitInclusive = 'off';
        end
        if isfinite(limits(2))
            field.UpperLimitInclusive = 'off';
        end
        field.Layout.Row = row;
        field.Layout.Column = 2;
    end

    function runSimulation(~, ~)
        if strcmp(runButton.Enable, 'off')
            return;
        end
        stopRequested = false;
        runButton.Enable = 'off';
        set(inputFields, 'Enable', 'off');
        randomAngleButton.Enable = 'off';
        cleanup = onCleanup(@() resetControls(fig, inputFields, runButton, ...
            stopButton, randomAngleButton, initialAngleField));
        try
            m = massField.Value;
            M = cartMassField.Value;
            l = lengthField.Value;
            OS = overshootField.Value / 100;
            Ts = settlingField.Value;
            targetDistance = targetField.Value;
            duration = durationField.Value;
            initialAngleDeg = initialAngleField.Value;
            if randomAngleButton.Value
                initialAngleDeg = -5 + 10 * rand;
            end
            flagPanel.BackgroundColor = [0.94, 0.94, 0.94];
            flagLayout.BackgroundColor = flagPanel.BackgroundColor;
            warningFlag.FontColor = [0.25, 0.25, 0.25];
            warningFlag.Text = 'Small-angle check: computing the new response...';
            status.Text = 'Computing controller and simulating...';
            drawnow;
            if shouldStop()
                return;
            end
            [x_pos, theta, u, T, smallAngleCheck] = variablecontroller(m, M, l, Ts, OS, ...
                targetDistance, duration, initialAngleDeg);
            if any(~isfinite([x_pos(:); theta(:); u(:); T(:)]))
                error('cartPendulumGUI:NonfiniteResponse', ...
                    'The response is not finite. Try less extreme parameters.');
            end
            fig.UserData = struct('parameters', struct('m', m, 'M', M, ...
                'l', l, 'Ts', Ts, 'OS', OS, 'targetDistance', targetDistance, ...
                'duration', duration, 'initialAngleDeg', initialAngleDeg, ...
                'randomInitialAngle', randomAngleButton.Value), ...
                'T', T, 'x_pos', x_pos, 'theta', theta, 'u', u, ...
                'smallAngleCheck', smallAngleCheck);
            if smallAngleCheck.exceeded
                flagPanel.BackgroundColor = [1, 0.91, 0.89];
                flagLayout.BackgroundColor = flagPanel.BackgroundColor;
                warningFlag.FontColor = [0.7, 0.1, 0.05];
                warningFlag.Text = sprintf(['WARNING: Full simulation exceeds +/-%.2f deg.\n' ...
                    'Peak |theta|: %.2f deg at %.3f s. First outside: %.3f s.'], ...
                    smallAngleCheck.limitDeg, smallAngleCheck.peakAngleDeg, ...
                    smallAngleCheck.peakTime, smallAngleCheck.firstExceedanceTime);
            else
                flagPanel.BackgroundColor = [0.9, 0.97, 0.91];
                flagLayout.BackgroundColor = flagPanel.BackgroundColor;
                warningFlag.FontColor = [0.1, 0.4, 0.16];
                warningFlag.Text = sprintf(['WITHIN BAND: All simulated samples stay within +/-%.2f deg.\n' ...
                    'Peak |theta|: %.2f deg. Trigonometric approximation error <= 1%% in this band.'], ...
                    smallAngleCheck.limitDeg, smallAngleCheck.peakAngleDeg);
            end
            angleUsedLabel.Text = sprintf('Initial angle used: %+.3f deg', initialAngleDeg);
            plot(positionAxes, T, x_pos, 'LineWidth', 1.5);
            yline(positionAxes, targetDistance, '--r', 'Target');
            plot(angleAxes, T, rad2deg(theta), 'LineWidth', 1.5);
            yline(angleAxes, smallAngleCheck.limitDeg, '--r', ...
                sprintf('+%.2f deg', smallAngleCheck.limitDeg));
            yline(angleAxes, -smallAngleCheck.limitDeg, '--r', ...
                sprintf('-%.2f deg', smallAngleCheck.limitDeg));
            plot(forceAxes, T, u, 'LineWidth', 1.5);
            configureAxes(positionAxes, 'Cart position x', 'x (m)');
            configureAxes(angleAxes, 'Pendulum angle theta', 'theta (deg)');
            configureAxes(forceAxes, 'Control force u', 'u (N)');
            tabs.SelectedTab = animationTab;
            stopButton.Enable = 'on';
            status.Text = 'Playing animation. View x, theta, and u in Responses.';
            animateCartPendulum(x_pos, theta, T, l, ...
                'Parent', animationAxes, 'StopFcn', @shouldStop);
            if isgraphics(fig)
                if stopRequested
                    status.Text = 'Animation stopped. Full response plots are available.';
                else
                    status.Text = 'Simulation complete. View x, theta, and u in Responses.';
                end
            end
        catch err
            if isgraphics(fig)
                flagPanel.BackgroundColor = [0.94, 0.94, 0.94];
                flagLayout.BackgroundColor = flagPanel.BackgroundColor;
                warningFlag.FontColor = [0.25, 0.25, 0.25];
                warningFlag.Text = 'Small-angle check unavailable: simulation failed.';
                status.Text = 'Simulation failed. Check parameters and try again.';
                uialert(fig, err.message, 'Simulation Error');
            end
        end
    end

    function stopAnimation(~, ~)
        stopRequested = true;
    end

    function stopped = shouldStop()
        stopped = stopRequested || ~isgraphics(fig);
    end

    function closeWindow(~, ~)
        stopRequested = true;
        delete(fig);
    end
end

function resetControls(fig, inputFields, runButton, stopButton, randomAngleButton, initialAngleField)
if isgraphics(fig)
    runButton.Enable = 'on';
    stopButton.Enable = 'off';
    set(inputFields, 'Enable', 'on');
    randomAngleButton.Enable = 'on';
    updateRandomAngleMode(randomAngleButton, initialAngleField);
end
end

function updateRandomAngleMode(button, initialAngleField)
if button.Value
    button.Text = 'Random initial angle: ON';
    initialAngleField.Enable = 'off';
else
    button.Text = 'Random initial angle: OFF';
    initialAngleField.Enable = 'on';
end
end

function configureAxes(ax, heading, units)
title(ax, heading);
ylabel(ax, units);
xlabel(ax, 'Time (s)');
grid(ax, 'on');
end
