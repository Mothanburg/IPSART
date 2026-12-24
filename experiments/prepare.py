"""Extract small local crops and independent references. No scene is packaged."""
from pathlib import Path
import hashlib
import datetime

import h5py
import numpy as np

folder = Path("build")
for name, digest in {
    "pol.h5": "8e7a6c49561848f8b45861861d0fb0957c2e5ea2818868c629011ec91c21d50d",
    "etna.h5": "ffa854067fdaf17b1a583592c0b17999f99b668e798af862b99d47d210b98eea",
}.items():
    if hashlib.sha256((folder / name).read_bytes()).hexdigest() != digest:
        raise ValueError(f"Unexpected input {name}")

with h5py.File(folder / "pol.h5") as f:
    group = f["science/LSAR/RSLC/swaths/frequencyA"]
    channels = []
    for name in ("HH", "HV", "VH", "VV"):
        x = group[name][600:696, 150:246]
        channels.append(x["r"].astype(float) + 1j * x["i"].astype(float))

hh, hv, vh, vv = channels
# Independent Pauli vectors and block Gram matrices, 4x4 looks.
v = np.stack([hh+vv, hh-vv, hv+vh], axis=-1) / np.sqrt(2)
v = v.reshape(24, 4, 24, 4, 3).transpose(0, 2, 1, 3, 4).reshape(24, 24, 16, 3)
t = v.swapaxes(-2, -1) @ v.conj() / 16
lam = np.linalg.eigvalsh(t)
p = lam / lam.sum(axis=-1, keepdims=True)
entropy = -(p*np.log(p)).sum(axis=-1) / np.log(3)
span = lam.sum(axis=-1)
np.stack(channels).astype("<c16").tofile(folder / "rio.bin")
np.stack([span, entropy]).astype("<f8").tofile(folder / "rio-reference.bin")

with h5py.File(folder / "etna.h5") as f:
    links = f["Jmat"][[0, 1, 5]]
    if not np.array_equal(links[0]+links[2], links[1]):
        raise ValueError("Invalid acquisition triangle")
    days = [datetime.date.fromordinal(int(d)) for d in f["dates"][:3]]
    print("Etna", *days)
    ab, ac, bc = f["igram"][[0, 1, 5]].astype(float)
    if not np.isfinite([ab, ac, bc]).all():
        raise ValueError("Missing interferogram samples")
    # Convention for this experiment is millimetres and 56 mm wavelength.
    scale = 4*np.pi/56
    closure = np.angle(np.exp(1j*scale*(ac-ab-bc)))
    np.stack([ab, ac, bc, closure]).astype("<f8").tofile(folder / "etna.bin")
