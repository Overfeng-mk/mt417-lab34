"""Cronometra la cadena wavelet completa en Linux con Python, SciPy, NumPy y cc."""
import csv
import ctypes
import platform
import struct
import subprocess
import tempfile
from pathlib import Path
from time import perf_counter

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

ROOT = Path(__file__).resolve().parents[3]
N, J, FS = 1024, 5, 16000
STEP = 0.008
VECTOR = np.ctypeslib.ndpointer(dtype=np.float32, ndim=1, flags="C_CONTIGUOUS")


def golomb(value):
    binary = format(value + 1, "b")
    return "0" * (len(binary) - 1) + binary


def read_golomb(stream, start):
    prefix = stream.index("1", start)
    end = 2 * prefix - start + 1
    return int(stream[prefix:end], 2) - 1, end


def encode(samples, transform, temp):
    parts = []
    for frame in samples.reshape(-1, N):
        coeff = frame.copy()
        transform(coeff, N, J, temp)
        scaled = coeff / STEP
        quant = (np.sign(scaled) * np.floor(np.abs(scaled) + 0.5)).astype(int)
        last = -1
        for pos in np.flatnonzero(quant):
            value = int(quant[pos])
            parts.extend((golomb(int(pos - last - 1)), golomb(abs(value) - 1), str(int(value < 0))))
            last = pos
        parts.append(golomb(int(N - last - 1)))
    bits = "".join(parts)
    packed = np.packbits(np.frombuffer(bits.encode(), dtype=np.uint8) - ord("0"))
    return struct.pack(">f", STEP) + packed.tobytes(), 32 + len(bits)


def decode(data, frames, inverse, temp):
    step, = struct.unpack(">f", data[:4])
    bits = (np.unpackbits(np.frombuffer(data[4:], dtype=np.uint8)) + ord("0")).tobytes().decode()
    cursor = 0
    out = np.zeros((frames, N), dtype=np.float32)
    for coeff in out:
        pos = 0
        while True:
            run, cursor = read_golomb(bits, cursor)
            pos += run
            if pos == N:
                break
            if pos > N:
                raise ValueError("Corrida fuera de la trama")
            mag, cursor = read_golomb(bits, cursor)
            coeff[pos] = (mag + 1) * (-1 if bits[cursor] == "1" else 1) * step
            cursor += 1
            pos += 1
        inverse(coeff, N, J, temp)
    return out.ravel(), 32 + cursor


def main():
    rate, pcm = wavfile.read(ROOT / "datos/senales/musica.wav")
    assert pcm.dtype == np.int16 and pcm.ndim == 1
    x = resample_poly(pcm.astype(float) / 32768, FS, rate)
    x = np.clip(x[:len(x) // N * N], -1, 1).astype(np.float32)
    rows = []
    temp = np.empty(N, dtype=np.float32)
    with tempfile.TemporaryDirectory() as tmp:
        lib = Path(tmp) / "dwt.so"
        subprocess.run(["cc", "-O2", "-shared", "-fPIC", str(ROOT / "parte2_firmware/main/dwt.c"), "-o", str(lib)], check=True)
        dwt = ctypes.CDLL(str(lib))
        for transform in (dwt.dwt_db2, dwt.idwt_db2):
            transform.argtypes = [VECTOR, ctypes.c_int, ctypes.c_int, VECTOR]
            transform.restype = None
        for rep in range(8):
            start = perf_counter()
            stream, bits = encode(x, dwt.dwt_db2, temp)
            mid = perf_counter()
            y, consumed = decode(stream, len(x) // N, dwt.idwt_db2, temp)
            end = perf_counter()
            assert bits == consumed and len(stream) == (bits + 7) // 8
            snr = 10 * np.log10(np.sum(x.astype(float)**2) / np.sum((x.astype(float)-y)**2))
            assert 34 < snr < 37
            if rep:
                rows.append([rep, len(x)/FS, STEP, bits, snr, mid-start, end-mid, end-start, platform.machine(), platform.python_version()])
    path = ROOT / "datos/resultados/P13e_costo_PC.csv"
    with path.open("w", newline="") as dest:
        w = csv.writer(dest)
        w.writerow("repeticion audio_s paso bits SNR_dB cod_s dec_s total_s arquitectura python".split())
        w.writerows(rows)
    print("Audio, bits, SNR y medianas de codificación, decodificación y total:", rows[0][1:5],np.median(np.array([r[5:8] for r in rows]),axis=0))


if __name__ == "__main__":
    main()
