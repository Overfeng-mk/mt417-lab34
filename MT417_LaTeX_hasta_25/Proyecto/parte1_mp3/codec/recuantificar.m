function xr = recuantificar(ix, gg, amp)
% Recuantificacion del decodificador, ec. (10): |is|^(4/3) 2^((gg-210)/4) 2^(-amp), con el signo de is.
xr = sign(ix) .* abs(ix).^(4/3) .* 2.^((gg - 210)/4 - amp);
end
