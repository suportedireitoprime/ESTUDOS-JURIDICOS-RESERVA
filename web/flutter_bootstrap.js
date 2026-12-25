{{flutter_js}}
{{flutter_build_config}}

// Sem serviceWorkerSettings de proposito: a previa do GitHub Pages nao
// registra service worker. O service worker antigo segurava a versao
// velha do site no navegador mesmo apagando cookies, e o desktop
// continuava abrindo com dock de celular. A limpeza do registro antigo
// fica no index.html.
// Wasm tambem no Safari 26.2+ e Firefox 147+, opt-in do
// Flutter 3.50: sem isto eles caiam no JavaScript mais lento.
// Navegador sem WasmGC continua caindo sozinho para o JS.
_flutter.loader.load({
  config: {
    wasmAllowList: { blink: true, webkit: true, gecko: true },
  },
});
