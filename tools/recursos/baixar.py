#!/usr/bin/env python3
"""Baixa os recursos gratuitos aprovados (D-098). Roda no GitHub Actions.

- Personagens Microsoft Rocketbox (licença MIT), só os escolhidos.
- Árvores e arbustos do Poly Haven (CC0), glTF 1k.
- Coqueiros CC0 do OpenGameArt (Yughues).
Tudo vai para trabalho/ (não entra no repositório); o converter.py (Blender)
prepara as versões leves que entram no jogo.
"""
import json
import os
import shutil
import subprocess
import urllib.request

UA = {"User-Agent": "pipa-brasil-ci (recursos gratuitos)"}
T = "trabalho"
os.makedirs(T, exist_ok=True)

PERSONAGENS = ["Male_Adult_01", "Male_Adult_17", "Male_Adult_04", "Male_Adult_16", "Male_Adult_09", "Male_Adult_11", "Male_Adult_20"]
ARVORES = ["island_tree_01", "tree_small_02", "jacaranda_tree"]


def pegar(url, destino):
	os.makedirs(os.path.dirname(destino) or ".", exist_ok=True)
	with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=300) as r:
		open(destino, "wb").write(r.read())


# --- Rocketbox (git esparso: só as pastas dos escolhidos) ---
rb = os.path.join(T, "rocketbox")
if not os.path.exists(rb):
	subprocess.run(["git", "clone", "-q", "--depth", "1", "--filter=blob:none", "--sparse", "https://github.com/microsoft/Microsoft-Rocketbox", rb], check=True)
	subprocess.run(["git", "-C", rb, "sparse-checkout", "set"] + ["Assets/Avatars/Adults/" + p for p in PERSONAGENS] + ["LICENSE"], check=True)
for p in PERSONAGENS:
	pasta = os.path.join(rb, "Assets/Avatars/Adults", p)
	print(p, sorted(os.listdir(pasta)), sorted(os.listdir(os.path.join(pasta, "Textures"))))

# --- D-126: pedestres variados (mulheres e crianças do Rocketbox, MIT) ---
# a lista de pastas vem do próprio repositório (sem adivinhar nomes)
def pastas(rel):
	r = subprocess.run(["git", "-C", rb, "ls-tree", "-d", "--name-only", "HEAD", rel + "/"], capture_output=True, text=True)
	return [l.strip() for l in r.stdout.splitlines() if l.strip()]
adultos = pastas("Assets/Avatars/Adults")
mulheres = [a for a in adultos if os.path.basename(a).startswith("Female_Adult")]
criancas = pastas("Assets/Avatars/Children")
escolhidos = mulheres[:5:1] + criancas[:4]
print("pedestres escolhidos:", escolhidos)
if escolhidos:
	subprocess.run(["git", "-C", rb, "sparse-checkout", "add"] + escolhidos, check=True)
json.dump(escolhidos, open(os.path.join(T, "pedestres.json"), "w"))

# --- Poly Haven ---
for nome in ARVORES:
	arq = json.load(urllib.request.urlopen(urllib.request.Request("https://api.polyhaven.com/files/" + nome, headers=UA), timeout=60))
	g = arq["gltf"]["1k"]["gltf"]
	pasta = os.path.join(T, "polyhaven", nome)
	pegar(g["url"], os.path.join(pasta, nome + ".gltf"))
	for rel, inc in g.get("include", {}).items():
		pegar(inc["url"], os.path.join(pasta, rel))
	print("poly haven", nome, "ok")

# --- D-113: mapas de oclusão e rugosidade (arm) das texturas que já usamos ---
TEXTURAS_ARM = {"telha": "roof_tiles_14", "reboco": "plastered_wall", "tijolo": "red_brick_03",
	"piso": "floor_tiles_06", "concreto": "concrete_floor_02", "asfalto": "asphalt_02"}
for vaga, pid in TEXTURAS_ARM.items():
	try:
		arq = json.load(urllib.request.urlopen(urllib.request.Request("https://api.polyhaven.com/files/" + pid, headers=UA), timeout=60))
		pegar(arq["arm"]["1k"]["jpg"]["url"], os.path.join(T, "arm", vaga + "_arm.jpg"))
		print("arm", vaga, "ok")
	except Exception as e:
		print("arm", vaga, "erro", e)

# --- Coqueiros CC0 (Yughues, OpenGameArt) ---
try:
	pegar("https://opengameart.org/sites/default/files/PACK%20V3.7z", os.path.join(T, "coqueiros.7z"))
	subprocess.run(["7z", "x", "-y", "-o" + os.path.join(T, "coqueiros"), os.path.join(T, "coqueiros.7z")], check=True, stdout=subprocess.DEVNULL)
	for raiz, _, arqs in os.walk(os.path.join(T, "coqueiros")):
		for a in arqs:
			print("coqueiro:", os.path.join(raiz, a))
	print(open(os.path.join(T, "coqueiros", "readme.txt"), errors="replace").read()[:1500])
except Exception as e:
	print("coqueiros: erro", e)


# --- D-133: carros da Kenney (Car Kit, CC0): GLB prontos, com rodas separadas ---
try:
	import re, zipfile, io
	# procura o .zip na página da Kenney; se não achar, no OpenGameArt (mesmo pacote, CC0)
	links = []
	for pag, raiz_url in [("https://kenney.nl/assets/car-kit", "https://kenney.nl"),
			("https://opengameart.org/content/car-kit", "https://opengameart.org")]:
		try:
			html = urllib.request.urlopen(urllib.request.Request(pag, headers=UA), timeout=60).read().decode("utf-8", "ignore")
		except Exception as e2:
			print("kenney página falhou:", pag, e2)
			continue
		achou = [l for l in re.findall(r'["\']([^"\'\s]+?\.zip)["\']', html) if "car" in l.lower() and "toy" not in l.lower()]
		links += [l if l.startswith("http") else raiz_url + ("" if l.startswith("/") else "/") + l for l in achou]
	links.append("https://opengameart.org/sites/default/files/kenney_car-kit_3.1.zip")
	print("kenney car-kit links:", links[:4])
	dados = None
	for url in links:
		try:
			dados = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=300).read()
			zipfile.ZipFile(io.BytesIO(dados))
			print("kenney baixado de", url)
			break
		except Exception as e3:
			print("kenney link falhou:", url, e3)
			dados = None
	if dados:
		z = zipfile.ZipFile(io.BytesIO(dados))
		os.makedirs("assets/veiculos", exist_ok=True)
		quero = ["sedan-sports", "race", "hatchback-sports", "sedan", "taxi", "suv", "police", "van"]
		achados = []
		for nome in z.namelist():
			base = os.path.basename(nome)
			if base.lower().endswith(".glb") and os.path.splitext(base)[0] in quero:
				open(os.path.join("assets/veiculos", base), "wb").write(z.read(nome))
				achados.append(base)
			if base.lower() == "colormap.png" and "glb" in nome.lower():
				os.makedirs("assets/veiculos/Textures", exist_ok=True)
				open(os.path.join("assets/veiculos/Textures", base), "wb").write(z.read(nome))
		lic = [n for n in z.namelist() if os.path.basename(n).lower().startswith("license")]
		if lic:
			open("assets/veiculos/LICENSE_Kenney.txt", "wb").write(z.read(lic[0]))
		open("assets/veiculos/CREDITOS.md", "w").write("Carros: Car Kit, Kenney (www.kenney.nl), licença CC0.\n")
		print("kenney carros:", achados)
except Exception as e:
	print("kenney car-kit falhou:", e)
