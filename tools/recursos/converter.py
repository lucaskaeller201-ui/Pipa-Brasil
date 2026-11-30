"""Converte os recursos baixados para o jogo (D-098). Roda dentro do Blender:
	blender -b -P tools/recursos/converter.py

- Personagens Rocketbox: FBX + texturas 4K -> GLB com texturas 1K (cabelo e
  cílios com recorte), e uma prévia renderizada para conferir.
- Árvores e arbustos Poly Haven: "cartões" (impostores) — a árvore de verdade
  fotografada de 4 lados com fundo transparente, numa imagem só.
- Coqueiros: GLB leve.
"""
import glob
import json
import math
import os
import shutil
import sys

import bpy
from mathutils import Vector

T = os.path.abspath("trabalho")
SAIDA = os.path.abspath("assets")
PREVIAS = os.path.abspath("previas")
os.makedirs(PREVIAS, exist_ok=True)
relatorio = []


def limpar():
	bpy.ops.wm.read_factory_settings(use_empty=True)


def caixa():
	mn = Vector((1e9, 1e9, 1e9))
	mx = -mn
	for o in bpy.context.scene.objects:
		if o.type != "MESH":
			continue
		for c in o.bound_box:
			w = o.matrix_world @ Vector(c)
			mn = Vector((min(mn.x, w.x), min(mn.y, w.y), min(mn.z, w.z)))
			mx = Vector((max(mx.x, w.x), max(mx.y, w.y), max(mx.z, w.z)))
	return mn, mx


def triangulos():
	n = 0
	for o in bpy.context.scene.objects:
		if o.type == "MESH":
			n += sum(len(p.vertices) - 2 for p in o.data.polygons)
	return n


def render(caminho, frente=Vector((0, -1, 0)), tam=(512, 768), transparente=False, orto=False, amostras=24):
	cena = bpy.context.scene
	cena.render.engine = "CYCLES"
	cena.cycles.device = "CPU"
	cena.cycles.samples = amostras
	cena.render.resolution_x, cena.render.resolution_y = tam
	cena.render.film_transparent = transparente
	cena.render.image_settings.file_format = "PNG"
	cena.render.image_settings.color_mode = "RGBA"
	if cena.world is None:
		cena.world = bpy.data.worlds.new("Mundo")
	cena.world.use_nodes = True
	bg = cena.world.node_tree.nodes.get("Background")
	bg.inputs[0].default_value = (0.55, 0.65, 0.8, 1)
	bg.inputs[1].default_value = 0.8
	mn, mx = caixa()
	centro = (mn + mx) / 2
	alto = mx.z - mn.z
	largo = max(mx.x - mn.x, mx.y - mn.y)
	for o in [o for o in cena.objects if o.type in ("CAMERA", "LIGHT")]:
		bpy.data.objects.remove(o)
	cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
	cena.collection.objects.link(cam)
	cena.camera = cam
	dist = max(alto, largo) * 2.2
	cam.location = centro - frente.normalized() * dist
	cam.rotation_euler = (-frente).to_track_quat("Z", "Y").to_euler()
	if orto:
		cam.data.type = "ORTHO"
		cam.data.ortho_scale = max(alto, largo) * 1.05
	else:
		cam.data.lens = 50 * dist / (max(alto, largo) * 1.4) * 0.9
	sol = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", "SUN"))
	sol.data.energy = 3.5
	sol.rotation_euler = (math.radians(50), 0, math.radians(30))
	cena.collection.objects.link(sol)
	cena.render.filepath = caminho
	bpy.ops.render.render(write_still=True)


