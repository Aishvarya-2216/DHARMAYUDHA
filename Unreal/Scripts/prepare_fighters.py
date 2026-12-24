"""Adapt the Godot GLBs for Interchange without modifying either source rig."""
import json
import struct
from pathlib import Path

import numpy as np

PROJECT = Path(__file__).resolve().parents[1]
IDENTITY = np.eye(4)


def transform(node):
    if "matrix" in node:
        return np.array(node["matrix"]).reshape((4, 4), order="F")
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    rotation = np.array([
        [1 - 2*(y*y + z*z), 2*(x*y - z*w), 2*(x*z + y*w)],
        [2*(x*y + z*w), 1 - 2*(x*x + z*z), 2*(y*z - x*w)],
        [2*(x*z - y*w), 2*(y*z + x*w), 1 - 2*(x*x + y*y)],
    ])
    matrix = IDENTITY.copy()
    matrix[:3, :3] = rotation @ np.diag(node.get("scale", [1, 1, 1]))
    matrix[:3, 3] = node.get("translation", [0, 0, 0])
    return matrix


def prepare(source, destination):
    raw = source.read_bytes()
    json_size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + json_size])
    # Interchange's metadata reader expects string-valued asset extras.
    # Keep the attribution payload as JSON text in this derived import copy.
    extras = doc["asset"].get("extras", {})
    for key, value in extras.items():
        if isinstance(value, (list, dict)):
            extras[key] = json.dumps(value, ensure_ascii=False)
    binary = bytearray(raw[28 + json_size:])
    nodes, meshes = doc["nodes"], doc["meshes"]
    scene = doc["scenes"][0]["nodes"]
    skin = doc["skins"][0]
    joints = skin["joints"]
    parents = {child: i for i, node in enumerate(nodes) for child in node.get("children", [])}
    body = next(i for i in scene if "mesh" in nodes[i])
    root = next(i for i in scene if "Skeleton" in nodes[i]["name"])
    rama = source.name.startswith("Rama")
    attach = {i for i, node in enumerate(nodes) if node["name"] in {
        "Kodanda_Bow_Visibility", "Kodanda_Arrow_Visibility",
        "Kodanda_String_Upper", "Kodanda_String_Lower",
        "Crystal_Sword_Prototype_Visibility",
    }}
    for i in attach:
        if nodes[i].get("scale") == [0.0001] * 3:
            nodes[i]["scale"] = [1, 1, 1]

    def read(index, width, dtype="<f4"):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        dtype = np.dtype(dtype)
        return np.ndarray((accessor["count"], width), dtype, binary,
                          view.get("byteOffset", 0) + accessor.get("byteOffset", 0),
                          (view.get("byteStride", width * dtype.itemsize), dtype.itemsize)).copy()

    def append(data, kind, component, bounds=False):
        binary.extend(bytes(-len(binary) % 4))
        view = len(doc["bufferViews"])
        payload = data.tobytes()
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(payload)})
        binary.extend(payload)
        accessor = {"bufferView": view, "componentType": component, "count": len(data), "type": kind}
        if bounds:
            accessor.update(min=data.min(axis=0).tolist(), max=data.max(axis=0).tolist())
        doc["accessors"].append(accessor)
        return len(doc["accessors"]) - 1

    def world(i):
        return world(parents[i]) @ transform(nodes[i]) if i in parents else transform(nodes[i])

    inverse_binds = list(read(skin["inverseBindMatrices"], 16))
    needed = attach | {root}
    for i in attach:
        while i in parents and parents[i] not in joints:
            i = parents[i]
            needed.add(i)
    for i in sorted(needed):
        if i not in joints:
            joints.append(i)
            inverse_binds.append(np.linalg.inv(world(i)).flatten(order="F"))

    # Preserve GLB coordinates when placing the separate animated arrow and strings under the root.
    # An identity scene root keeps their original local animation keys valid.
    if rama:
        scene_root = len(nodes)
        children = [i for i in scene if i != body]
        nodes.append({"name": "FighterRoot", "children": children})
        joints.append(scene_root)
        inverse_binds.append(IDENTITY.flatten(order="F"))
        scene[:] = [scene_root, body]
    skin["inverseBindMatrices"] = append(np.array(inverse_binds, dtype="<f4"), "MAT4", 5126)

    combined = meshes[nodes[body]["mesh"]]["primitives"]
    for primitive in combined:
        attrs = primitive["attributes"]
        weights = read(attrs["WEIGHTS_0"], 4)
        weights /= weights.sum(axis=1, keepdims=True)
        attrs["WEIGHTS_0"] = append(weights, "VEC4", 5126)

    for i, node in enumerate(nodes):
        if i == body or "mesh" not in node:
            continue
        joint = i
        while joint not in attach and joint not in joints:
            joint = parents[joint]
        matrix = world(i)
        for primitive in meshes[node["mesh"]]["primitives"]:
            attrs = dict(primitive["attributes"])
            points = read(attrs["POSITION"], 3) @ matrix[:3, :3].T + matrix[:3, 3]
            attrs["POSITION"] = append(points.astype("<f4"), "VEC3", 5126, True)
            if "NORMAL" in attrs:
                n = read(attrs["NORMAL"], 3) @ np.linalg.inv(matrix[:3, :3])
                n /= np.linalg.norm(n, axis=1, keepdims=True).clip(1e-9)
                attrs["NORMAL"] = append(n.astype("<f4"), "VEC3", 5126)
            attrs.pop("TANGENT", None)
            weights = np.zeros((len(points), 4), dtype="<f4")
            indices = np.zeros((len(points), 4), dtype="<u2")
            weights[:, 0] = 1
            indices[:, 0] = joints.index(joint)
            attrs["WEIGHTS_0"] = append(weights, "VEC4", 5126)
            attrs["JOINTS_0"] = append(indices, "VEC4", 5123)
            combined.append(dict(primitive, attributes=attrs))
        del node["mesh"]

    nodes[body]["name"] = source.name.split("_")[0]
    for animation in doc["animations"]:
        animation["name"] = animation["name"].replace(" ", "_")
    binary.extend(bytes(-len(binary) % 4))
    doc["buffers"][0]["byteLength"] = len(binary)
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    destination.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(binary),
                                        len(header), b"JSON") + header
                            + struct.pack("<I4s", len(binary), b"BIN\0") + binary)


if __name__ == "__main__":
    output = PROJECT / "Intermediate" / "Fighters"
    output.mkdir(parents=True, exist_ok=True)
    for name in ("Rama", "Ravana"):
        source, = (PROJECT.parent / "fighters").glob(name + "_*.glb")
        prepare(source, output / (name + ".glb"))
