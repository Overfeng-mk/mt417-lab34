function ix = cuantificar(xa, gg, amp)
% Cuantificacion no uniforme: is = nint((|xr| 2^(-(gg-210)/4) 2^amp)^(3/4) - 0.0946)
% xa = |xr| en orden de flujo, gg = global_gain, amp = exponente de amplificacion.
ix = floor((xa .* 2.^(-(gg - 210)/4 + amp)).^0.75 + 0.4054);
end