# ---------------- personagens ----------------
def personagem(nome):
	limpar()
	pasta = os.path.join(T, "rocketbox/Assets/Avatars/Adults", nome)
	if "/" in nome:   # D-126: caminho completo (mulheres e crianças)
		pasta = os.path.join(T, "rocketbox", nome)
		nome = os.path.basename(nome)
	fbx = os.path.join(pasta, "Export", nome + ".fbx")
	tex = os.path.join(pasta, "Textures")
	bpy.ops.import_scene.fbx(filepath=fbx, use_image_search=False, automatic_bone_orientation=False)
	# texturas: aponta para Textures/ e reduz para 1K
	for img in bpy.data.images:
		base = os.path.basename(img.filepath.replace("\\", "/"))
		cand = os.path.join(tex, base)
		if not os.path.exists(cand):
			alt = [f for f in os.listdir(tex) if os.path.splitext(f)[0].lower() == os.path.splitext(base)[0].lower()]
			cand = os.path.join(tex, alt[0]) if alt else cand
		if os.path.exists(cand):
			img.filepath = cand
			img.reload()
		# D-103: 512 px (com 1K a memória de vídeo subiu 126 MB; no celular pesa)
		if img.size[0] > 512:
			img.scale(512, 512)
	# materiais: liga as fotos que o FBX não ligou; opacidade vira recorte
	fotos = {os.path.basename(f).lower(): f for f in glob.glob(os.path.join(tex, "*"))}
	for mat in bpy.data.materials:
		if not mat.use_nodes:
			continue
		nt = mat.node_tree
		bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
		if bsdf is None:
			continue
		# brilho especular por foto não vale o custo: sai (fica a rugosidade fixa)
		for n in list(nt.nodes):
			if n.type == "TEX_IMAGE" and n.image and "specular" in n.image.name.lower():
				nt.nodes.remove(n)
		for n in nt.nodes:
			if n.type == "TEX_IMAGE" and n.image and "opacity" in n.image.name.lower():
				nt.links.new(n.outputs["Color"], bsdf.inputs["Alpha"])
				mat.blend_method = "CLIP"
		# cor sem textura: procura uma foto pelo nome do material
		if not bsdf.inputs["Base Color"].is_linked:
			chave = mat.name.lower().split(".")[0]
			for k, f in fotos.items():
				if "color" in k and (chave in k or k.split("_")[0] in chave):
					img = bpy.data.images.load(f)
					if img.size[0] > 512:
						img.scale(512, 512)
					no = nt.nodes.new("ShaderNodeTexImage")
					no.image = img
					nt.links.new(no.outputs["Color"], bsdf.inputs["Base Color"])
					break
		if "Specular IOR Level" in bsdf.inputs:
			bsdf.inputs["Specular IOR Level"].default_value = 0.3
		bsdf.inputs["Roughness"].default_value = 0.7
	bone_info = bone_feito_na_cabeca()
	tris = triangulos()
	mn, mx = caixa()
	saida = os.path.join(SAIDA, "personagens", nome + ".glb")
	os.makedirs(os.path.dirname(saida), exist_ok=True)
	bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85,
		export_animations=False, export_apply=False, export_yup=True)
	ossos = [b.name for o in bpy.context.scene.objects if o.type == "ARMATURE" for b in o.data.bones]
	relatorio.append({"tipo": "personagem", "nome": nome, "bone": bone_info, "triangulos": tris, "altura": round(mx.z - mn.z, 3),
		"mb": round(os.path.getsize(saida) / 1e6, 2), "materiais": [m.name for m in bpy.data.materials],
		"ossos_exemplo": [b for b in ossos if any(k in b.lower() for k in ["upperarm", "forearm", "hand", "head", "spine", "toe", "foot", "clavicle"])][:30]})
	render(os.path.join(PREVIAS, "personagem_" + nome + ".png"))


