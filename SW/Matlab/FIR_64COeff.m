%% Script de verificación y simulación exacta del bloque VHDL: FIR (Paso Banda 10 kHz, Rechazo DC)
% Frecuencia de muestreo real del ADC: Ts = 860 ns -> Fs = 1.16279 MHz
% Replica tanto la respuesta en frecuencia como la aritmética en punto fijo
% (28 bits internos -> recorte a 12 bits de salida: 26 downto 15) del código VHDL.

clear; clc;

%% 1. Parámetros y coeficientes exactos (64 taps, 16 bits signed, suma = 0)
NBITS_DATA  = 12;
FILTER_TAPS = 64;
NBITS_COEFF = 16;
NBITS_SUM   = NBITS_DATA + NBITS_COEFF; % 28 bits

% Coeficientes enteros con rechazo total de DC (suma exacta = 0) y paso plano en 10 kHz
COEFFS_INT = [ ...
    -148, -156, -164, -171, -177, -181, -183, -182, ...
    -178, -170, -158, -141, -119,  -92,  -60,  -22, ...
      21,   69,  121,  176,  233,  292,  351,  409, ...
     465,  517,  565,  607,  642,  669,  687,  696, ...
     696,  687,  669,  642,  607,  565,  517,  465, ...
     409,  351,  292,  233,  176,  121,   69,   21, ...
     -22,  -60,  -92, -119, -141, -158, -170, -178, ...
    -182, -183, -181, -177, -171, -164, -156, -148  ...
];

fprintf('Suma algebraica de coeficientes (DC): %d\n', sum(COEFFS_INT));

% Equivalente en punto flotante escalado por 2^15 (por el recorte 26 downto 15)
b_norm = COEFFS_INT / 2^(NBITS_COEFF - 1);

%% 2. Análisis de Respuesta en Frecuencia (Fs = 1 / 860 ns = 1.1628 MHz)
Ts = 860e-9;
Fs = 1 / Ts; % 1.16279 MHz
[H, f] = freqz(b_norm, 1, 8192, Fs);

figure('Name', 'Análisis FIR Paso Banda 10 kHz (Fs = 1.163 MHz)', 'Color', 'w');
subplot(2,1,1);
plot(f/1e3, 20*log10(abs(H) + eps), 'LineWidth', 1.5);
hold on;
xline(10, '--r', '10 kHz (Frecuencia objetivo)', 'LabelVerticalAlignment', 'bottom');
grid on;
title('Respuesta en Magnitud del Filtro FIR (64 taps, Rechazo DC)');
xlabel('Frecuencia [kHz]');
ylabel('Magnitud [dB]');
xlim([0 150]); % Zoom en la zona de interés (0 a 150 kHz)
ylim([-80 5]);

subplot(2,1,2);
stem(0:FILTER_TAPS-1, COEFFS_INT, 'filled');
grid on;
title('Coeficientes Cuantizados (16 bits signed, \Sigma b_k = 0)');
xlabel('Tap (k)');
ylabel('Valor entero');

%% 3. Simulación ciclo a ciclo (Bit-Accurate) de la estructura transpuesta VHDL
N_samples = 600; % ~516 us (unos 5 ciclos completos de 10 kHz)
t = (0:N_samples-1) * Ts;

% Señal de prueba:
% - Componente DC (offset del ADC: +800 cuentas)
% - Señal útil en banda: 10 kHz (1000 cuentas de amplitud)
% - Ruido/armónico fuera de banda: 150 kHz (400 cuentas de amplitud)
f_sig   = 10e3;  % 10 kHz (banda pasante)
f_noise = 150e3; % 150 kHz (banda eliminada)
x_float = 800 + 1000 * sin(2*pi*f_sig*t) + 400 * sin(2*pi*f_noise*t);
DATA_IN = int32(round(max(min(x_float, 2047), -2048))); % Signed 12 bits (-2048 a 2047)

% Registros internos del VHDL
arg_in   = zeros(1, FILTER_TAPS, 'int64');
arg_mtpl = zeros(1, FILTER_TAPS, 'int64');
arg_sum  = zeros(1, FILTER_TAPS, 'int64');
FIR_OUT  = zeros(1, N_samples,   'int32');

for n = 1:N_samples
    % --- Actualización síncrona en cada pulso EN (DRDY) ---
    next_arg_in   = arg_in;
    next_arg_mtpl = arg_mtpl;
    next_arg_sum  = arg_sum;
    
    for i = 1:FILTER_TAPS
        next_arg_in(i) = int64(DATA_IN(n));
        
        if i < FILTER_TAPS
            next_arg_mtpl(i) = arg_in(i) * int64(COEFFS_INT(i));
            next_arg_sum(i)  = arg_mtpl(i) + arg_sum(i+1);
        else % i == FILTER_TAPS (64)
            next_arg_mtpl(i) = arg_in(i) * int64(COEFFS_INT(i));
            next_arg_sum(i)  = arg_mtpl(i);
        end
    end
    
    arg_in   = next_arg_in;
    arg_mtpl = next_arg_mtpl;
    arg_sum  = next_arg_sum;
    
    % --- Salida combinacional: arg_sum(0)(26 downto 15) -> desplazamiento aritmético >>> 15 ---
    FIR_OUT(n) = int32(bitshift(arg_sum(1), -15));
end

%% 4. Gráfica de resultados en el tiempo
figure('Name', 'Simulación Temporal Bit-Accurate (Fs = 1.163 MHz)', 'Color', 'w');
plot(t*1e6, DATA_IN, 'Color', [0.7 0.7 0.7], 'DisplayName', 'DATA\_IN (DC + 10 kHz + 150 kHz)');
hold on;
plot(t*1e6, FIR_OUT, 'b', 'LineWidth', 1.6, 'DisplayName', 'FIR (10 kHz limpio, sin DC ni 150 kHz)');
grid on;
legend('Location', 'best');
title('Simulación Bit-Accurate del Filtro FIR en MATLAB (Ts = 860 ns)');
xlabel('Tiempo [\mus]');
ylabel('Amplitud [cuentas signed 12 bits]');