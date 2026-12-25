#!/usr/bin/env python3
"""Fase 6 Flutter Web, ordem de Mason em 2026-12-21: medir e travar peso.

Mede a abertura fria (index, bootstrap, main wasm/js e CanvasKit),
os modulos deferred fora da abertura, assets e site total, em bytes
e gzip. Estoura teto, a build para com ::error:: nomeando o item.
Perto do teto (90%), aviso ::warning:: sem parar. Relatorio em
Markdown no resumo da rodada e JSON para conferencia.
"""
import argparse, gzip, json, pathlib, sys

# Tetos de regressao, base na medicao de 2026-12-21: abertura fria
# cerca de 5,9 MB comprimidos, main wasm 2,92 MB, CanvasKit 2,91 MB.
# Folga curta de proposito: crescer de verdade exige decisao, nao
# passa em silencio. Baixar teto quando fase nova enxugar mais.
TETOS = {
    "abertura_gzip": 6_800_000,
    "main_wasm_gzip": 3_400_000,
    "canvaskit_gzip": 3_400_000,
    "deferred_modulo_gzip": 1_800_000,
    "assets_total": 42_000_000,
    "site_total": 85_000_000,
}

def gz(p): return len(gzip.compress(p.read_bytes(), 9))
def tam(p): return p.stat().st_size if p.exists() else 0
def total(p): return sum(f.stat().st_size for f in p.rglob("*") if f.is_file()) if p.exists() else 0
def mb(n): return f"{n/1_000_000:.2f} MB"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dest", default="build/web")
    ap.add_argument("--json", default="")
    a = ap.parse_args()
    raiz = pathlib.Path(a.dest)
    if not raiz.exists():
        print(f"::error::Pasta da build nao existe: {raiz}"); return 1
    # Wasm e JS sao alternativas por navegador, igual CanvasKit e
    # skwasm: o navegador baixa um de cada par, nunca os dois.
    # Contar os dois inflava a abertura e escondia o peso real.
    principal = max([raiz/"main.dart.wasm", raiz/"main.dart.js"], key=tam)
    ck = max([raiz/"canvaskit/canvaskit.wasm", raiz/"canvaskit/skwasm.wasm"], key=tam)
    abertura = [p for p in [raiz/"index.html", raiz/"flutter_bootstrap.js",
                            raiz/"splash-bg.webp", raiz/"splash-logo.webp",
                            principal, ck] if p.exists()]
    deferred = sorted(raiz.glob("main.dart_module*.wasm")) + sorted(raiz.glob("main.dart_module*.js"))
    if not deferred:
        print("::error::Nenhum modulo deferred na build, divisao por rotas nao aconteceu."); return 1
    dados = {
        "abertura_gzip": sum(gz(p) for p in abertura),
        "abertura_bytes": sum(tam(p) for p in abertura),
        "main_wasm_gzip": gz(raiz/"main.dart.wasm") if (raiz/"main.dart.wasm").exists() else 0,
        "canvaskit_gzip": gz(ck) if ck.exists() else 0,
        "deferred_modulos": [{"arquivo": p.name, "bytes": tam(p), "gzip": gz(p)} for p in deferred],
        "deferred_total_gzip": sum(gz(p) for p in deferred),
        "assets_total": total(raiz/"assets"),
        "site_total": total(raiz),
        "tetos": TETOS,
        # Topicos 15 e 16: detalhe por arquivo para comparar o
        # JSON desta build com o da anterior, maior primeiro.
        "arquivos_maiores": [
            {"arquivo": str(p.relative_to(raiz)), "bytes": p.stat().st_size}
            for p in sorted(
                (f for f in raiz.rglob("*") if f.is_file()),
                key=lambda f: f.stat().st_size, reverse=True)[:80]
        ],
    }
    linhas = ["## Peso do site Estudos, fase 6", "",
              "| Item | Bytes | Gzip | Teto gzip/total |", "|---|---:|---:|---:|",
              f"| Abertura fria | {dados['abertura_bytes']} | {dados['abertura_gzip']} | {TETOS['abertura_gzip']} |",
              f"| main.dart.wasm | {tam(raiz/'main.dart.wasm')} | {dados['main_wasm_gzip']} | {TETOS['main_wasm_gzip']} |",
              f"| CanvasKit maior | {tam(ck)} | {dados['canvaskit_gzip']} | {TETOS['canvaskit_gzip']} |"]
    for m in dados["deferred_modulos"]:
        linhas.append(f"| deferred {m['arquivo']} | {m['bytes']} | {m['gzip']} | {TETOS['deferred_modulo_gzip']} |")
    linhas += [f"| deferred total fora da abertura | - | {dados['deferred_total_gzip']} | - |",
               f"| assets total | {dados['assets_total']} | - | {TETOS['assets_total']} |",
               f"| site total | {dados['site_total']} | - | {TETOS['site_total']} |", "",
               f"Abertura fria gzip **{mb(dados['abertura_gzip'])}**, "
               f"{len(deferred)} modulo(s) deferred fora dela somando {mb(dados['deferred_total_gzip'])} gzip."]
    print("\n".join(linhas))
    if a.json:
        pathlib.Path(a.json).write_text(json.dumps(dados, indent=2), encoding="utf-8")
    falhas = []
    for chave in ("abertura_gzip","main_wasm_gzip","canvaskit_gzip","assets_total","site_total"):
        if dados[chave] > TETOS[chave]:
            falhas.append(f"{chave} {mb(dados[chave])} acima do teto {mb(TETOS[chave])}")
        elif dados[chave] > TETOS[chave] * 0.9:
            print(f"::warning::{chave} {mb(dados[chave])} perto do teto {mb(TETOS[chave])}")
    for m in dados["deferred_modulos"]:
        if m["gzip"] > TETOS["deferred_modulo_gzip"]:
            falhas.append(f"deferred {m['arquivo']} {mb(m['gzip'])} acima do teto {mb(TETOS['deferred_modulo_gzip'])}")
    for f in falhas:
        print(f"::error::Regressao de peso fase 6: {f}. Enxugar ou subir teto com decisao de Mason.")
    return 1 if falhas else 0

if __name__ == "__main__":
    sys.exit(main())