def bone_feito_na_cabeca():
	"""D-112: boné medido na cabeça de cada personagem. Pega os vértices
	presos ao osso da cabeça (cabeça + cabelo), mede o alto do crânio e faz a
	copa e a aba nesse tamanho, presos ao osso da cabeça. Fica no GLB com o
	nome "bone_cap" (o jogo mostra ou esconde e pinta)."""
	import bmesh
	arm = next((o for o in bpy.context.scene.objects if o.type == "ARMATURE"), None)
	if arm is None:
		return None
	cab = next((b.name for b in arm.data.bones if b.name.lower().endswith("head")), None)
	if cab is None:
		return None
	pts = []
	for o in bpy.context.scene.objects:
		if o.type != "MESH" or cab not in o.vertex_groups:
			continue
		gi = o.vertex_groups[cab].index
		for v in o.data.vertices:
			for g in v.groups:
				if g.group == gi and g.weight > 0.5:
					pts.append(o.matrix_world @ v.co)
					break
	if len(pts) < 50:
		return None
	zmax = max(p.z for p in pts)
	# a borda do boné fica ~11 cm abaixo do alto da cabeça (acima das orelhas);
	# a largura é medida nessa altura, para a borda encostar no cabelo
	faixa = [p for p in pts if zmax - 0.12 < p.z < zmax - 0.09]
	if len(faixa) < 10:
		faixa = [p for p in pts if p.z > zmax - 0.13]
	cx = sum(p.x for p in faixa) / len(faixa)
	cy = sum(p.y for p in faixa) / len(faixa)
	base_z = zmax - 0.105
	# largura: tudo o que está acima da borda (cabelo junto), para nada vazar
	acima = [p for p in pts if p.z > base_z]
	rx = max(abs(p.x - cx) for p in acima) * 1.04 + 0.004
	ry = max(abs(p.y - cy) for p in acima) * 1.04 + 0.004
	altura = zmax - base_z + 0.008
	bm = bmesh.new()
	bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=1.0)
	bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -1e-4], context="VERTS")
	for v in bm.verts:
		v.co = Vector((cx + v.co.x * rx, cy + v.co.y * ry, base_z + v.co.z * altura))
	# aba para a frente (o personagem olha para -Y no Blender)
	aba = bmesh.ops.create_circle(bm, cap_ends=True, segments=20, radius=1.0)
	for v in aba["verts"]:
		x, y = v.co.x, v.co.y
		if y < 0.0:
			# metade da frente: a aba sai ~1,6× o raio, caindo um pouco na ponta
			v.co = Vector((cx + x * rx * 0.95, cy + y * ry * 1.6, base_z + 0.004 + 0.015 * y))
		else:
			# metade de trás: rente, escondida dentro da copa
			v.co = Vector((cx + x * rx * 0.95, cy + y * ry * 0.9, base_z + 0.004))
	me = bpy.data.meshes.new("bone_cap")
	bm.to_mesh(me)
	bm.free()
	ob = bpy.data.objects.new("bone_cap", me)
	bpy.context.scene.collection.objects.link(ob)
	mat = bpy.data.materials.new("bone_tecido")
	mat.use_nodes = True
	b = mat.node_tree.nodes.get("Principled BSDF")
	b.inputs["Base Color"].default_value = (0.1, 0.25, 0.7, 1.0)
	b.inputs["Roughness"].default_value = 0.85
	me.materials.append(mat)
	for f in me.polygons:
		f.use_smooth = True
	mundo = ob.matrix_world.copy()
	ob.parent = arm
	ob.parent_type = "BONE"
	ob.parent_bone = cab
	ob.matrix_world = mundo
	return {"rx": round(rx, 3), "ry": round(ry, 3), "topo": round(zmax, 3), "pontos": len(pts)}


# ---------------- árvores (cartões) ----------------
def arvore(nome):
	limpar()
	pasta = os.path.join(T, "polyhaven", nome)
	bpy.ops.import_scene.gltf(filepath=os.path.join(pasta, nome + ".gltf"))
	tris = triangulos()
	mn, mx = caixa()
	imagens = []
	for k in range(4):
		a = math.radians(k * 90.0)
		f = os.path.join(PREVIAS, "_lado_%s_%d.png" % (nome, k))
		render(f, frente=Vector((math.sin(a), -math.cos(a), 0.0)), tam=(512, 512), transparente=True, orto=True, amostras=32)
		imagens.append(f)
	# junta os 4 lados numa imagem 2048x512
	atlas = bpy.data.images.new("atlas", 2048, 512, alpha=True)
	px = [0.0] * (2048 * 512 * 4)
	for k, f in enumerate(imagens):
		im = bpy.data.images.load(f)
		p = list(im.pixels)
		for y in range(512):
			o = (y * 2048 + k * 512) * 4
			px[o:o + 512 * 4] = p[y * 512 * 4:(y + 1) * 512 * 4]
	atlas.pixels = px
	saida = os.path.join(SAIDA, "vegetacao", nome + "_cartoes.png")
	os.makedirs(os.path.dirname(saida), exist_ok=True)
	atlas.filepath_raw = saida
	atlas.file_format = "PNG"
	atlas.save()
	relatorio.append({"tipo": "arvore", "nome": nome, "triangulos_original": tris, "altura": round(mx.z - mn.z, 2),
		"largura": round(max(mx.x - mn.x, mx.y - mn.y), 2), "mb": round(os.path.getsize(saida) / 1e6, 2)})
	shutil.copy(imagens[0], os.path.join(PREVIAS, "arvore_" + nome + ".png"))


