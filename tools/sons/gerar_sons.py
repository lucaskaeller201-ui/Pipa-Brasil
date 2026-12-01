#!/usr/bin/env python3
"""D-145: sons do PIPA BRASIL feitos por síntese (numpy), sem gravação de
terceiros: domínio público (CC0), feitos aqui. Rode: python3 tools/sons/gerar_sons.py
Gera assets/sons/*.ogg (precisa do ffmpeg)."""
import os, subprocess, tempfile
import numpy as np
from scipy import signal

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sons")
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(d * SR)) / SR


def env(n, a=0.005, d=0.1, s=None):
    """ataque rápido + queda exponencial"""
    t = np.arange(n) / SR
    e = np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-np.maximum(t - a, 0) / d)
    return e


def bp(x, lo, hi, ordem=2):
    sos = signal.butter(ordem, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lp(x, f, ordem=2):
    return signal.sosfilt(signal.butter(ordem, f, btype="low", fs=SR, output="sos"), x)


def hp(x, f, ordem=2):
    return signal.sosfilt(signal.butter(ordem, f, btype="high", fs=SR, output="sos"), x)


def ruido(n):
    return rng.standard_normal(n)


def rosa(n):
    # ruído rosa (1/f) pelo filtro de Voss-McCartney aproximado
    b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
    a = [1, -2.494956002, 2.017265875, -0.522189400]
    return signal.lfilter(b, a, ruido(n)) * 8


def marrom(n):
    x = np.cumsum(ruido(n))
    x = hp(x, 15)
    return x / (np.max(np.abs(x)) + 1e-9)


def laco(x, cruz=0.4):
    """deixa o som emendável (o fim mistura no começo)"""
    n = int(cruz * SR)
    y = x[:-n].copy()
    f = np.linspace(0, 1, n)
    y[:n] = y[:n] * f + x[-n:] * (1 - f)
    return y


def norm(x, pico=0.9):
    m = np.max(np.abs(x))
    return x * (pico / m) if m > 0 else x


def salvar(nome, x, estereo=False, pico=0.9):
    x = norm(np.asarray(x, dtype=np.float64), pico)
    if estereo and x.ndim == 1:
        x = np.stack([x, x], 1)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        caminho = f.name
    import wave
    dados = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(caminho, "wb") as w:
        w.setnchannels(2 if dados.ndim == 2 else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(dados.tobytes())
    saida = os.path.join(OUT, nome + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", caminho, "-c:a", "libvorbis", "-q:a", "4", saida], check=True)
    os.remove(caminho)
    print("ok", nome, round(len(x) / SR, 2), "s")


# ---------------- pipa: papel tremulando e rabiola ----------------
def tremulado(n, f_min, f_max, forca=1.0, acelera=False):
    """papel/seda batendo no vento: um trem de batidinhas curtas de ruído
    agudo (1,5–3,8 kHz), com ritmo irregular entre f_min e f_max por segundo"""
    y = np.zeros(n)
    base = bp(ruido(n), 1500, 3800, 2)
    k = 0
    while k < n:
        frac = k / n
        f = f_min + (f_max - f_min) * (frac if acelera else rng.random())
        m = int(SR * rng.uniform(0.018, 0.045))
        if k + m > n:
            break
        a = forca * rng.uniform(0.45, 1.0)
        y[k:k + m] += base[k:k + m] * env(m, 0.0015, m / SR / 3.0) * a
        k += int(SR / f * rng.uniform(0.8, 1.2))
    return y


def seda(n, f_min, f_max, forca=1.0, acelera=False, base=0.25):
    """D-147: seda/plástico pegando vento (medido num vídeo real de pipa no
    alto): estrondos de "fwap" 3,5 a 7 vezes por segundo, cada um um sopro de
    ruído largo (0,3–5 kHz, ~60–120 ms) com um tapa grave de ruído (60–350 Hz),
    em cima de um ronco grave irregular de ar (ruído, nunca tom: tom vira motor)."""
    y = np.zeros(n)
    largo = lp(bp(rosa(n), 250, 5000, 2), 2200, 1)   # cai para os agudos, como no vídeo
    grave = bp(ruido(n), 50, 320, 2)
    k = int(SR * rng.uniform(0.0, 0.1))
    while k < n:
        frac = k / n
        f = f_min + (f_max - f_min) * (frac if acelera else rng.random())
        m = int(SR * rng.uniform(0.06, 0.13))
        if k + m > n:
            break
        a = forca * rng.uniform(0.35, 1.0) * ((0.5 + 0.8 * frac) if acelera else 1.0)
        e = env(m, rng.uniform(0.004, 0.012), m / SR / rng.uniform(2.2, 3.5))
        y[k:k + m] += (largo[k:k + m] * 1.0 + grave[k:k + m] * 1.0) * e * a
        if rng.random() < 0.3:   # às vezes a seda bate duas vezes ("fwa-fwap")
            k2 = k + int(SR * rng.uniform(0.035, 0.06))
            m2 = min(m, n - k2)
            if m2 > 10:
                y[k2:k2 + m2] += largo[k2:k2 + m2] * env(m2, 0.004, m2 / SR / 3.0) * a * 0.6
        k += int(SR / f * rng.uniform(0.75, 1.25))
    # ar empurrando a seda: ronco grave de ruído, subindo e descendo devagar
    t = np.arange(n) / SR
    lento = 0.55 + 0.3 * np.sin(2 * np.pi * t / 2.3 + rng.random() * 6) + 0.15 * np.sin(2 * np.pi * t / 0.9)
    ronco = lp(marrom(n), 260) * 2.2 + 0.25 * bp(ruido(n), 120, 600)
    ar = lp(bp(rosa(n), 400, 6000, 2), 2500, 1) * (0.6 + 0.4 * lento)   # chiado de fundo entre as batidas
    return y + base * ronco * lento + 0.12 * ar


def rabiola(n, por_segundo):
    """estalinhos secos do plástico da rabiola (30–80 ms, queda brusca)"""
    y = np.zeros(n)
    for _ in range(int(por_segundo * n / SR)):
        m = int(SR * rng.uniform(0.03, 0.08))
        k = int(rng.integers(0, max(1, n - m)))
        burst = bp(ruido(m), 2000, 6500, 2) * env(m, 0.0005, rng.uniform(0.006, 0.014))
        y[k:k + m] += burst * rng.uniform(0.3, 0.8)
    return y


# ---------------- interface (moderno, suave) ----------------
def sino(f, d, brilho=0.25):
    t = t_(d)
    x = np.sin(2 * np.pi * f * t) + brilho * np.sin(2 * np.pi * 2.0 * f * t) * np.exp(-t / (d * 0.25)) \
        + 0.12 * np.sin(2 * np.pi * 3.01 * f * t) * np.exp(-t / (d * 0.15))
    return x * env(len(t), 0.004, d * 0.35)


def ui():
    t = t_(0.09)
    toque = np.sin(2 * np.pi * (700 + 300 * np.exp(-t / 0.01)) * t) * env(len(t), 0.002, 0.025)
    toque += 0.15 * lp(ruido(len(t)), 3000) * env(len(t), 0.001, 0.006)
    salvar("ui_toque", toque, pico=0.5)
    c = np.zeros(int(0.6 * SR))
    for i, f in enumerate([1046.5, 1318.5]):
        s = sino(f, 0.5)
        o = int(i * 0.07 * SR)
        c[o:o + len(s)] += s[:len(c) - o]
    salvar("ui_confirmar", lp(c, 7000), pico=0.45)
    c = np.zeros(int(0.5 * SR))
    for i, f in enumerate([1318.5, 987.8]):
        s = sino(f, 0.4)
        o = int(i * 0.06 * SR)
        c[o:o + len(s)] += s[:len(c) - o]
    salvar("ui_voltar", lp(c, 6000), pico=0.4)
    c = np.zeros(int(1.6 * SR))
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        s = sino(f, 1.2, 0.35)
        o = int(i * 0.085 * SR)
        c[o:o + len(s)] += s[:len(c) - o] * (0.8 if i < 3 else 0.6)
    tt = t_(1.6)
    almofada = (np.sin(2 * np.pi * 261.6 * tt) + 0.5 * np.sin(2 * np.pi * 392 * tt)) * np.minimum(tt / 0.15, 1) * np.exp(-tt / 0.6) * 0.25
    salvar("ui_jogar", lp(c + almofada, 8000), pico=0.55)
    n = int(0.28 * SR)
    sweep = bp(ruido(n), 600, 4000) * np.sin(np.linspace(0, np.pi, n)) ** 2
    salvar("ui_abrir", lp(sweep, 5000), pico=0.25)
    t = t_(0.07)
    a = np.sin(2 * np.pi * 1500 * t) * env(len(t), 0.001, 0.01)
    b = np.zeros(int(0.12 * SR)); b[:len(a)] += a; b[int(0.045 * SR):int(0.045 * SR) + len(a)] += 0.7 * np.sin(2 * np.pi * 1900 * t) * env(len(t), 0.001, 0.01)
    salvar("ui_alternar", b, pico=0.35)


# ---------------- ambiente ----------------
def ambiente():
    d = 14.0
    n = int((d + 0.6) * SR)
    t = np.arange(n) / SR
    rajadas = 0.55 + 0.25 * np.sin(2 * np.pi * t / 7.0) + 0.2 * np.sin(2 * np.pi * t / 2.9 + 1.3)
    canais = []
    for k in range(2):
        x = lp(marrom(n) * 0.7 + rosa(n) * 0.02, 500 + 150 * k) + 0.05 * bp(ruido(n), 1200, 5000)
        canais.append(x * rajadas)
    v = np.stack([laco(c, 0.6) for c in canais], 1)
    salvar("vento_loop", v)
    # rajada (uma passada mais forte, que se ouve chegar e ir)
    n = int(3.2 * SR)
    t = np.arange(n) / SR
    x = ruido(n)
    y = np.zeros(n)
    blocos = 64
    for i in range(0, n, n // blocos):
        f = 300 + 1100 * np.sin(np.pi * i / n) ** 1.5
        seg = x[max(0, i - 2000):i + n // blocos]
        y[i:i + n // blocos] = bp(seg, f * 0.5, f * 1.6)[-len(y[i:i + n // blocos]):]
    y = lp(y, 2200) * np.sin(np.pi * t / t[-1]) ** 1.6
    salvar("rajada", np.stack([y, np.roll(y, 300)], 1), pico=0.8)
    # folhas balançando
    d = 10.0
    n = int((d + 0.5) * SR)
    t = np.arange(n) / SR
    base = hp(ruido(n), 2200) * 0.35
    crepita = hp(ruido(n), 3500) * (rng.random(n) < 0.004) * 3
    crepita = lp(crepita, 9000)
    mod = 0.5 + 0.35 * np.sin(2 * np.pi * t / 3.3) + 0.15 * np.sin(2 * np.pi * t / 1.1 + 2)
    f = lp(base * mod + crepita * mod, 9000)
    salvar("folhas_loop", np.stack([laco(f, 0.5), laco(np.roll(f, 9000), 0.5)], 1), pico=0.6)
    # pássaros (bem-te-vi, sabiá, pardal, rolinha)
    def silaba(f0, f1, d, vib=0.0, harm=0.2):
        t = t_(d)
        f = np.linspace(f0, f1, len(t)) + vib * np.sin(2 * np.pi * 35 * t) * f0 * 0.03
        fase = 2 * np.pi * np.cumsum(f) / SR
        return (np.sin(fase) + harm * np.sin(2 * fase)) * np.sin(np.pi * np.linspace(0, 1, len(t))) ** 0.7

    def junta(partes):
        out = []
        for p, pausa in partes:
            out.append(p)
            out.append(np.zeros(int(pausa * SR)))
        return np.concatenate(out)

    bemtevi = junta([(silaba(2400, 2600, 0.09, 1), 0.06), (silaba(3100, 3300, 0.12, 1), 0.05), (silaba(2800, 2300, 0.22, 1, 0.3), 0.2)])
    salvar("passaro_1", bemtevi, pico=0.5)
    sabia = junta([(silaba(1900, 2400, 0.18, 2), 0.08), (silaba(2600, 2200, 0.15, 2), 0.06), (silaba(2100, 2900, 0.12, 2), 0.05), (silaba(2900, 2500, 0.25, 2), 0.2)])
    salvar("passaro_2", sabia, pico=0.45)
    pardal = junta([(silaba(4200, 3600, 0.05, 0, 0.4), 0.07) for _ in range(5)] + [(silaba(3800, 4400, 0.05), 0.2)])
    salvar("passaro_3", pardal, pico=0.4)
    rolinha = junta([(silaba(650, 600, 0.25, 0, 0.1), 0.15), (silaba(620, 560, 0.4, 0, 0.1), 0.3)])
    salvar("passaro_4", lp(rolinha, 2500), pico=0.45)


# ---------------- passos, pulo ----------------
def passos():
    for i in range(4):
        n = int(0.16 * SR)
        x = ruido(n)
        baque = lp(x, 180 + 40 * i) * env(n, 0.002, 0.03) * 2.0
        raspa = bp(x, 1500, 6000) * env(n, 0.001, 0.012 + 0.004 * i) * 0.6
        salvar("passo_concreto_%d" % (i + 1), baque + raspa, pico=0.55)
    for i in range(4):
        n = int(0.28 * SR)
        x = ruido(n)
        grama = hp(x, 2500 + 300 * i) * env(n, 0.01, 0.06) * 0.7 + lp(x, 150) * env(n, 0.003, 0.03)
        salvar("passo_grama_%d" % (i + 1), grama, pico=0.45)
    for i in range(3):
        n = int(0.3 * SR)
        t = np.arange(n) / SR
        telha = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / dd) for f, dd in [(1150 + 80 * i, 0.03), (2300 + 100 * i, 0.02), (3400, 0.012)])
        telha = telha * 0.35 + lp(ruido(n), 250) * env(n, 0.002, 0.03)
        salvar("passo_telha_%d" % (i + 1), telha, pico=0.5)
    n = int(0.35 * SR)
    pulo = bp(ruido(n), 400, 3000) * np.sin(np.pi * np.linspace(0, 1, n)) ** 2
    salvar("pulo", pulo, pico=0.3)
    n = int(0.4 * SR)
    x = ruido(n)
    queda = lp(x, 120) * env(n, 0.003, 0.06) * 2.5 + bp(x, 800, 5000) * env(n, 0.002, 0.03) * 0.5
    salvar("aterrissar", queda, pico=0.6)


# ---------------- veículos ----------------
def veiculos():
    # motor de carro: 4 cilindros (explosões a 2× a rotação) com harmônicos e ronco
    d = 2.0
    t = t_(d)
    f0 = 40.0   # número inteiro de ciclos em 2 s -> emenda perfeita
    pulsos = sum((0.9 ** k) * np.sin(2 * np.pi * f0 * k * t + rng.random() * 6) for k in range(1, 12))
    ronco = lp(ruido(len(t)), 300) * (0.6 + 0.4 * np.sin(2 * np.pi * f0 * t))
    carro = lp(pulsos * 0.5 + ronco * 0.4, 1800)
    salvar("motor_carro_loop", carro, pico=0.6)
    # moto: um cilindro, explosões mais secas e escape
    f0 = 30.0
    trem = np.zeros(len(t))
    per = int(SR / f0)
    estouro = np.exp(-np.arange(per) / (per * 0.18)) * np.sin(2 * np.pi * 95 * np.arange(per) / SR)
    for k in range(0, len(t) - per, per):
        trem[k:k + per] += estouro * (0.85 + 0.3 * rng.random())
    moto = lp(trem, 2500) + 0.25 * bp(ruido(len(t)), 600, 3000) * (trem > 0.2)
    salvar("motor_moto_loop", moto, pico=0.6)
    # bicicleta: catraca (tique-tique) e corrente
    d = 1.5
    n = int(d * SR)
    x = np.zeros(n)
    passo = int(SR / 16)
    for k in range(0, n - 400, passo):
        clique = hp(ruido(400), 3000) * np.exp(-np.arange(400) / 60)
        x[k:k + 400] += clique * (0.7 + 0.3 * rng.random())
    x += 0.08 * bp(ruido(n), 2000, 6000)
    salvar("bicicleta_loop", x, pico=0.35)
    n = int(0.35 * SR)
    porta = lp(ruido(n), 200) * env(n, 0.002, 0.05) * 2 + bp(ruido(n), 1500, 4000) * env(n, 0.001, 0.01) * 0.4
    salvar("porta_carro", porta, pico=0.6)


# ---------------- pipa e linha ----------------
def pipa():
    # D-146: nada de onda contínua grave (soava como motor). A pipa no vento é
    # papel/seda tremulando: batidinhas rápidas de ruído agudo (1,5–4 kHz), um
    # chiado de ar por cima e os estalinhos da rabiola de plástico.
    d = 4.0
    n = int((d + 0.4) * SR)
    d = 6.0
    n = int((d + 0.5) * SR)
    ronco = seda(n, 3.5, 7.0) + 0.3 * rabiola(n, 2.0)
    salvar("pipa_ronco_loop", laco(hp(lp(ronco, 7000), 40, 2), 0.5), pico=0.7)
    # zunido da linha esticada: assobio fino do vento na linha (sem grave)
    n = int((d + 0.4) * SR)
    t = np.arange(n) / SR
    oscila = 1.0 + 0.04 * np.sin(2 * np.pi * t / 1.7) + 0.02 * np.sin(2 * np.pi * t / 0.53)
    zum = np.zeros(n)
    for fc, a in [(1150, 1.0), (2320, 0.5), (3480, 0.22)]:
        for k in range(0, n, 1024):
            f = fc * oscila[k]
            seg = bp(ruido(min(1024 + 3000, n - k + 3000)), f * 0.985, f * 1.015, 2)[3000:]
            zum[k:k + len(seg)] += a * seg[:n - k]
    zum = zum * (0.75 + 0.25 * np.sin(2 * np.pi * t / 1.3) ** 2) + 0.08 * bp(ruido(n), 3000, 7000)
    salvar("linha_zunido_loop", laco(hp(zum, 700, 4), 0.4), pico=0.35)
    # linha correndo nos dedos ao puxar (zzzz áspero)
    d = 2.0
    t = t_(d)
    aspero = bp(ruido(len(t)), 1200, 5500) * (0.6 + 0.4 * (rng.random(len(t)) < 0.3))
    aspero = lp(aspero, 6000) * (0.8 + 0.2 * np.sin(2 * np.pi * 13 * t))
    salvar("linha_puxando_loop", aspero, pico=0.4)
    # a lata girando ao mandar linha (zumbido com batidinhas)
    n = len(t)
    x = 0.4 * bp(ruido(n), 800, 3500)
    passo = int(SR / 28)
    for k in range(0, n - 300, passo):
        x[k:k + 300] += np.sin(2 * np.pi * 2100 * np.arange(300) / SR) * np.exp(-np.arange(300) / 50) * 0.6
    salvar("lata_girando_loop", x, pico=0.4)
    # desbicada: a pipa cortando o ar num puxão (fuuu) e o papel estalando
    n = int(0.7 * SR)
    tt = np.arange(n) / SR
    y = np.zeros(n)
    x = ruido(n)
    for i in range(0, n, 512):
        f = 3600 - 2200 * (i / n)
        y[i:i + 512] = bp(x[max(0, i - 2048):i + 512], f * 0.6, f * 1.5)[-len(y[i:i + 512]):]
    y = y * np.sin(np.pi * tt / tt[-1]) ** 1.2
    estalo = bp(ruido(n), 1800, 7000) * env(n, 0.0007, 0.012) * 1.8
    salvar("desbicar", hp(y + estalo + 0.5 * rabiola(n, 10.0), 900, 4), pico=0.7)
    # rajada na pipa: "fiuuu" do ar subindo e o papel batendo cada vez mais
    # rápido e forte, com dois estalos secos quando a pipa estica no vento
    n = int(2.2 * SR)
    tt = np.arange(n) / SR
    cresc = np.sin(np.pi * np.minimum(tt / 2.1, 1.0)) ** 0.9
    fiu = np.zeros(n)
    x = ruido(n + 4096)
    for i in range(0, n, 512):
        f = 600 + 1400 * np.sin(np.pi * min(i / (0.75 * n), 1.0)) ** 1.5
        fiu[i:i + 512] = bp(x[i:i + 512 + 4096], f * 0.7, f * 1.4)[-len(fiu[i:i + 512]):]
    batida = seda(n, 4.0, 10.0, forca=1.0, acelera=True, base=0.35)
    estalos = np.zeros(n)
    for c in (0.42, 0.63):
        k = int(c * SR)
        m = int(0.05 * SR)
        estalos[k:k + m] += hp(ruido(m), 1800, 4) * env(m, 0.0007, 0.009) * 0.7
    brrr = (0.2 * fiu + 1.0 * batida) * cresc + 0.6 * estalos
    salvar("pipa_rajada", hp(lp(brrr, 7500), 40, 2), pico=0.8)
    # estalo da linha esticando de repente
    n = int(0.25 * SR)
    tt = np.arange(n) / SR
    est = (np.sin(2 * np.pi * 1700 * tt) + 0.5 * np.sin(2 * np.pi * 3100 * tt)) * np.exp(-tt / 0.02) + hp(ruido(n), 3000) * env(n, 0.0005, 0.004)
    salvar("linha_estalo", est, pico=0.45)
    # corte da linha (tlec + chicotada)
    n = int(0.5 * SR)
    tt = np.arange(n) / SR
    tlec = hp(ruido(n), 2500) * env(n, 0.0005, 0.006) * 2 + np.sin(2 * np.pi * 2600 * tt) * np.exp(-tt / 0.03) * 0.5
    chicote = bp(ruido(n), 1500, 7000) * np.exp(-((tt - 0.08) / 0.05) ** 2) * 0.8
    salvar("linha_corte", tlec + chicote, pico=0.7)
    # lata posta no chão (metal no cimento) e o papel da pipa na mão
    n = int(0.6 * SR)
    tt = np.arange(n) / SR
    lata = sum(a * np.sin(2 * np.pi * f * tt) * np.exp(-tt / dd) for a, f, dd in [(1, 1780, 0.12), (0.7, 2950, 0.08), (0.5, 4320, 0.05), (0.4, 610, 0.06)])
    lata = lata * 0.4 + lp(ruido(n), 300) * env(n, 0.001, 0.02)
    salvar("lata_chao", lata, pico=0.55)
    n = int(0.45 * SR)
    papel = hp(ruido(n), 2000) * (rng.random(n) < 0.08) + bp(ruido(n), 1000, 6000) * 0.3
    papel = lp(papel, 9000) * np.sin(np.pi * np.linspace(0, 1, n)) ** 0.8
    salvar("papel_pipa", papel, pico=0.4)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    ui()
    ambiente()
    passos()
    veiculos()
    pipa()
