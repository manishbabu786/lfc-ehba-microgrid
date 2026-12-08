function [o1, o2, o3] = ctrl_ops(code, g, dt)
%CTRL_OPS Fractional operators needed by each controller.
I = frac_ident(); o1 = I; o2 = I; o3 = I;
switch code
    case 1, o1 = frac_op(-1/g(2), dt);
    case 2, o1 = frac_op(-g(3), dt); o2 = frac_op(g(5), dt);
    case 3, o1 = frac_op(g(6), dt);  o2 = frac_op(g(7), dt); o3 = frac_op(-g(8), dt);
    case 4, o1 = frac_op(-1/g(2), dt); o2 = frac_op(g(4), dt); o3 = frac_op(-g(7), dt);
end
end