# ---------------- árvores de perto (D-111) ----------------
def _eh_folha(o):
	for slot in o.material_slots:
		m = slot.material
		if m is None:
			continue
		n = m.name.lower()
		if any(k in n for k in ("leaf", "leaves", "foliage", "folha", "twig")):
			return True
		if m.use_nodes:
			b = next((x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"), None)
			if b is not None and b.inputs["Alpha"].is_linked:
				return True
	return False


def arvore_perto(nome):
	"""Tronco de verdade (reduzido) + copa em cartões de 8 lados (512 px cada).
	Grava <nome>_tronco.glb, <nome>_copa.png (4x2 vistas) e as medidas em
	arvores_perto.json (eixos do Godot: y para cima)."""
	limpar()
	pasta = os.path.join(T, "polyhaven", nome)
	bpy.ops.import_scene.gltf(filepath=os.path.join(pasta, nome + ".gltf"))
	malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
	# tira os pais e aplica as transformações (tudo em coordenadas do mundo)
	bpy.ops.object.select_all(action="DESELECT")
	for o in malhas:
		o.select_set(True)
	bpy.context.view_layer.objects.active = malhas[0]
	bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	# casca e folhas vêm num objeto só, com materiais diferentes: separa
	for o in malhas:
		if len(o.material_slots) > 1:
			bpy.ops.object.select_all(action="DESELECT")
			o.select_set(True)
			bpy.context.view_layer.objects.active = o
			bpy.ops.object.mode_set(mode="EDIT")
			bpy.ops.mesh.separate(type="MATERIAL")
			bpy.ops.object.mode_set(mode="OBJECT")
	malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
	for o in malhas:
		# depois de separar, cada pedaço fica só com o material que usa
		usados = {p.material_index for p in o.data.polygons}
		if len(usados) == 1 and len(o.material_slots) > 1:
			m = o.material_slots[list(usados)[0]].material
			o.data.materials.clear()
			o.data.materials.append(m)
			for p in o.data.polygons:
				p.material_index = 0
	info_mats = {o.name: [sl.material.name for sl in o.material_slots if sl.material] for o in malhas}
	folhas = [o for o in malhas if _eh_folha(o)]
	tronco = [o for o in malhas if o not in folhas]
	info = {"folhas_obj": [o.name for o in folhas], "tronco_obj": [o.name for o in tronco], "materiais": info_mats}
	# pé do tronco (mais baixo) — referência de tudo
	mn, mx = caixa()
	base = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
	if tronco:
		pts = [o.matrix_world @ v.co for o in tronco for v in o.data.vertices]
		baixos = [p for p in pts if p.z < mn.z + 0.15 * (mx.z - mn.z)]
		if baixos:
			base = Vector((sum(p.x for p in baixos) / len(baixos), sum(p.y for p in baixos) / len(baixos), mn.z))
		# junta, reduz e exporta o tronco
		bpy.ops.object.select_all(action="DESELECT")
		for o in tronco:
			o.select_set(True)
		bpy.context.view_layer.objects.active = tronco[0]
		if len(tronco) > 1:
			bpy.ops.object.join()
		tr = bpy.context.view_layer.objects.active
		n = sum(len(p.vertices) - 2 for p in tr.data.polygons)
		alvo = 2500
		if n > alvo:
			mod = tr.modifiers.new("reduz", "DECIMATE")
			mod.ratio = alvo / n
			bpy.ops.object.modifier_apply(modifier=mod.name)
		for img in bpy.data.images:
			if img.size[0] > 512:
				img.scale(512, 512)
		tr.location -= base
		bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
		saida = os.path.join(SAIDA, "vegetacao", nome + "_tronco.glb")
		bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=85, export_yup=True)
		info["tronco_triangulos"] = sum(len(p.vertices) - 2 for p in tr.data.polygons)
		info["tronco_mb"] = round(os.path.getsize(saida) / 1e6, 2)
		bpy.data.objects.remove(tr)
		for o in folhas:
			o.location -= base
	else:
		for o in folhas:
			o.location -= base
	bpy.context.view_layer.update()
	# copa: 8 vistas de 512 px, fundo transparente
	fmn, fmx = caixa()
	centro = (fmn + fmx) / 2
	lado = max(fmx.x - fmn.x, fmx.y - fmn.y, fmx.z - fmn.z) * 1.05
	vistas = []
	for k in range(8):
		a = math.radians(k * 45.0)
		f = os.path.join(PREVIAS, "_copa_%s_%d.png" % (nome, k))
		render(f, frente=Vector((math.sin(a), -math.cos(a), 0.0)), tam=(512, 512), transparente=True, orto=True, amostras=32)
		vistas.append(f)
	atlas = bpy.data.images.new("copa", 2048, 1024, alpha=True)
	px = [0.0] * (2048 * 1024 * 4)
	for k, f in enumerate(vistas):
		im = bpy.data.images.load(f)
		p = list(im.pixels)
		col, lin = k % 4, 1 - k // 4   # vista 0 na linha de cima da imagem
		for y in range(512):
			o = ((lin * 512 + y) * 2048 + col * 512) * 4
			px[o:o + 512 * 4] = p[y * 512 * 4:(y + 1) * 512 * 4]
	atlas.pixels = px
	saida = os.path.join(SAIDA, "vegetacao", nome + "_copa.png")
	atlas.filepath_raw = saida
	atlas.file_format = "PNG"
	atlas.save()
	shutil.copy(vistas[0], os.path.join(PREVIAS, "copa_" + nome + ".png"))
	# Blender (x, y, z) -> Godot (x, z, -y); o render ortográfico enquadra o
	# centro da caixa das folhas num quadrado de "lado"
	info.update({"altura": round(fmx.z, 3), "lado": round(lado, 3),
		"centro": [round(centro.x, 3), round(centro.z, 3), round(-centro.y, 3)],
		"copa_mb": round(os.path.getsize(saida) / 1e6, 2)})
	medidas[nome] = info
	relatorio.append(dict({"tipo": "arvore_perto", "nome": nome}, **info))


medidas = {}


def texturas_arm():
	"""D-113: oclusão (R) e rugosidade (G) das texturas, em 512 px."""
	os.makedirs(os.path.join(SAIDA, "texturas"), exist_ok=True)
	for f in sorted(glob.glob(os.path.join(T, "arm", "*_arm.jpg"))):
		img = bpy.data.images.load(f)
		if img.size[0] > 512:
			img.scale(512, 512)
		img.filepath_raw = os.path.join(SAIDA, "texturas", os.path.basename(f))
		img.file_format = "JPEG"
		img.save()
		relatorio.append({"tipo": "arm", "arquivo": os.path.basename(f)})


# ---------------- coqueiros ----------------
def coqueiros():
	cand = [f for f in glob.glob(os.path.join(T, "coqueiros", "**", "*"), recursive=True) if f.lower().endswith((".fbx", ".obj", ".dae", ".blend"))]
	relatorio.append({"tipo": "coqueiros_arquivos", "arquivos": [os.path.relpath(f, T) for f in cand]})
	if not cand:
		return
	# os FBX deste pacote são da versão 6100 (o Blender lê só 7100+): usa os OBJ
	objs = sorted(f for f in cand if f.lower().endswith(".obj"))
	relatorio.append({"tipo": "coqueiros_lidos", "arquivos": [os.path.basename(f) for f in objs]})
	limpar()
	for k, f in enumerate(objs):
		bpy.ops.wm.obj_import(filepath=f, forward_axis="NEGATIVE_Z", up_axis="Y")
		for o in bpy.context.selected_objects:
			# o pacote vem em centímetros (2,16 m de altura = 216): ~8,5 m no jogo
			o.scale = (0.04, 0.04, 0.04)
			o.location = (o.location.x * 0.04 + k * 9.0, o.location.y * 0.04, o.location.z * 0.04)
			o.name = os.path.splitext(os.path.basename(f))[0] + "_" + o.name
	f = objs[0] if objs else cand[0]
	for img in bpy.data.images:
		base = os.path.basename(img.filepath.replace("\\", "/"))
		achado = glob.glob(os.path.join(T, "coqueiros", "**", base), recursive=True)
		if achado:
			img.filepath = achado[0]
			img.reload()
		if img.size[0] > 1024:
			img.scale(1024, 1024)
	dif = glob.glob(os.path.join(T, "coqueiros", "**", "diffuse.tga"), recursive=True)
	# os OBJ vêm sem .mtl: um material só, com a textura do pacote, em todos
	palma = bpy.data.materials.new("palma")
	for o in bpy.context.scene.objects:
		if o.type == "MESH":
			o.data.materials.clear()
			o.data.materials.append(palma)
	relatorio.append({"tipo": "coqueiros_textura", "difusa": dif, "materiais": [m.name for m in bpy.data.materials]})
	for mat in [palma]:
		mat.use_nodes = True
		nt = mat.node_tree
		bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
		if bsdf is not None and dif:
			for l in list(bsdf.inputs["Base Color"].links) + list(bsdf.inputs["Alpha"].links):
				nt.links.remove(l)
			img = bpy.data.images.load(dif[0])
			if img.size[0] > 1024:
				img.scale(1024, 1024)
			no = nt.nodes.new("ShaderNodeTexImage")
			no.image = img
			nt.links.new(no.outputs["Color"], bsdf.inputs["Base Color"])
			nt.links.new(no.outputs["Alpha"], bsdf.inputs["Alpha"])
		mat.blend_method = "CLIP"
		if bsdf is not None:
			bsdf.inputs["Roughness"].default_value = 0.8
	saida = os.path.join(SAIDA, "vegetacao", "coqueiros.glb")
	bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", export_image_format="AUTO", export_apply=True, export_yup=True)
	mn, mx = caixa()
	relatorio.append({"tipo": "coqueiros", "fonte": os.path.relpath(f, T), "triangulos": triangulos(), "altura": round(mx.z - mn.z, 2),
		"objetos": [o.name for o in bpy.context.scene.objects if o.type == "MESH"], "mb": round(os.path.getsize(saida) / 1e6, 2)})
	render(os.path.join(PREVIAS, "coqueiros.png"), tam=(768, 512))


# ---------------- Sketchfab (só existe se a chave estava nos segredos) ----------------
def sketchfab(nome):
	limpar()
	pasta = os.path.join(T, "sketchfab", nome)
	gltf = glob.glob(os.path.join(pasta, "**", "*.gltf"), recursive=True)
	if not gltf:
		return
	bpy.ops.import_scene.gltf(filepath=gltf[0])
	# D-114: texturas pelo uso (memória de vídeo no celular): mãos 1024,
	# casas 512, peças pequenas da favela modular 256
	lim = 1024 if nome.startswith("maos") else (256 if nome == "favela_modular" else 512)
	for img in bpy.data.images:
		if img.size[0] > lim:
			img.scale(lim, max(1, int(lim * img.size[1] / img.size[0])))
	if not nome.startswith("maos"):
		# casas e coqueiros: pé no chão e no meio (origem = centro da base)
		mn, mx = caixa()
		raiz = bpy.data.objects.new("raiz", None)
		bpy.context.scene.collection.objects.link(raiz)
		for o in list(bpy.context.scene.objects):
			if o.parent is None and o is not raiz:
				o.parent = raiz
		raiz.location = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))
		bpy.context.view_layer.update()
		mn, mx = caixa()
		# Godot: largura x, altura y, fundo z
		medidas_sk[nome] = [round(mx.x - mn.x, 3), round(mx.z - mn.z, 3), round(mx.y - mn.y, 3)]
	else:
		# mãos: lista os ossos com a posição no mundo (para encaixar no jogo)
		arm = next((o for o in bpy.context.scene.objects if o.type == "ARMATURE"), None)
		if arm is not None:
			ossos = {b.name: [round(v, 3) for v in (arm.matrix_world @ b.head_local)] + [round(v, 3) for v in (arm.matrix_world @ b.tail_local)] for b in arm.data.bones}
			json.dump({"ossos": ossos, "pais": {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}},
				open(os.path.join(PREVIAS, "maos_a_ossos.json"), "w"), indent=1)
		for k, frente in enumerate([Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((1, 0, 0))]):
			render(os.path.join(PREVIAS, "maos_a_vista%d.png" % k), frente=frente, tam=(768, 512))
	saida = os.path.join(SAIDA, "sketchfab", nome + ".glb")
	os.makedirs(os.path.dirname(saida), exist_ok=True)
	bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85, export_yup=True)
	mn, mx = caixa()
	relatorio.append({"tipo": "sketchfab", "nome": nome, "triangulos": triangulos(), "tamanho": [round(v, 2) for v in (mx - mn)],
		"mb": round(os.path.getsize(saida) / 1e6, 2)})
	render(os.path.join(PREVIAS, "sketchfab_" + nome + ".png"), tam=(768, 512))


