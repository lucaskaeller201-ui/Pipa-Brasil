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


# ---------------- pipa: seda no vento (D-148) ----------------
# Regra desta seção: nada de transiente. Tudo é ruído filtrado com volume
# modulado por sinais lentos e suaves (passa-baixa), envelopes com ataque de
# pelo menos 60 ms (meio cosseno). Nada de onda com tom fixo, de estalo, de
# batida, de clique ou de seno puro (soava como tiro, panela, metal ou motor).

def suave(n, corte_hz, semente_extra=0.0):
    """sinal aleatório lento e liso entre 0 e 1 (ruído passado num passa-baixa
    de 4ª ordem): serve de "mão do vento" mexendo no volume, sem degrau"""
    x = signal.sosfiltfilt(signal.butter(4, corte_hz, btype="low", fs=SR, output="sos"), ruido(n))
    x = (x - x.min()) / (x.max() - x.min() + 1e-12)
    return x


def subida(n, ataque, queda):
    """envelope liso: sobe em meio cosseno (ataque s), segura e desce em meio
    cosseno (queda s) — sem começo nem fim abrupto"""
    e = np.ones(n)
    a = max(1, int(ataque * SR))
    q = max(1, int(queda * SR))
    e[:a] = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
    e[-q:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, q))
    return e


def seda_no_vento(n, agito=1.0):
    """papel de seda fino vibrando na brisa: chiado leve (700 Hz–6 kHz,
    caindo para os agudos) que ondula devagar (0,5–2 Hz) e treme de leve
    (6–14 Hz, sem batida: a modulação é lisa). agito > 1 = mais vento."""
    base = lp(bp(rosa(n), 700, 6500, 2), 3200, 1)
    brilho = bp(ruido(n), 2500, 7000, 2) * 0.25
    onda = 0.35 + 0.65 * suave(n, 1.2) ** 1.3            # a brisa indo e vindo
    tremor = 1.0 + 0.35 * agito * (suave(n, 11.0) - 0.5)  # o papel tremendo, liso
    return (base + brilho * (0.6 + 0.4 * onda)) * onda * tremor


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


