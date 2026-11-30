#!/usr/bin/env python3
"""D-145: vozes das conversas na rua, faladas pela voz "faber" do Piper
(pt_BR; modelo MIT, gravações do conjunto CC0 da NabuCasa). Roda no CI
(.github/workflows/vozes.yml), que baixa o Piper e a voz.
Cada pessoa da conversa ganha um jeito de voz (mais grave, normal, mais aguda)
e um ritmo um pouco diferente. Saída: assets/sons/vozes/c<conversa>_<fala>.ogg
e assets/sons/vozes/conversas.json (quem fala e quanto dura)."""
import json, os, subprocess, sys, wave

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..", "..", "..")
SAIDA = os.path.join(RAIZ, "assets", "sons", "vozes")
MODELO = sys.argv[1] if len(sys.argv) > 1 else "pt_BR-faber-medium.onnx"
# (tom, velocidade da fala) por jeito de voz
JEITOS = [(0.92, 1.0), (1.0, 1.05), (1.22, 1.0), (1.32, 0.96)]

from piper import PiperVoice
VOZ = PiperVoice.load(MODELO)


def falar(texto, caminho, escala):
    """funciona com o piper-tts novo (synthesize_wav) e o antigo (synthesize)"""
    with wave.open(caminho, "wb") as w:
        if hasattr(VOZ, "synthesize_wav"):
            try:
                from piper import SynthesisConfig
                VOZ.synthesize_wav(texto, w, syn_config=SynthesisConfig(length_scale=escala))
            except ImportError:
                VOZ.synthesize_wav(texto, w)
        else:
            VOZ.synthesize(texto, w, length_scale=escala)


os.makedirs(SAIDA, exist_ok=True)
conversas = json.load(open(os.path.join(AQUI, "conversas.json"), encoding="utf-8"))
indice = []
for c, conv in enumerate(conversas):
    jeito = [c % len(JEITOS), (c * 3 + 1) % len(JEITOS)]
    if jeito[0] == jeito[1]:
        jeito[1] = (jeito[1] + 1) % len(JEITOS)
    falas = []
    for i, (quem, texto) in enumerate(conv):
        wav = os.path.join(SAIDA, "tmp.wav")
        tom, ritmo = JEITOS[jeito[quem]]
        falar(texto, wav, 1.0 / ritmo)
        nome = "c%02d_%02d.ogg" % (c, i)
        filtro = "rubberband=pitch=%.3f,highpass=f=90,lowpass=f=7500,loudnorm=I=-20:TP=-2" % tom
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-af", filtro, "-ar", "22050", "-ac", "1",
                        "-c:a", "libvorbis", "-q:a", "3", os.path.join(SAIDA, nome)], check=True)
        with wave.open(wav) as w:
            dur = w.getnframes() / w.getframerate()
        falas.append({"arquivo": nome, "quem": quem, "dur": round(dur, 2), "texto": texto})
        os.remove(wav)
    indice.append(falas)
    print("conversa", c, "ok")
json.dump(indice, open(os.path.join(SAIDA, "conversas.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
open(os.path.join(SAIDA, "LEIA-ME.txt"), "w", encoding="utf-8").write(
    "Vozes geradas com o Piper (https://github.com/rhasspy/piper, MIT), voz pt_BR faber medium\n"
    "(modelo MIT; conjunto de gravações CC0 da NabuCasa). Textos escritos para o PIPA BRASIL.\n")
