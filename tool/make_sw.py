"""Gera build/web/sw.js: guarda o site no iPhone para abrir sem internet.

Uso: python3 tool/make_sw.py build/web   (depois de `flutter build web`)
"""
import hashlib
import re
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
const VERSION = '%(version)s';
const CACHE = 'meu-personal-' + VERSION;
const FILES = %(files)s;

const ENGINE_LIST = 'engine-files.json';
const BASE = new URL('./', self.location).href;

// Arquivos do motor que este aparelho usou na versão anterior (para atualizar sem perder o offline).
async function previousEngine() {
  for (const key of await caches.keys()) {
    if (!key.startsWith('meu-personal-') || key === CACHE) continue;
    const res = await (await caches.open(key)).match(ENGINE_LIST);
    if (res) return res.json();
  }
  return [];
}

const isEngine = (path) => path.startsWith('canvaskit/') || path.startsWith('main.dart.');

async function saveList(cache, urls) {
  await cache.put(ENGINE_LIST, new Response(JSON.stringify(urls), { headers: { 'Content-Type': 'application/json' } }));
}

async function oldEngineGuess() {
  const old = (await caches.keys()).filter((k) => k.startsWith('meu-personal-') && k !== CACHE);
  if (old.length === 0) return [];
  const paths = new Set(['canvaskit/skwasm.js', 'canvaskit/skwasm.wasm', 'main.dart.mjs', 'main.dart.wasm', 'main.dart.js']);
  for (const k of old) {
    for (const r of await (await caches.open(k)).keys()) {
      const p = r.url.startsWith(BASE) ? r.url.slice(BASE.length).split('?')[0] : '';
      if (isEngine(p) && !p.endsWith('.symbols')) paths.add(p);
    }
  }
  return [...paths];
}

async function keepEngine(cache, urls) {
  // Um a um: um arquivo que não existe mais não estraga a instalação.
  const got = [];
  await Promise.all(urls.map((u) => cache.add(u).then(() => got.push(u), () => {})));
  urls = got;
  const old = await cache.match(ENGINE_LIST);
  const merged = [...new Set([...(old ? await old.json() : []), ...urls])];
  await saveList(cache, merged);
}

// Motor buscado com este sw.js no controle: entra na lista também (sobrevive à próxima atualização).
async function rememberEngine(cache, path) {
  const old = await cache.match(ENGINE_LIST);
  const list = old ? await old.json() : [];
  if (!list.includes(path)) await saveList(cache, [...list, path]);
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.addAll(['./', ...FILES]);
    let engine = await previousEngine();
    // Vindo da versão sem lista (1.1): guarda os dois motores uma vez; a próxima sessão apaga o que sobra.
    if (engine.length === 0) engine = await oldEngineGuess();
    if (engine.length) await keepEngine(cache, engine);
    await self.skipWaiting();
  })());
});

// A página manda a lista do que carregou; guardamos o motor que ela usa.
self.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.type === 'version' && event.ports[0]) {
    event.ports[0].postMessage(VERSION);
    return;
  }
  if (data.type !== 'engine' || !Array.isArray(data.urls)) return;
  const urls = data.urls
    .filter((u) => typeof u === 'string' && u.startsWith(BASE))
    .map((u) => u.slice(BASE.length).split('?')[0])
    .filter(isEngine)
    .filter((u, i, all) => all.indexOf(u) === i);
  if (!urls.length) return;
  const replace = data.replace === true && data.version === VERSION;
  event.waitUntil(caches.open(CACHE).then(async (c) => {
    if (replace) {
      // Sessão inteira nesta versão: a lista é exatamente esta; o outro motor sai.
      for (const r of await c.keys()) {
        const p = r.url.startsWith(BASE) ? r.url.slice(BASE.length).split('?')[0] : '';
        if (isEngine(p) && !urls.includes(p)) await c.delete(r);
      }
      await c.delete(ENGINE_LIST);
    }
    await keepEngine(c, urls);
  }));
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
          const path = req.url.startsWith(BASE) ? req.url.slice(BASE.length).split('?')[0] : '';
          caches.open(CACHE).then(async (c) => {
            await c.put(req, copy);
            if (isEngine(path)) await rememberEngine(c, path);
          });
        }
        return res;
      }).catch(() => Response.error()),
    ),
  );
});
""" % {'version': version, 'files': json.dumps(files, indent=1)}

with open(os.path.join(root, 'sw.js'), 'w', encoding='utf-8') as f:
    f.write(sw)

# A página precisa saber a própria versão para conferir com o sw.js.
index = os.path.join(root, 'index.html')
with open(index, encoding='utf-8') as f:
    html = f.read()
with open(index, 'w', encoding='utf-8') as f:
    f.write(re.sub(r"var PAGE_VERSION = '[^']*'", f"var PAGE_VERSION = '{version}'", html))
print(f'sw.js: {len(files)} arquivos, versão {version}')
