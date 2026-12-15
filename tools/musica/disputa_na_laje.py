# D-261: "Disputa na Laje", a música da partida do PIPA BRASIL.
# Composição original do projeto (Claude, a pedido do Lucas), CC0: violão,
# cavaquinho, marimba, baixo e percussão leve (ganzá, surdo, tamborim, agogô,
# palmas), 124 BPM, Mi menor. Tudo sintetizado aqui, sem amostras de ninguém.
#
# Gera um laço sem começo nem fim: já começa com todos tocando, o último
# compasso (Si7) cai no primeiro (Mi menor) e o eco do fim é somado ao começo.
#
# Uso: python3 tools/musica/disputa_na_laje.py saida.wav
#      (depois: ffmpeg -i saida.wav -c:a libvorbis -q:a 4 extras/musica/partida_disputa_na_laje.ogg)
import sys
import numpy as np, scipy.io.wavfile as wf, scipy.signal as ss
SR = 44100; BPM = 124.0
BEAT = 60 / BPM; BAR = 4 * BEAT; S16 = BEAT / 4
rng = np.random.default_rng(5)
N_BAR = 24
total = int(SR * BAR * (N_BAR + 2))
L = np.zeros(total); R = np.zeros(total)
def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def tt(d): return np.arange(int(d * SR)) / SR
def poe(sig, t0, vol, pan=0.0):
    i = max(0, int(t0 * SR)); j = min(total, i + len(sig)); s = sig[:j - i] * vol
    L[i:j] += s * (1 - pan); R[i:j] += s * (1 + pan)
def bp(x, lo, hi): return ss.sosfilt(ss.butter(2, [lo / (SR / 2), hi / (SR / 2)], 'band', output='sos'), x)
def hp(x, fc): return ss.sosfilt(ss.butter(2, fc / (SR / 2), 'high', output='sos'), x)

def pluck(m, dur, brilho=1.0, de=None):
    """corda dedilhada; de = nota de onde desliza (baixo)"""
    f = hz(m); t = tt(dur)
    if de is not None:
        fr = f + (hz(de) - f) * np.exp(-t / 0.05)
    else:
        fr = np.full_like(t, f)
    ph = 2 * np.pi * np.cumsum(fr) / SR
    y = np.zeros_like(t)
    for k in range(1, 15):
        if k * f > 10000: break
        y += (1 / k ** 1.2) * np.exp(-t * (2.0 + 0.5 * k * k * brilho)) * np.sin(k * ph + rng.uniform(0, 6))
    y *= np.minimum(1, t / 0.003) * np.minimum(1, (dur - t) / 0.03)
    return y / 3
def marimba(m, dur):
    f = hz(m); t = tt(dur)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + 0.25 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t * 14)
    y += 0.08 * np.sin(2 * np.pi * 10 * f * t) * np.exp(-t * 40)
    return y * np.minimum(1, t / 0.002)
def surdo(forte, aberto=True):
    t = tt(0.6 if aberto else 0.18); f = 55 + 35 * np.exp(-t * 18)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * (5 if aberto else 22))
    y += 0.25 * bp(rng.normal(0, 1, len(t)), 100, 900) * np.exp(-t * 60)
    return y * forte
def ganza(forte):
    t = tt(0.08); return hp(rng.normal(0, 1, len(t)), 5000) * np.exp(-t * 55) * np.minimum(1, t / 0.006) * forte
def tamborim(forte):
    t = tt(0.08)
    return (np.sin(2 * np.pi * 980 * t) * np.exp(-t * 70) + 0.5 * bp(rng.normal(0, 1, len(t)), 2500, 9000) * np.exp(-t * 90)) * forte
def agogo(alto, forte):
    t = tt(0.3); f = 820 if alto else 610
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 12)) * np.exp(-t * 9) * forte
def palma(forte):
    t = tt(0.2); y = np.zeros_like(t)
    for d in (0.0, 0.008, 0.016):
        i = int(d * SR); y[i:] += bp(rng.normal(0, 1, len(t) - i), 900, 3800) * np.exp(-np.arange(len(t) - i) / SR * (35 if d == 0.016 else 110))
    return y * forte

