#!/usr/bin/env python3
"""Fase 5 Flutter Web, SEO publico, ordem de Mason em 2026-12-21.

Gera paginas HTML leves e indexaveis de leis e blog para o
Google ler sem executar o canvas do Flutter. Regra de Mason:
ninguem entra no conteudo sem login. Por isso cada pagina
publica traz so catalogo, resumo curto e chamada para entrar.
Texto integral de artigo, estudo, questao e blog completo
continuam dentro do aplicativo, atras do login.

Uso na build, depois do flutter build web:
  python3 tool/gerar_seo_publico.py --dest build/web
Uso local para regenerar o sitemap versionado:
  python3 tool/gerar_seo_publico.py --dest web --so-sitemap
"""
import argparse
import html
import json
import re
from pathlib import Path

BASE = "https://direitoprime.com.br"
RAIZ = Path(__file__).resolve().parents[1]

# So os 3 artigos novos do Blog, regra de Mason em 2026-12-21.
# Resumo curto de vitrine, nunca o texto completo.
BLOG = [
    {
        "slug": "caso-richthofen",
        "titulo": "Caso Richthofen: a filha, o plano e o júri que parou o Brasil",
        "categoria": "Casos Jurídicos",
        "resumo": "Manfred e Marísia von Richthofen foram mortos na madrugada de 31 de outubro de 2002. Entenda o plano, a investigação, o júri de 2006 e as lições jurídicas do caso.",
    },
    {
        "slug": "platao",
        "titulo": "Platão e a ideia de Justiça",
        "categoria": "Filósofos do Direito",
        "resumo": "Como Platão pensou a Justiça, a cidade ideal e o papel de quem julga, e por que essas ideias ainda aparecem no Direito de hoje.",
    },
    {
        "slug": "senado-federal",
        "titulo": "Senado Federal: como funciona a Casa revisora",
        "categoria": "Instituições e Poderes",
        "resumo": "O que faz o Senado Federal, como um projeto de lei passa por ele e qual é o papel dos senadores na República.",
    },
]

CSS = (
    "body{margin:0;background:#181819;color:#F5F5F7;"
    "font-family:system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;line-height:1.55}"
    "main{max-width:880px;margin:0 auto;padding:32px 20px 64px}"
    "a{color:#FF8FA3}h1{font-size:clamp(28px,5vw,44px);line-height:1.12;margin:12px 0}"
    "h2{margin-top:36px}.selo{color:#FF8FA3;font-weight:700;letter-spacing:.08em;"
    "text-transform:uppercase;font-size:13px}.resumo{color:#D7DAE1;font-size:18px}"
    ".cartao{background:#2E3036;border:1px solid #444852;border-radius:16px;"
    "padding:18px;margin:12px 0}.botao{display:inline-block;background:#E61942;"
    "color:#fff;text-decoration:none;font-weight:800;border-radius:999px;"
    "padding:14px 24px;margin:18px 0}ul{padding-left:20px}li{margin:8px 0}"
    "nav a{margin-right:16px}.rodape{color:#AEB3BE;margin-top:48px;font-size:14px}"
)


def esc(texto):
    return html.escape(str(texto), quote=True)


def slug(texto):
    return re.sub(r"[^a-z0-9]+", "-", texto.lower()).strip("-")


def ler_leis():
    fonte = (RAIZ / "lib" / "catalogo_leis.dart").read_text(encoding="utf-8")
    padrao = re.compile(
        r"Lei\(id: '([^']+)', nome: '([^']+)', sigla: '([^']+)', "
        r"descricao: '([^']+)', tipo: '([^']+)', tabela: '[^']+', "
        r"cor: Color\(0x[0-9A-Fa-f]+\), urlPlanalto: '([^']+)', "
        r"tags: \[([^\]]*)\]"
    )
    leis = []
    for id_, nome, sigla, descricao, tipo, url, tags in padrao.findall(fonte):
        leis.append({
            "id": id_, "slug": slug(id_), "nome": nome, "sigla": sigla,
            "descricao": descricao, "tipo": tipo, "url": url,
            "tags": re.findall(r"'([^']+)'", tags),
        })
    if len(leis) < 100:
        raise SystemExit(f"catalogo de leis suspeito: {len(leis)} leis")
    slugs = [lei["slug"] for lei in leis]
    if len(set(slugs)) != len(slugs):
        raise SystemExit("slug de lei duplicado no catalogo")
    return leis


