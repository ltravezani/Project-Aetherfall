"""Reduz os monstros do Bestiary (Quaternius) para o jogo: só a cor base, em 1024 px, embutida no .glb.

Uso: python3 -I scripts/preparar_bestiary.py entrada.glb saida.glb   (precisa do ImageMagick)
O shader semi-anime não usa os mapas normal, ORM e emissivo.
"""
import json, struct, subprocess, sys

data = open(sys.argv[1], "rb").read()
size = struct.unpack("<I", data[12:16])[0]
doc = json.loads(data[20:20 + size])
binary = data[28 + size:]


def chunk(view):
    view = doc["bufferViews"][view]
    start = view.get("byteOffset", 0)
    return binary[start:start + view["byteLength"]]


colors = []
for material in doc["materials"]:
    pbr = material.get("pbrMetallicRoughness", {})
    texture = pbr.get("baseColorTexture")
    for unused in ("normalTexture", "occlusionTexture", "emissiveTexture", "emissiveFactor", "extensions"):
        material.pop(unused, None)
    pbr.pop("metallicRoughnessTexture", None)
    if texture is not None:
        image = doc["textures"][texture["index"]]["source"]
        if image not in colors:
            colors.append(image)
        pbr["baseColorTexture"] = {"index": colors.index(image)}
images = [subprocess.run(["magick", "-", "-resize", "1024x1024>", "png24:-"], input=chunk(doc["images"][i]["bufferView"]),
                         stdout=subprocess.PIPE, check=True).stdout for i in colors]

out, views, moved = bytearray(), [], {}


def add(payload, extra):
    out.extend(b"\0" * (-len(out) % 4))
    views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(payload), **extra})
    out.extend(payload)
    return len(views) - 1


for accessor in doc["accessors"]:
    old = accessor["bufferView"]
    if old not in moved:
        view = doc["bufferViews"][old]
        moved[old] = add(chunk(old), {k: view[k] for k in ("byteStride", "target") if k in view})
    accessor["bufferView"] = moved[old]
doc["images"] = [{"name": doc["images"][old].get("name", "cor"), "mimeType": "image/png", "bufferView": add(image, {})} for old, image in zip(colors, images)]
doc["textures"] = [{"source": i} for i in range(len(images))]
doc.pop("samplers", None)
for key in ("extensionsUsed", "extensionsRequired"):
    doc.pop(key, None)
doc["bufferViews"] = views
out.extend(b"\0" * (-len(out) % 4))
doc["buffers"] = [{"byteLength": len(out)}]
text = json.dumps(doc, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
with open(sys.argv[2], "wb") as file:
    file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
    file.write(struct.pack("<I4s", len(text), b"JSON") + text)
    file.write(struct.pack("<I4s", len(out), b"BIN\0") + out)
