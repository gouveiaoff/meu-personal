"""Gera build/web/sw.js: guarda o site no iPhone para abrir sem internet.

Uso: python3 tool/make_sw.py build/web   (depois de `flutter build web`)
"""
import hashlib
import json
import os
import sys

root = sys.argv[1] if len(sys.argv) > 1 else 'build/web'

# O motor de desenho não entra na lista fixa: cada aparelho usa um (WebAssembly ou JavaScript).
# A página conta ao sw.js quais arquivos carregou e só esses ficam guardados.
# Mapas de depuração ficam de fora.
SKIP_DIRS = ('canvaskit/',)
SKIP_PREFIX = ('main.dart.',)
SKIP_SUFFIX = ('.map', '.symbols')
SKIP_FILES = {'sw.js', 'flutter_service_worker.js'}

files, digest = [], hashlib.sha256()
for base, _, names in os.walk(root):
    for n in sorted(names):
        path = os.path.join(base, n)
        rel = os.path.relpath(path, root).replace(os.sep, '/')
        if rel in SKIP_FILES or rel.startswith(SKIP_DIRS) or rel.startswith(SKIP_PREFIX) or rel.endswith(SKIP_SUFFIX):
            continue
        files.append(rel)
        with open(path, 'rb') as f:
            digest.update(rel.encode())
            digest.update(hashlib.sha256(f.read()).digest())
files.sort()
version = digest.hexdigest()[:16]

sw = """// Gerado por tool/make_sw.py. Versão muda a cada build: o iPhone baixa a nova e apaga a velha.
const CACHE = 'meu-personal-%(version)s';
const FILES = %(files)s;

const ENGINE_LIST = 'engine-files.json';

// Arquivos do motor que este aparelho usou na versão anterior (para atualizar sem perder o offline).
async function previousEngine() {
  for (const key of await caches.keys()) {
    if (!key.startsWith('meu-personal-') || key === CACHE) continue;
    const res = await (await caches.open(key)).match(ENGINE_LIST);
    if (res) return res.json();
  }
  return [];
}

async function keepEngine(cache, urls) {
  await cache.addAll(urls);
  await cache.put(ENGINE_LIST, new Response(JSON.stringify(urls), { headers: { 'Content-Type': 'application/json' } }));
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.addAll(['./', ...FILES]);
    const engine = await previousEngine();
    if (engine.length) await keepEngine(cache, engine);
    await self.skipWaiting();
  })());
});

// A página manda a lista do que carregou; guardamos o motor que ela usa.
self.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.type !== 'engine' || !Array.isArray(data.urls)) return;
  const base = new URL('./', self.location).href;
  const urls = data.urls
    .filter((u) => typeof u === 'string' && u.startsWith(base))
    .map((u) => u.slice(base.length).split('?')[0])
    .filter((u) => u.startsWith('canvaskit/') || u.startsWith('main.dart.'))
    .filter((u, i, all) => all.indexOf(u) === i);
  if (urls.length) event.waitUntil(caches.open(CACHE).then((c) => keepEngine(c, urls)));
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k.startsWith('meu-personal-') && k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET' || new URL(req.url).origin !== self.location.origin) return;
  // A página: com internet, sempre a mais nova (traz as correções); sem internet, a guardada.
  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req).then((res) => {
        if (res.ok) {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put('./', copy));
        }
        return res;
      }).catch(() => caches.match('./')),
    );
    return;
  }
  // O resto: primeiro o que está guardado (abre na hora, até sem internet); se faltar, busca e guarda.
  event.respondWith(
    caches.match(req, { ignoreSearch: true }).then((hit) =>
      hit ||
      fetch(req).then((res) => {
        if (res.ok) {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put(req, copy));
        }
        return res;
      }).catch(() => Response.error()),
    ),
  );
});
""" % {'version': version, 'files': json.dumps(files, indent=1)}

with open(os.path.join(root, 'sw.js'), 'w', encoding='utf-8') as f:
    f.write(sw)
print(f'sw.js: {len(files)} arquivos, versão {version}')