# ---------------- D-150: passarinhos de gaiola ----------------
def gaiola():
    """cantos (feitos por síntese, inspirados no jeito de cada espécie):
    trinca-ferro (assobios fortes e melodiosos), coleiro (trinado rápido),
    tiziu (o "ti-ziu!" curto do pulinho) e chorão (assobios descendo)."""
    def nota(f0, f1, d, vib=0.0, harm=0.15, curva=1.0):
        t = t_(d)
        x = np.linspace(0, 1, len(t)) ** curva
        f = f0 + (f1 - f0) * x + vib * np.sin(2 * np.pi * 28 * t) * f0 * 0.02
        fase = 2 * np.pi * np.cumsum(f) / SR
        return (np.sin(fase) + harm * np.sin(2 * fase) + 0.05 * np.sin(3 * fase)) * np.sin(np.pi * np.linspace(0, 1, len(t))) ** 0.6

    def frase(partes):
        out = []
        for p, pausa in partes:
            out.append(p)
            out.append(np.zeros(int(pausa * SR)))
        return np.concatenate(out)

    def eco(x):
        # um pouquinho de rua (reflexo curto nas paredes)
        y = x.copy()
        for atraso, g in [(0.045, 0.18), (0.09, 0.08)]:
            k = int(atraso * SR)
            y[k:] += x[:-k] * g
        return y

    for v in range(3):
        b = 1.0 + 0.06 * v
        trinca = frase([(nota(1800 * b, 2600 * b, 0.16, 1), 0.05), (nota(2900 * b, 2200 * b, 0.12, 1), 0.04),
                        (nota(2100 * b, 3100 * b, 0.1, 1), 0.06), (nota(3300 * b, 2500 * b, 0.22, 1, 0.25), 0.08),
                        (nota(2400 * b, 2400 * b, 0.08), 0.03), (nota(2600 * b, 1900 * b, 0.25, 1, 0.2, 0.6), 0.3)])
        salvar("canto_trinca_ferro_%d" % (v + 1), eco(trinca), pico=0.5)
        trino = frase([(nota(4200 * b, 5200 * b, 0.035, 0, 0.3), 0.018) for _ in range(10 + 3 * v)]
                      + [(nota(5400 * b, 3800 * b, 0.12, 1, 0.2), 0.05), (nota(3900 * b, 4800 * b, 0.09), 0.3)])
        salvar("canto_coleiro_%d" % (v + 1), eco(trino), pico=0.45)
        tiziu = frase([(nota(4500 * b, 6200 * b, 0.07, 0, 0.35), 0.03), (nota(6400 * b, 3600 * b, 0.11, 0, 0.3, 0.5), 0.6)] * 2)
        salvar("canto_tiziu_%d" % (v + 1), eco(tiziu), pico=0.4)
        chorao = frase([(nota(3600 * b, 3100 * b, 0.2, 0, 0.1), 0.06), (nota(3200 * b, 2700 * b, 0.2, 0, 0.1), 0.06),
                        (nota(2900 * b, 2300 * b, 0.28, 1, 0.1), 0.3)])
        salvar("canto_chorao_%d" % (v + 1), eco(chorao), pico=0.45)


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
    """D-148: identidade da pipa de seda (pedido do Lucas): tudo sutil, sem
    batida, estalo, tom metálico ou explosão. Cada comportamento num arquivo."""
    # A. seda no vento (laço): a pipa voando, só a brisa no papel
    d = 8.0
    n = int((d + 0.8) * SR)
    salvar("pipa_ronco_loop", laco(seda_no_vento(n, 1.0), 0.8), pico=0.5)
    # B. ar passando quando a pipa gira ou anda rápido (laço): sopro macio
    n = int((d + 0.8) * SR)
    sopro = lp(bp(rosa(n), 300, 3000, 2), 1800, 1) * (0.5 + 0.5 * suave(n, 0.8))
    salvar("pipa_ar_loop", laco(0.35 * sopro + seda_no_vento(n, 1.8), 0.8), pico=0.5)   # D-149: mais seda que sopro
    # C. linha esticada (laço): ressonância finíssima, quase só ar agudo
    n = int((d + 0.8) * SR)
    fio = bp(ruido(n), 3200, 6800, 2) * (0.55 + 0.45 * suave(n, 0.7)) + 0.3 * bp(ruido(n), 5000, 9000, 2) * suave(n, 2.0)
    salvar("linha_zunido_loop", laco(fio, 0.8), pico=0.3)
    # D. linha deslizando nos dedos (laço): atrito fino e liso
    n = int((4.0 + 0.6) * SR)
    atrito = bp(rosa(n), 1800, 7500, 2) * (0.6 + 0.4 * suave(n, 6.0))
    salvar("linha_puxando_loop", laco(lp(atrito, 7000), 0.6), pico=0.3)
    # linha saindo da lata ao mandar (laço): sussurro do fio correndo, sem
    # clique de metal
    n = int((4.0 + 0.6) * SR)
    corre = lp(bp(rosa(n), 900, 5000, 2), 3500, 1) * (0.7 + 0.3 * suave(n, 4.0))
    salvar("lata_girando_loop", laco(corre, 0.6), pico=0.3)
    # E. puxão/desbicada: o ar passando pela pipa que vira (sobe e some liso)
    n = int(0.9 * SR)
    tt = np.arange(n) / SR
    x = rosa(n + 4096)
    y = np.zeros(n)
    for i in range(0, n, 512):
        f = 900 + 900 * np.sin(np.pi * i / n)
        y[i:i + 512] = bp(x[i:i + 512 + 4096], f * 0.6, f * 1.8)[-len(y[i:i + 512]):]
    y = y + 0.5 * seda_no_vento(n, 1.8)
    salvar("desbicar", lp(y, 6000) * subida(n, 0.12, 0.45), pico=0.45)
    # rajada pegando na pipa: a seda vai se agitando e o ar cresce, liso
    n = int(2.6 * SR)
    agita = seda_no_vento(n, 2.2) * (1.0 + 1.2 * np.sin(np.pi * np.arange(n) / n) ** 2)
    ar = lp(bp(rosa(n), 250, 2500, 2), 1600, 1) * np.sin(np.pi * np.arange(n) / n) ** 1.5
    salvar("pipa_rajada", (0.7 * agita + 0.6 * ar) * subida(n, 0.4, 0.9), pico=0.55)
    # corte: a linha solta, a pipa vai embora com o papel tremulando, sumindo
    n = int(1.4 * SR)
    solta = seda_no_vento(n, 1.5) * np.exp(-np.arange(n) / SR / 0.6) + 0.5 * lp(bp(rosa(n), 600, 3000, 2), 2000, 1) * np.exp(-np.arange(n) / SR / 0.25)
    salvar("linha_corte", solta * subida(n, 0.06, 0.5), pico=0.45)
    # lata posta no chão: lata de verdade, mas abafada e baixinha
    n = int(0.5 * SR)
    tt = np.arange(n) / SR
    lata = sum(a * np.sin(2 * np.pi * f * tt) * np.exp(-tt / dd) for a, f, dd in [(1, 900, 0.05), (0.5, 1500, 0.03), (0.6, 320, 0.05)])
    lata = lp(lata * 0.3 + lp(ruido(n), 400) * env(n, 0.004, 0.03), 2500) * subida(n, 0.004, 0.2)
    salvar("lata_chao", lata, pico=0.35)
    # papel da pipa na mão: um farfalhar de seda, liso
    n = int(0.6 * SR)
    salvar("papel_pipa", seda_no_vento(n, 1.8) * subida(n, 0.08, 0.3), pico=0.35)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    ui()
    ambiente()
    passos()
    veiculos()
    pipa()
    gaiola()
    carretilha()   # D-194
    puxada()       # D-197
    catraca()      # D-213


