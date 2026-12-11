#!/usr/bin/env python3
"""Baixa as 2 fotos de cada exercício do free-exercise-db (domínio público).

Uso: python3 tool/fetch_exercise_images.py assets/exercises/catalog.json assets/exercises/img
Falha listando cada sourceId sem imagem.
"""
import json
import os
import sys
import urllib.request

BASE = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises"


def main(catalog_path, out_dir):
    rows = json.load(open(catalog_path, encoding="utf-8"))
    missing = []
    for r in rows:
        d = os.path.join(out_dir, r["id"])
        os.makedirs(d, exist_ok=True)
        for i in (0, 1):
            dest = os.path.join(d, f"{i}.jpg")
            if os.path.exists(dest) and os.path.getsize(dest) > 0:
                continue
            url = f"{BASE}/{r['sourceId']}/{i}.jpg"
            try:
                with urllib.request.urlopen(url, timeout=30) as resp:
                    data = resp.read()
                with open(dest, "wb") as f:
                    f.write(data)
            except Exception as exc:  # noqa: BLE001
                missing.append(f"{r['id']} ({r['sourceId']}/{i}.jpg): {exc}")
    if missing:
        print("Sem imagem:\n" + "\n".join(missing))
        sys.exit(1)
    print(f"ok: {len(rows)} exercícios com 2 fotos")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
