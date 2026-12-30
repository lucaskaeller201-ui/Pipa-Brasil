#!/usr/bin/env python3
"""D-352: sons da tempestade (trovões e chuva) feitos por síntese aqui:
domínio público (CC0). Rode: python3 tools/sons/gerar_tempestade.py
Gera assets/sons/trovao_1..3.ogg, trovao_longe_1..2.ogg e chuva_loop.ogg."""
import os, subprocess, tempfile, wave
import numpy as np
from scipy import signal

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sons")


def lp(x, f, o=2):
    return signal.sosfilt(signal.butter(o, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, o=2):
    return signal.sosfilt(signal.butter(o, f, btype="high", fs=SR, output="sos"), x)


def bp(x, lo, hi, o=2):
    return signal.sosfilt(signal.butter(o, [lo, hi], btype="band", fs=SR, output="sos"), x)


def salvar(nome, x, pico=0.9):
    x = np.asarray(x, dtype=np.float64)
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    x = x * (pico / (np.max(np.abs(x)) + 1e-9))
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        caminho = f.name
    with wave.open(caminho, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    destino = os.path.join(OUT, nome + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", caminho, "-c:a", "libvorbis", "-q:a", "3", destino], check=True)
    os.unlink(caminho)
    print("ok", destino)


def trovao(semente, perto=True, dur=6.0):
    rng = np.random.default_rng(semente)
    n = int(dur * SR)
    t = np.arange(n) / SR
    # ronco: ruído marrom grave com várias "ondas" que rolam (o som chegando
    # de pedaços diferentes do raio, cada um mais longe)
    br = np.cumsum(rng.standard_normal(n))
    br = hp(br, 18)
    br /= np.max(np.abs(br)) + 1e-9
    ronco = lp(br, 220 if perto else 140, 3)
    envelope = np.zeros(n)
    for k in range(rng.integers(5, 9)):
        t0 = rng.uniform(0.05, dur * 0.55) if k else rng.uniform(0.0, 0.15)
        a = rng.uniform(0.4, 1.0) * (1.0 if k else 1.3)
        sobe = rng.uniform(0.05, 0.3)
        cai = rng.uniform(0.6, 1.8)
        e = np.where(t < t0, 0.0, np.minimum((t - t0) / sobe, 1.0) * np.exp(-np.maximum(t - t0 - sobe, 0) / cai))
        envelope += a * e
    envelope = lp(envelope, 8, 1)
    y = ronco * envelope
    # o estalo do começo (só perto): rachado, médio-agudo, curtinho
    if perto:
        m = int(0.6 * SR)
        tt = np.arange(m) / SR
        estalo = bp(rng.standard_normal(m), 300, 4500, 2) * np.exp(-tt / 0.09)
        for k in range(6):
            p = int(rng.uniform(0, 0.25) * SR)
            q = min(m - p, int(0.05 * SR))
            estalo[p:p + q] += bp(rng.standard_normal(q), 800, 6000, 2) * rng.uniform(0.6, 1.2) * np.exp(-np.arange(q) / SR / 0.012)
        y[:m] += estalo * 0.9
    # cauda: some devagar no fim
    y *= np.minimum(1.0, (dur - t) / 1.2)
    # estéreo levemente diferente dos dois lados
    d = int(0.012 * SR)
    return np.stack([y, np.roll(y, d) * 0.9 + 0.1 * y], 1)


def chuva(dur=6.0):
    rng = np.random.default_rng(3520)
    n = int(dur * SR)
    # o chiado contínuo da chuva caindo
    base = bp(rng.standard_normal(n), 900, 9000, 2) * 0.35 + lp(rng.standard_normal(n), 600, 2) * 0.08
    # gotas: estalinhos em telhas e no chão
    gotas = np.zeros(n)
    for k in range(int(dur * 260)):
        p = rng.integers(0, n - 800)
        q = rng.integers(120, 600)
        f0 = rng.uniform(1500, 7000)
        tt = np.arange(q) / SR
        gotas[p:p + q] += np.sin(2 * np.pi * f0 * tt) * np.exp(-tt / rng.uniform(0.0015, 0.006)) * rng.uniform(0.05, 0.25)
    y = base + gotas
    # emendável
    cruz = int(0.5 * SR)
    z = y[:-cruz].copy()
    f = np.linspace(0, 1, cruz)
    z[:cruz] = z[:cruz] * f + y[-cruz:] * (1 - f)
    zr = np.roll(z, int(1.7 * SR))
    return np.stack([z, zr], 1)


if __name__ == "__main__":
    for i, s in enumerate([352, 353, 354]):
        salvar("trovao_%d" % (i + 1), trovao(s, True, 6.5), pico=0.95)
    for i, s in enumerate([360, 361]):
        salvar("trovao_longe_%d" % (i + 1), trovao(s, False, 7.0), pico=0.8)
    salvar("chuva_loop", chuva(), pico=0.6)