# ---------------- D-194: tenteio e carretilha (pedido do Lucas) ----------------
# Medido num vídeo de referência (só a medida, nada copiado): o tenteio é um
# "fuip" de ruído com quase toda a energia entre 1,6 e 6,4 kHz, que sobe em
# ~25 ms, tem o pico em ~35 ms e cai a 10% em ~120 ms; o puxar é um "trrrr"
# de carretilha (ruído 1,6–6,4 kHz com cliques a cada ~28 ms) e o mandar
# linha, a carretilha girando rápido (cliques a cada ~10 ms).

def _clique(n_tot, pos, amp, dur=0.004):
    """um clique curto de catraca: rajada de ruído agudo com queda rápida"""
    m = int(dur * 3 * SR)
    c = bp(ruido(m + 256), 1800, 7000, 2)[256:] * np.exp(-np.arange(m) / SR / dur)
    y = np.zeros(n_tot)
    fim = min(n_tot, pos + m)
    y[pos:fim] += amp * c[:fim - pos]
    return y


def carretilha():
    for k in range(3):
        n = int(0.34 * SR)
        t = np.arange(n) / SR
        # o "fuip": ruído agudo com o centro subindo um pouco no começo
        x = 0.55 * bp(ruido(n), 1600, 3200, 2) + 0.3 * bp(ruido(n), 3200, 6400, 2) \
            + 0.6 * bp(ruido(n), 800, 1600, 2) + 0.5 * bp(ruido(n), 350, 800, 2) \
            + 0.25 * bp(ruido(n), 120, 350, 2) + 0.06 * bp(ruido(n), 6400, 9500, 2)
        x = lp(x, 6500, 2)
        brilho = 1.0 + 0.25 * np.clip(t / 0.05, 0, 1)
        a = int(0.025 * SR)
        e = np.exp(-np.maximum(t - 0.035, 0) / (0.045 + 0.008 * k))
        e[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
        e[a:int(0.035 * SR)] *= 1.0
        salvar("tenteio_%d" % (k + 1), x * brilho * e, pico=0.5)
    # D-197: a catraca ao puxar e a carretilha ao mandar linha saíram (o
    # Lucas não gostou); no lugar, a pipa puxada (puxada(), abaixo).
    # D-196: o Lucas pediu tirar os sons de vento antigos da pipa e fazer tudo
    # no estilo do "fuip" novo. Desbicar/puxão: um fuip mais cheio (mais
    # médios) e um pouco mais longo, com um segundo fuip curto logo atrás
    # (a pipa virando e o papel batendo no ar).
    def fuip(dur, queda, graves=1.0):
        n = int(dur * SR)
        t = np.arange(n) / SR
        x = 0.55 * bp(ruido(n), 1600, 3200, 2) + 0.3 * bp(ruido(n), 3200, 6400, 2) \
            + 0.6 * graves * bp(ruido(n), 800, 1600, 2) + 0.5 * graves * bp(ruido(n), 350, 800, 2) \
            + 0.25 * graves * bp(ruido(n), 120, 350, 2)
        x = lp(x, 6500, 2)
        a = int(0.025 * SR)
        e = np.exp(-np.maximum(t - 0.035, 0) / queda)
        e[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
        return x * e
    n = int(0.6 * SR)
    y = np.zeros(n)
    f1 = fuip(0.5, 0.075, 1.4)
    y[:len(f1)] += f1
    f2 = 0.55 * fuip(0.3, 0.04, 1.0)
    o = int(0.11 * SR)
    y[o:o + len(f2)] += f2[:n - o]
    salvar("desbicar", y, pico=0.55)
    # a pipa chegando na mão: um fuip curtinho e macio
    salvar("papel_pipa", fuip(0.25, 0.035, 1.2), pico=0.35)



# ---------------- D-197: a pipa sendo puxada (seda e plástico) ----------------
# Medido em dois áudios de referência que o Lucas mandou (só as medidas, nada
# copiado): pipa de SEDA puxada: um "fffuip" a cada ~0,5 s — incha em ~90 ms,
# pico curto, cai a 50% em 35 ms e a 25% em 75 ms, depois um rabo de ~0,2 do
# pico que some em ~0,3 s; energia em 4–8 kHz (centro ~4,4 kHz) com um ronco
# grave de vento (<500 Hz). Pipa de PLÁSTICO: um "chhrrr" crepitante a cada
# ~0,4 s, mais grave e largo (100 Hz–6 kHz, centro ~2,3 kHz), que sobe em
# ~150 ms e deixa um rabo crepitando (~0,3 do pico) por mais tempo; as duas
# tremem a ~6–9 Hz.

def _forma_puxada(n, incha, pico_t, cai1, rabo, cai2, tremor_hz=7.5, tremor=0.25):
    t = np.arange(n) / SR
    e = np.zeros(n)
    sobe = t < pico_t
    # incha devagar (meio cosseno) e dá o pico no fim
    u = np.clip(t / pico_t, 0, 1)
    e[sobe] = incha * (0.5 - 0.5 * np.cos(np.pi * u[sobe])) + (1 - incha) * u[sobe] ** 6
    d = t[~sobe] - pico_t
    e[~sobe] = (1 - rabo) * np.exp(-d / cai1) + rabo * np.exp(-d / cai2)
    # o tremor do papel batendo (só no rabo, de leve)
    fase = rng.random() * 6.28
    trem = 1.0 + tremor * np.sin(2 * np.pi * tremor_hz * t * (1 + 0.1 * rng.random()) + fase) * np.clip((t - pico_t) / 0.05, 0, 1)
    # o fim vai a zero sem estalo
    f = int(0.04 * SR)
    e[-f:] *= np.linspace(1, 0, f)
    return e * trem


def _crepitar(n, por_s, grao_ms):
    """trem de grãozinhos (o plástico estalando miudinho): ruído × pulsos"""
    g = np.zeros(n)
    p = 0.0
    while p < n / SR:
        i = int(p * SR)
        m = int(grao_ms / 1000 * 4 * SR)
        fim = min(n, i + m)
        g[i:fim] += (0.4 + 0.6 * rng.random()) * np.exp(-np.arange(fim - i) / SR / (grao_ms / 1000))
        p += rng.exponential(1.0 / por_s)
    return g


def puxada():
    # D-198: mais parecido com os áudios de referência: no pico o som é mais
    # agudo (centro ~5 kHz) e no rabo escurece (~3,5 kHz) na seda; o
    # plástico é mais escuro (centro ~2 kHz).
    for k in range(3):
        # seda
        n = int(0.62 * SR)
        t = np.arange(n) / SR
        pico_t = 0.085 + 0.01 * k
        claro = 0.8 * bp(ruido(n), 3800, 7000, 2) + 0.35 * bp(ruido(n), 2500, 3800, 2) \
            + 0.05 * bp(ruido(n), 7000, 10000, 2)
        escuro = 0.7 * bp(ruido(n), 2200, 4800, 2) + 0.45 * bp(ruido(n), 900, 2200, 2) \
            + 0.12 * bp(ruido(n), 4800, 7000, 2)
        w = np.where(t < pico_t, 0.1 + 0.9 * (t / pico_t) ** 2, np.exp(-np.maximum(t - pico_t - 0.08, 0) / 0.06))
        x = w * claro + (1 - w) * escuro
        ronco = lp(ruido(n), 300, 4) * 2.0
        e = _forma_puxada(n, 0.45, pico_t, 0.05, 0.22, 0.17 + 0.03 * k, 7.5, 0.35)
        y = (x + ronco * np.clip(e, 0, 1) ** 0.7) * e
        salvar("puxada_seda_%d" % (k + 1), y, pico=0.5)
        # plástico
        n = int(0.8 * SR)
        base = 0.7 * bp(ruido(n), 1000, 2800, 2) + 0.4 * bp(ruido(n), 2800, 6000, 2) \
            + 0.6 * bp(ruido(n), 400, 1000, 2) + 1.2 * bp(ruido(n), 100, 400, 2)
        cre = _crepitar(n, 48 + 6 * k, 3.0)
        x = base * (0.35 + 1.1 * cre)
        e = _forma_puxada(n, 0.6, 0.15 + 0.015 * k, 0.07, 0.32, 0.3 + 0.04 * k, 7.0, 0.3)
        salvar("puxada_plastico_%d" % (k + 1), lp(x, 7000, 2) * e, pico=0.5)



# ---------------- D-213: catraca da carretilha enrolando ----------------
# Medido em dois vídeos que o Lucas mandou (só as medidas, nada copiado): a
# carretilha enrolando faz cliques de catraca a cada ~12–30 ms (o tom sobe
# com a velocidade), com a energia em ~2,2–3 kHz. Aqui: 2 s de cliques a
# ~40 por segundo (o jogo muda a velocidade pelo tom), cada um uma rajada de
# ruído de 2–4,5 kHz com queda de ~3 ms e um "toc" de plástico em ~1,2 kHz.
# Baixo e seco, para não confundir com a pipa sendo puxada.

def catraca():
    # D-228: mais alta e mais "gostosa" (pedido do Lucas): cliques
    # regulares de metal (lingueta batendo nos dentes): estalo curto de 3–8 kHz,
    # um "tim" metálico de ~8 ms (3,4 e 5,1 kHz) e o "toc" do corpo de
    # plástico; um dente sim, outro não, um pouco mais forte. 80 cliques em 2 s
    # certinhos: o laço emenda sem cruzar (o ritmo não tropeça na emenda).
    rng = np.random.default_rng(228)
    n = int(2.0 * SR)
    y = np.zeros(n)
    m = int(0.03 * SR)
    tt = np.arange(m) / SR
    for k in range(80):
        p = int(k * n / 80)
        est = bp(ruido(m + 256), 3000, 8000, 2)[256:] * np.exp(-tt / 0.0015)
        tim = (np.sin(2 * np.pi * 3400 * tt) + 0.6 * np.sin(2 * np.pi * 5100 * tt)) * np.exp(-tt / 0.008) * 0.35
        toc = np.sin(2 * np.pi * (900 + rng.uniform(-30, 30)) * tt) * np.exp(-tt / 0.004) * 0.45
        c = (1.0 if k % 2 == 0 else 0.8) * rng.uniform(0.92, 1.0) * (est + tim + toc)
        idx = (p + np.arange(m)) % n   # a cauda do último volta para o começo
        y[idx] += c
    y = lp(y, 9000, 2)
    salvar("catraca_loop", y, pico=0.8)
