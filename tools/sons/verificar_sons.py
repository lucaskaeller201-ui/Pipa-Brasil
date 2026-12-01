#!/usr/bin/env python3
"""D-148: confere que os sons da pipa e da linha são suaves: sem transiente
(nada de tiro, estalo, batida), sem tom puro (nada de metal, motor, zumbido
elétrico) e sem ronco grave. Rode: python3 tools/sons/verificar_sons.py
Sai com código 1 se algum som for reprovado."""
import os, subprocess, sys
import numpy as np
from scipy import signal

SR = 44100
PASTA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sons")
PIPA = ["pipa_ronco_loop", "pipa_ar_loop", "linha_zunido_loop", "linha_puxando_loop", "lata_girando_loop",
        "desbicar", "pipa_rajada", "linha_corte", "papel_pipa"]
SUBIDA_MAX_DB = 9.0     # 5 ms contra os 50 ms de antes (ruído liso dá ~5 dB)
PICO_RMS_MAX = 6.0      # pico/RMS (pancada tem pico muito acima da média)
TOM_MAX_DB = 7.0        # nenhuma frequência isolada saltando do espectro
GRAVE_MAX = 0.12        # fração da energia abaixo de 200 Hz


def ler(nome):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(PASTA, nome + ".ogg"), "-ac", "1", "-ar", str(SR),
                          "-f", "s16le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16).astype(np.float64) / 32768.0


def medir(x):
    # transiente = os 5 ms de agora contra a média dos 50 ms de antes (um
    # tiro, um estalo ou uma batida saltam muito; a brisa sobe devagar)
    j = int(0.005 * SR)
    agora = np.sqrt(np.convolve(x ** 2, np.ones(j) / j, "valid")) + 1e-5
    k = int(0.050 * SR)
    antes = np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "valid")) + 1e-5
    a = 20 * np.log10(agora[k:k + len(antes)])
    b = 20 * np.log10(antes[:len(a)])
    ativo = a > a.max() - 30.0
    subida = np.max(np.where(ativo, a - b, -99.0))
    # pico contra o RMS da parte que soa (o rabo baixinho não conta)
    env = np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "same"))
    soa = env > env.max() * 0.25
    crista = np.max(np.abs(x)) / np.sqrt(np.mean(x[soa] ** 2))
    f, p = signal.welch(x, SR, nperseg=8192)
    pdb = 10 * np.log10(p + 1e-20)
    liso = signal.medfilt(pdb, 61)
    m = (f > 100) & (f < 10000)
    tom = np.max((pdb - liso)[m])
    grave = p[f < 200].sum() / p.sum()
    return subida, crista, tom, grave


def main():
    ruim = 0
    print("%-20s %9s %9s %9s %8s" % ("som", "subida", "pico/rms", "tom", "grave"))
    for n in PIPA:
        x = ler(n)
        s, c, t, g = medir(x)
        ok = s <= SUBIDA_MAX_DB and c <= PICO_RMS_MAX and t <= TOM_MAX_DB and g <= GRAVE_MAX
        ruim += 0 if ok else 1
        print("%-20s %7.1fdB %9.1f %7.1fdB %7.0f%% %s" % (n, s, c, t, g * 100, "ok" if ok else "REPROVADO"))
    sys.exit(1 if ruim else 0)


if __name__ == "__main__":
    main()
