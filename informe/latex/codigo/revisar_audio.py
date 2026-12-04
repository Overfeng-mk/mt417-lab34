"""Revisa las capturas P7, prepara estímulos P10 y compara las salidas P13 en frecuencia."""
import csv
import subprocess
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "datos"
RESULTS = DATA / "resultados"


def read_pcm(path):
    fs, x = wavfile.read(path)
    assert x.dtype == np.int16 and x.ndim == 1
    return fs, x.astype(float) / 32768


def write_csv(name, header, rows):
    with (RESULTS / name).open("w", newline="") as file:
        out = csv.writer(file)
        out.writerow(header)
        out.writerows(rows)


def a_response(f):
    v = np.square(f)
    return 12194**2 * v**2 / ((v + 20.6**2) * np.sqrt((v + 107.7**2) * (v + 737.9**2)) * (v + 12194**2))


def silence():
    rows = []
    for path in sorted((DATA / "mediciones").glob("P7d_silencio_48k_*.wav")):
        fs, x = read_pcm(path)
        y = x[round(0.05 * fs):]
        f, psd = signal.welch(y, fs, window=np.hanning(8192), nperseg=8192, noverlap=4096, detrend=False)
        band = (f >= 20) & (f <= 20000)
        weighted = psd * (a_response(f) / a_response(1000.0))**2
        power = weighted[band].sum() * (f[1] - f[0])
        rows.append([path.name, len(x), len(y), fs, 10 * np.log10(power / 0.5)])
    write_csv("P7d_ruido_por_toma.csv", ["archivo", "muestras", "muestras_utiles", "fs_Hz", "dBFS_A"], rows)


def listening():
    fs, ref = read_pcm(RESULTS / "musica_32k_pcm.wav")
    raw = subprocess.check_output(["ffmpeg", "-loglevel", "error", "-i", str(RESULTS / "musica_32k_ima.wav"), "-f", "s16le", "-"])
    adpcm = np.frombuffer(raw, dtype="<i2").astype(float) / 32768
    rate, mp3 = read_pcm(RESULTS / "musica_128_decodificada.wav")
    mp3 = signal.resample_poly(mp3, fs, rate)
    corr = signal.correlate(mp3, ref, method="fft")
    lags = signal.correlation_lags(len(mp3), len(ref))
    valid = np.abs(lags) < fs / 10
    delay = int(lags[valid][np.argmax(corr[valid])])
    start = max(0, -delay)
    size = min(len(ref)-start, len(adpcm)-start, len(mp3)-(start+delay))
    signals = [ref[start:start+size], adpcm[start:start+size], mp3[start+delay:start+delay+size]]
    gain = min(1.0, 0.98 / max(np.abs(x).max() for x in signals))
    dest = RESULTS / "P10d_escucha"
    dest.mkdir(exist_ok=True)
    for name, x in zip(("pcm", "ima", "mp3"), signals):
        wavfile.write(dest / (name+".wav"), fs, np.round(x * 32768 * gain).astype(np.int16))
    print("P10: frecuencia, muestras por versión, retardo MP3 compensado y ganancia común:", fs, size, delay, gain)


def wavelet():
    rows = []
    for path in sorted((RESULTS / "P13d_escucha").glob("*.wav")):
        fs, x = read_pcm(path)
        f, power = signal.welch(x, fs, nperseg=1024, noverlap=512, detrend=False)
        for lo, hi in [(250, 4000), (4000, 8000)]:
            band = (f >= lo) & (f < hi)
            energy = power[band].sum() * (f[1]-f[0])
            rows.append([path.name, lo, hi, 10*np.log10(energy/0.5)])
    write_csv("P13d_potencia_por_banda.csv", ["archivo","desde_Hz","hasta_Hz_excl","dBFS"], rows)


if __name__ == "__main__":
    silence()
    listening()
    wavelet()