medidas_sk = {}
for n in sorted(os.listdir(os.path.join(T, "sketchfab"))) if os.path.isdir(os.path.join(T, "sketchfab")) else []:
	try:
		sketchfab(n)
	except Exception as e:
		relatorio.append({"erro": str(e), "etapa": "sketchfab", "args": n})
if medidas_sk:
	os.makedirs(os.path.join(SAIDA, "sketchfab"), exist_ok=True)
	json.dump(medidas_sk, open(os.path.join(SAIDA, "sketchfab", "medidas.json"), "w"), indent=1)
if os.path.exists(os.path.join(T, "sketchfab_creditos.md")):
	os.makedirs(os.path.join(SAIDA, "sketchfab"), exist_ok=True)
	shutil.copy(os.path.join(T, "sketchfab_creditos.md"), os.path.join(SAIDA, "sketchfab", "CREDITOS.md"))

PEDESTRES = json.load(open(os.path.join(T, "pedestres.json"))) if os.path.exists(os.path.join(T, "pedestres.json")) else []
for etapa, args in [(personagem, n) for n in ["Male_Adult_01", "Male_Adult_17", "Male_Adult_04", "Male_Adult_16", "Male_Adult_09", "Male_Adult_11", "Male_Adult_20"] + PEDESTRES] + \
		[(arvore, n) for n in ["island_tree_01", "tree_small_02", "jacaranda_tree"]] + \
		[(arvore_perto, n) for n in ["island_tree_01", "tree_small_02"]] + [(coqueiros, None), (texturas_arm, None)]:
	try:
		etapa(args) if args is not None else etapa()
	except Exception as e:
		import traceback
		relatorio.append({"erro": str(e), "etapa": etapa.__name__, "args": args, "trace": traceback.format_exc()[-1500:]})
json.dump(relatorio, open(os.path.join(PREVIAS, "relatorio.json"), "w"), indent=1, ensure_ascii=False)
if medidas:
	json.dump(medidas, open(os.path.join(SAIDA, "vegetacao", "arvores_perto.json"), "w"), indent=1, ensure_ascii=False)
print(json.dumps(relatorio, indent=1, ensure_ascii=False))