# acordes (violão) e frase de baixo de 1 compasso: (semicolcheia, nota, desliza_de, duração)
Em = [52, 55, 59, 64]; C = [48, 55, 60, 64]; D = [50, 57, 62, 66]; B7 = [47, 54, 57, 63]; Am = [45, 52, 57, 60]
prog = [Em, C, D, B7] * 2 + [Am, Em, B7, B7] + [Em, C, D, B7] * 2 + [Am, Em, B7, B7]
BAIXO = {
    'Em': [(0, 40, None, 3), (3, 40, None, 2), (6, 43, None, 2), (8, 45, 43, 3), (11, 47, None, 2), (14, 45, None, 2)],
    'C':  [(0, 36, None, 3), (3, 36, None, 2), (6, 40, None, 2), (8, 43, 40, 3), (11, 45, None, 2), (14, 43, None, 2)],
    'D':  [(0, 38, None, 3), (3, 38, None, 2), (6, 42, None, 2), (8, 45, 42, 3), (11, 47, None, 2), (14, 45, None, 2)],
    'B7': [(0, 35, None, 3), (3, 35, None, 2), (6, 39, None, 2), (8, 42, 39, 3), (11, 45, None, 2), (14, 47, 45, 2)],
    'Am': [(0, 45, None, 3), (3, 45, None, 2), (6, 48, None, 2), (8, 50, 48, 3), (11, 52, None, 2), (14, 50, None, 2)],
}
nome = {id(Em): 'Em', id(C): 'C', id(D): 'D', id(B7): 'B7', id(Am): 'Am'}
# melodia da marimba (pergunta) e do cavaco (resposta): (semicolcheia, nota, duração)
MAR = [[(0, 71, 3), (4, 74, 2), (6, 76, 4), (12, 74, 4)],
       [(0, 72, 3), (4, 71, 2), (6, 67, 6)],
       [(0, 69, 2), (2, 71, 2), (4, 74, 4), (8, 72, 2), (10, 71, 2), (12, 69, 4)],
       [(0, 66, 4), (4, 69, 2), (6, 71, 6)]]
CAV = [[(8, 83, 2), (10, 81, 2), (12, 79, 2), (14, 78, 2)],
       [(8, 79, 2), (10, 81, 2), (12, 83, 4)],
       [(8, 86, 2), (10, 84, 2), (12, 83, 2), (14, 81, 2)],
       [(8, 78, 2), (10, 81, 2), (12, 87, 2), (14, 86, 2)]]

for c, ac in enumerate(prog):
    t0 = c * BAR
    intro = False; tensao = 8 <= c < 12 or 20 <= c < 24; fimm = False
    # violão: acentos da batida (como na versão suave)
    for s in (0, 3, 6, 10, 12):
        for n, nota in enumerate(ac):
            poe(pluck(nota, S16 * 2.6, 0.7), t0 + s * S16 + n * 0.011, 0.2, -0.4)
    # ganzá em semicolcheias com balanço
    for s in range(16):
        poe(ganza(1.0 if s % 4 == 2 else (0.55 if s % 2 == 0 else 0.35)), t0 + s * S16 + (0.008 if s % 2 else 0), 0.22, 0.45)
    if intro:
        continue
    # baixo com a frase de cada acorde (deslizadas no meio)
    for (s, m, de, d) in BAIXO[nome[id(ac)]]:
        poe(pluck(m, d * S16 + 0.05, 0.3, de), t0 + s * S16, 0.7, 0.0)
    # percussão leve
    for b in range(4):
        poe(surdo(1.0 if b % 2 else 0.5, aberto=b % 2 == 1), t0 + b * BEAT, 0.3)
    poe(palma(1.0), t0 + BEAT, 0.14, 0.1); poe(palma(1.0), t0 + 3 * BEAT, 0.14, 0.1)
    for s in (0, 3, 6, 10, 13):
        poe(tamborim(0.8), t0 + s * S16, 0.09, 0.35)
    for s, alto in ((0, True), (6, False), (8, True), (14, False)):
        poe(agogo(alto, 0.5), t0 + s * S16, 0.05, 0.55)
    # pergunta (marimba) e resposta (cavaco)
    k = c % 4
    if not tensao and not fimm:
        for (s, n, d) in MAR[k]:
            poe(marimba(n, d * S16 + 0.4), t0 + s * S16, 0.34, 0.3)
    if c >= 4 and not fimm:
        for (s, n, d) in CAV[k]:
            poe(pluck(n, d * S16 + 0.15, 1.1), t0 + s * S16, 0.3, -0.15)
    if tensao:   # na tensão o cavaco faz frase inteira e a percussão cresce
        for (s, n, d) in [(0, 76, 2), (2, 79, 2), (4, 83, 3), (7, 81, 1)]:
            poe(pluck(n + (0 if (c - 8) % 12 < 2 else 2), d * S16 + 0.15, 1.1), t0 + s * S16, 0.3, -0.15)
        if c in (11, 23):
            for q in range(16):
                poe(tamborim(0.4 + 0.04 * q), t0 + q * S16, 0.12, 0.35)
ir_t = tt(1.0); ir = rng.normal(0, 1, len(ir_t)) * np.exp(-ir_t * 6)
ir = ss.sosfilt(ss.butter(1, 4500 / (SR / 2), output='sos'), ir); ir /= np.abs(ir).sum() / 30
L2 = L + 0.18 * ss.fftconvolve(L, ir)[:total]; R2 = R + 0.18 * ss.fftconvolve(R, ir)[:total]
laco = int(round(N_BAR * BAR * SR))
st = np.stack([L2, R2], 1)
st[:total - laco] += st[laco:].copy()    # o eco do fim entra no começo (laço sem emenda)
st = st[:laco]
st = np.tanh(st / np.abs(st).max() * 1.15) / np.tanh(1.15)
st *= 0.1 / np.sqrt((st ** 2).mean())    # média de -20 dB (um pouco abaixo das músicas do lobby)
st = np.clip(st, -0.98, 0.98)
wf.write(sys.argv[1] if len(sys.argv) > 1 else 'disputa_na_laje.wav', SR, (st * 32767).astype(np.int16))
print('ok', laco / SR, 's')