def pagina(titulo, descricao, caminho, corpo, tipo_og="website", dados=None):
    canonical = f"{BASE}{caminho}"
    jsonld = ""
    if dados:
        jsonld = (
            '<script type="application/ld+json">'
            + json.dumps(dados, ensure_ascii=False)
            + "</script>"
        )
    return f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(titulo)} | Estudos Jurídicos</title>
<meta name="description" content="{esc(descricao)}">
<link rel="canonical" href="{canonical}">
<meta name="robots" content="index,follow">
<meta property="og:type" content="{tipo_og}">
<meta property="og:locale" content="pt_BR">
<meta property="og:site_name" content="Estudos Jurídicos">
<meta property="og:title" content="{esc(titulo)}">
<meta property="og:description" content="{esc(descricao)}">
<meta property="og:url" content="{canonical}">
<meta property="og:image" content="{BASE}/icons/Icon-512.png">
<meta name="twitter:card" content="summary">
<meta name="twitter:title" content="{esc(titulo)}">
<meta name="twitter:description" content="{esc(descricao)}">
<meta name="twitter:image" content="{BASE}/icons/Icon-512.png">
<meta name="theme-color" content="#181819">
<link rel="icon" type="image/png" href="/favicon.png">
<style>{CSS}</style>
{jsonld}
</head>
<body>
<main>
<nav><a href="/">Estudos Jurídicos</a><a href="/leis/">Leis</a><a href="/blog/">Blog</a><a href="/planos/">Planos</a></nav>
{corpo}
<p class="rodape">Estudos Jurídicos, leis comentadas, questões, flashcards, biblioteca e mapas mentais. O conteúdo completo abre depois do login.</p>
</main>
</body>
</html>
"""


def cta(texto="Entrar e estudar agora"):
    return f'<p><a class="botao" href="/">{esc(texto)}</a></p>'


def gerar(destino, so_sitemap=False):
    leis = ler_leis()
    urls = ["/", "/leis/", "/blog/", "/planos/"]
    urls += [f"/leis/{lei['slug']}/" for lei in leis]
    urls += [f"/blog/{post['slug']}/" for post in BLOG]

    destino.mkdir(parents=True, exist_ok=True)
    sitemap = ['<?xml version="1.0" encoding="UTF-8"?>',
               '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    for url in urls:
        sitemap.append(f"  <url><loc>{BASE}{url}</loc></url>")
    sitemap.append("</urlset>")
    (destino / "sitemap.xml").write_text("\n".join(sitemap) + "\n", encoding="utf-8")
    if so_sitemap:
        return len(urls), len(leis)

    def gravar(caminho, conteudo):
        alvo = destino / caminho.strip("/") / "index.html"
        alvo.parent.mkdir(parents=True, exist_ok=True)
        alvo.write_text(conteudo, encoding="utf-8")

    itens = "".join(
        f'<div class="cartao"><a href="/leis/{lei["slug"]}/"><strong>{esc(lei["nome"])}</strong></a>'
        f'<br>{esc(lei["sigla"])}, {esc(lei["descricao"])}</div>'
        for lei in leis
    )
    gravar("/leis/", pagina(
        "Leis do Brasil comentadas",
        f"Catálogo com {len(leis)} leis, códigos e estatutos para estudar Direito com artigo comentado, questões e mapas mentais.",
        "/leis/",
        f'<p class="selo">Vade Mecum</p><h1>Leis do Brasil comentadas</h1>'
        f'<p class="resumo">{len(leis)} leis, códigos e estatutos no catálogo. '
        "Abra uma lei para ver o resumo público e entre para ler os artigos comentados.</p>"
        + cta() + itens,
    ))

    por_tipo = {}
    for lei in leis:
        por_tipo.setdefault(lei["tipo"], []).append(lei)
    for lei in leis:
        relacionadas = [o for o in por_tipo[lei["tipo"]] if o is not lei][:6]
        links = "".join(
            f'<li><a href="/leis/{o["slug"]}/">{esc(o["nome"])}</a></li>'
            for o in relacionadas
        )
        tags = ", ".join(lei["tags"][:8])
        descricao = (
            f"{lei['nome']} ({lei['sigla']}), {lei['descricao']}. "
            "Estude artigo por artigo com ideia, exemplo, pegadinhas, questões e mapas mentais."
        )
        corpo = (
            f'<p class="selo">{esc(lei["sigla"])}</p><h1>{esc(lei["nome"])}</h1>'
            f'<p class="resumo">{esc(descricao)}</p>' + cta("Ler os artigos comentados")
            + '<div class="cartao"><h2>O que você encontra dentro</h2><ul>'
              "<li>Texto do artigo organizado, caput, parágrafos, incisos e alíneas</li>"
              "<li>Ideia, Entenda, Exemplo e Pegadinhas de cada artigo</li>"
              "<li>Questões, flashcards, mapas mentais e narração</li></ul></div>"
            + (f"<p>Temas: {esc(tags)}.</p>" if tags else "")
            + f'<p>Fonte oficial: <a href="{esc(lei["url"])}" rel="noopener" target="_blank">{esc(lei["url"])}</a></p>'
            + (f"<h2>Leis relacionadas</h2><ul>{links}</ul>" if links else "")
        )
        gravar(f"/leis/{lei['slug']}/", pagina(
            lei["nome"], descricao, f"/leis/{lei['slug']}/", corpo,
            dados={
                "@context": "https://schema.org", "@type": "Legislation",
                "name": lei["nome"], "alternateName": lei["sigla"],
                "description": descricao, "url": f"{BASE}/leis/{lei['slug']}/",
                "sameAs": lei["url"], "inLanguage": "pt-BR",
            },
        ))

    itens_blog = "".join(
        f'<div class="cartao"><p class="selo">{esc(p["categoria"])}</p>'
        f'<a href="/blog/{p["slug"]}/"><strong>{esc(p["titulo"])}</strong></a>'
        f'<p>{esc(p["resumo"])}</p></div>'
        for p in BLOG
    )
    gravar("/blog/", pagina(
        "Blog Jurídico",
        "Casos jurídicos, filósofos do Direito e instituições explicados com história, processo e lições para estudar.",
        "/blog/",
        '<p class="selo">Blog</p><h1>Blog Jurídico</h1>'
        '<p class="resumo">Histórias reais e ideias do Direito, com narração e leitura tela por tela dentro do aplicativo.</p>'
        + cta() + itens_blog,
    ))
    for post in BLOG:
        corpo = (
            f'<p class="selo">{esc(post["categoria"])}</p><h1>{esc(post["titulo"])}</h1>'
            f'<p class="resumo">{esc(post["resumo"])}</p>'
            "<p>A leitura completa, com imagens, linha do tempo, tabelas e narração "
            "acompanhando o texto, abre dentro do Estudos Jurídicos depois do login.</p>"
            + cta("Ler o caso completo")
        )
        gravar(f"/blog/{post['slug']}/", pagina(
            post["titulo"], post["resumo"], f"/blog/{post['slug']}/", corpo,
            tipo_og="article",
            dados={
                "@context": "https://schema.org", "@type": "BlogPosting",
                "headline": post["titulo"], "description": post["resumo"],
                "url": f"{BASE}/blog/{post['slug']}/", "inLanguage": "pt-BR",
                "author": {"@type": "Organization", "name": "Estudos Jurídicos"},
            },
        ))

    gravar("/planos/", pagina(
        "Planos do Estudos Jurídicos",
        "Mensal R$ 29,90, anual R$ 99,90 e vitalício R$ 149,90. Leis comentadas, questões, flashcards, biblioteca e mapas mentais.",
        "/planos/",
        '<p class="selo">Planos</p><h1>Um preço para dominar tudo</h1>'
        '<div class="cartao"><strong>Mensal</strong><br>R$ 29,90</div>'
        '<div class="cartao"><strong>Anual</strong><br>R$ 99,90</div>'
        '<div class="cartao"><strong>Vitalício</strong><br>R$ 149,90</div>'
        + cta("Começar agora"),
    ))
    return len(urls), len(leis)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dest", required=True)
    parser.add_argument("--so-sitemap", action="store_true")
    args = parser.parse_args()
    urls, leis = gerar(Path(args.dest), args.so_sitemap)
    print(f"SEO publico: {urls} URLs, {leis} leis, {len(BLOG)} blog")


if __name__ == "__main__":
    main()
