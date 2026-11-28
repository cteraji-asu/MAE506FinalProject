clear all; close all; clc;

M = 1;
m = 0.2;
g = 9.81;
l = 0.5;


A = [0 1 0 0;
    0 0 -(m*g/M) 0;
    0 0 0 1;
    0 0 ((M+m)*g/(M*l)) 0];

B = [0; 1/M; 0; -1/(M*l)];

C = [1 0 0 0];

D = 0;

eig(A)

rank(ctrb(A, B))

rank(obsv(A, C))

Ts = 3
OS = 0.05

zeta = -log(OS)/sqrt(pi^2+log(OS)^2)
sigma = 4/Ts
Wn = sigma/zeta
Wd = Wn*sqrt(1-zeta^2)

p1 = -sigma + 1j*Wd
p2 = -sigma - 1j*Wd
p3 = -10 * sigma
p4 = -11 * sigma

p_ctrl = [p1 p2 p3 p4];

K = place(A, B, p_ctrl)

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

t = 0:0.01:6;
r = ones(size(t));

x0 = [0; 0; deg2rad(5); 0];
xhat0 = [0; 0; 0; 0];
e0 = x0 - xhat0;

[Y, T] = lsim(sys_cl, r, t, [x0; e0]);

x_pos = Y(:, 1);
theta = Y(:, 3);
x_hat = Y(:, 1:4) - Y(:, 5:8);
u = -(K * x_hat')' + G * r';

figure;
subplot(3,1,1);
plot(T, x_pos, 'LineWidth', 1.5); hold on;
yline(1, '--r');
ylabel('Position (m)');
title('Cart Position (Point A to Point B)');
grid on;

subplot(3,1,2);
plot(T, rad2deg(theta), 'LineWidth', 1.5);
ylabel('Angle (deg)');
title('Pendulum Angle');
grid on;

subplot(3,1,3);
plot(T, u, 'LineWidth', 1.5);
ylabel('Force (N)');
xlabel('Time (s)');
title('Control Effort');
grid on;

animateCartPendulum(x_pos,theta,T)