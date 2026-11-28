function [x_pos, theta, u, T] = variablecontroller(m,M,l)
    g = 9.81;

    A = [0 1 0 0;
    0 0 -(m*g/M) 0;
    0 0 0 1;
    0 0 ((M+m)*g/(M*l)) 0];

    B = [0; 1/M; 0; -1/(M*l)];

    C = [1 0 0 0];

    D = 0;

    eigenV = eig(A);

    Control = rank(ctrb(A, B));

    Observ = rank(obsv(A, C));

    Ts = 3;
    OS = 0.05;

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

end