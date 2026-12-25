'use strict';

// Service worker proprio do Estudos Juridicos, fase 4 de Mason
// em 2026-12-21: segunda visita instantanea, sem prender versao
// velha e sem estourar a cota do navegador com midia.
//
// Como nao prende versao velha sem hash de conteudo (deferred
// wasm e incompativel com hash no Flutter 3.50): a build carimba
// __ESTUDOS_BUILD__ com numero da build e commit. Deploy novo =
// service worker novo, que ativa na hora (skipWaiting), apaga os
// caches da versao anterior e a pagina recarrega uma vez. Dentro
// de uma versao, codigo e imutavel de verdade, entao main,
// modulos deferred e CanvasKit sao cache primeiro.
// Navegacao continua rede primeiro. API, login e metodo diferente
// de GET nunca entram em cache. Midia nunca entra: audio e video
// ficam no cache HTTP e no R2, fora da cota do service worker.
const VERSAO = 'estudos-v4-__ESTUDOS_BUILD__';
const CACHE_CODIGO = VERSAO + '-codigo';
const CACHE_ESTATICO = VERSAO + '-estatico';
const CACHES_ATUAIS = [CACHE_CODIGO, CACHE_ESTATICO];
// Teto por arquivo: codigo wasm passa de 2 MB e precisa caber,
// senao a segunda visita baixa tudo de novo. Estatico comum
// continua com teto pequeno e poda por quantidade de itens.
const TETO_CODIGO_BYTES = 16 * 1024 * 1024;
const TETO_CACHE_BYTES = 2 * 1024 * 1024;
const TETO_ITENS_ESTATICO = 300;
const CASCA = [
  './index.html',
  './manifest.json',
  './robots.txt',
  './icons/Icon-192.png'
];
const CACHES_ANTIGOS_FLUTTER = [
  'flutter-app-cache',
  'flutter-temp-cache',
  'flutter-app-manifest'
];

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_ESTATICO);
    await cache.addAll(CASCA);
    // Atualizacao limpa: versao nova nao espera aba fechar.
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const nomes = await caches.keys();
    await Promise.all(nomes.map((nome) => {
      const nossoAntigo =
        nome.startsWith('estudos-') && !CACHES_ATUAIS.includes(nome);
      const flutterAntigo = CACHES_ANTIGOS_FLUTTER.includes(nome);
      return nossoAntigo || flutterAntigo
        ? caches.delete(nome)
        : Promise.resolve(false);
    }));
    if (self.registration.navigationPreload) {
      await self.registration.navigationPreload.enable();
    }
    await self.clients.claim();
  })());
});

self.addEventListener('message', (event) => {
  if (event.data && event.data.type === 'SKIP_WAITING') {
    self.skipWaiting();
  }
});

function ehMidia(url) {
  return /\.(mp3|mp4|m4a|wav|ogg|webm|mov|ndjson)$/.test(url.pathname);
}

// Codigo da versao: main, modulos deferred por rota, CanvasKit e
// o JS de reserva. Imutavel dentro da versao carimbada.
function ehCodigo(url) {
  return /\/main\.dart(_module\d+)?\.(js|mjs|wasm)$/.test(url.pathname) ||
    url.pathname.includes('/canvaskit/');
}

function ehRedePrimeiro(url) {
  return /\/(index\.html|flutter_bootstrap\.js|flutter\.js|manifest\.json|version\.json|service_worker\.js|robots\.txt|sitemap\.xml)$/.test(url.pathname);
}

function ehEstatico(url) {
  return /\.(js|mjs|wasm|css|json|png|jpg|jpeg|webp|svg|ico|woff2?|ttf|otf)$/.test(url.pathname) ||
    url.pathname.includes('/icons/') ||
    url.pathname.includes('/assets/');
}

async function podar(cache) {
  const chaves = await cache.keys();
  const excesso = chaves.length - TETO_ITENS_ESTATICO;
  for (let i = 0; i < excesso; i++) {
    await cache.delete(chaves[i]);
  }
}

async function guardar(request, response, nomeCache, teto) {
  if (!response || !response.ok || response.type === 'opaque') {
    return response;
  }
  const tamanho = Number(response.headers.get('content-length') || 0);
  // Sem tamanho declarado so entra codigo, cujo teto e conhecido
  // pela build. Estatico sem tamanho pode ser midia disfarcada.
  if (tamanho > teto || (tamanho === 0 && nomeCache !== CACHE_CODIGO)) {
    return response;
  }
  const cache = await caches.open(nomeCache);
  await cache.put(request, response.clone());
  if (nomeCache === CACHE_ESTATICO) await podar(cache);
  return response;
}

async function cachePrimeiro(event) {
  const cache = await caches.open(CACHE_CODIGO);
  const guardado = await cache.match(event.request);
  if (guardado) return guardado;
  return guardar(
    event.request, await fetch(event.request),
    CACHE_CODIGO, TETO_CODIGO_BYTES);
}

async function redePrimeiro(event, reserva) {
  try {
    const preload = await event.preloadResponse;
    const response = preload || await fetch(event.request);
    return guardar(
      event.request, response, CACHE_ESTATICO, TETO_CACHE_BYTES);
  } catch (_) {
    const cache = await caches.open(CACHE_ESTATICO);
    const guardado = await cache.match(event.request) ||
      (reserva ? await cache.match(reserva) : null);
    if (guardado) return guardado;
    throw _;
  }
}

// Estatico comum: responde do cache na hora e atualiza atras.
// Asset trocado aparece na visita seguinte, sem travar a atual.
async function staleWhileRevalidate(event) {
  const cache = await caches.open(CACHE_ESTATICO);
  const guardado = await cache.match(event.request);
  const rede = fetch(event.request)
    .then((response) =>
      guardar(event.request, response, CACHE_ESTATICO, TETO_CACHE_BYTES))
    .catch(() => guardado);
  event.waitUntil(rede.catch(() => {}));
  return guardado || rede;
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET' || request.headers.has('range')) return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  if (/\/(auth|rest|functions|storage|realtime)\//.test(url.pathname)) return;
  if (ehMidia(url)) return;

  if (request.mode === 'navigate') {
    event.respondWith(redePrimeiro(event, './index.html'));
    return;
  }
  if (ehCodigo(url)) {
    event.respondWith(cachePrimeiro(event));
    return;
  }
  if (ehRedePrimeiro(url)) {
    event.respondWith(redePrimeiro(event));
    return;
  }
  if (ehEstatico(url)) {
    event.respondWith(staleWhileRevalidate(event));
  }
});
