#!/usr/bin/env python3
"""Vigia da fila de audioaulas pedidas, Chat Juridico e Horus.

Decisao de Wesley em 2026-12-23. Este script nao gera audio e
nao gasta API nenhuma, ele so le e marca a fila no banco
estudos-db da VPS pelo caminho ja autorizado
~/workspace/scripts/vps-estudos-ssh.sh, sem segredo no codigo
nem na saida. Quem gera roteiro, narracao na voz padrao Droll
Barge, transcricao e estudo e o Muse acordado pelo cron,
seguindo audioaula-vigia-instrucoes.md ao lado deste arquivo.

Uso:
  audioaula-vigia-fila.py listar
  audioaula-vigia-fila.py fechar-cache <pedido_id>
  audioaula-vigia-fila.py marcar <pedido_id> <estado> <etapa>
  audioaula-vigia-fila.py concluir <pedido_id> <audio_url> \
      <arquivo_transcricao.txt> <arquivo_estudo.json>
  audioaula-vigia-fila.py recusar <pedido_id> <motivo>
  audioaula-vigia-fila.py erro <pedido_id> <motivo>

Estados: recebido, verificando, gerando, pronto, recusado, erro.
Concluir grava cache pelo tema_chave, marca o pedido pronto e,
se existir tabela de Minhas Audioaulas no banco, avisa o nome
para o Muse gravar nela conferindo as colunas reais antes.
"""

import json
import re
import subprocess
import sys
import unicodedata
import uuid

SSH = "/home/hatch/workspace/scripts/vps-estudos-ssh.sh"
ESTADOS = {"recebido", "verificando", "gerando", "pronto",
           "recusado", "erro"}


def psql(sql):
    """Roda SQL no estudos-db via SSH autorizado, saida crua."""
    remoto = ("docker exec -i estudos-db psql -U postgres "
              "-d postgres -v ON_ERROR_STOP=1 -At")
    r = subprocess.run([SSH, remoto], input=sql, text=True,
                       capture_output=True, timeout=120)
    if r.returncode != 0:
        sys.stderr.write(r.stderr[-2000:])
        raise SystemExit("psql falhou, nada foi declarado gravado")
    return r.stdout.strip()


def aspas(texto):
    return "'" + str(texto).replace("'", "''") + "'"


def pedido_id_valido(bruto):
    return str(uuid.UUID(bruto))


def listar():
    saida = psql(
        "select id, origem, estado, etapa, tema, tema_chave, "
        "criado_em from public.audioaula_pedidos "
        "where estado in ('recebido', 'verificando') "
        "order by criado_em, id limit 20;"
    )
    if not saida:
        print("fila vazia, 0 pedidos recebido ou verificando")
        return
    linhas = saida.splitlines()
    print(f"{len(linhas)} pedido(s) na fila, mais antigo primeiro:")
    for i, linha in enumerate(linhas, 1):
        print(f"{i}. {linha}")


# Codigos com audio Lei Seca no banco, mesmos 22 da funcao
# audioaula-pedido, conferidos em 2026-12-23. Quem decide se
# o artigo esta pronto e o audio_url real da linha do artigo
# em vade_mecum_artigos, nunca padrao de URL montado aqui.
CODIGOS_LEI_SECA = {
    "cp": ("Código Penal", ["codigo penal", "cp"]),
    "cpp": ("Código de Processo Penal",
            ["codigo de processo penal", "processo penal", "cpp"]),
    "cpc": ("Código de Processo Civil",
            ["codigo de processo civil", "processo civil", "cpc"]),
    "cc": ("Código Civil", ["codigo civil", "cc"]),
    "cf": ("Constituição Federal",
           ["constituicao federal", "constituicao", "cf88", "cf"]),
    "clt": ("Consolidação das Leis do Trabalho",
            ["consolidacao das leis do trabalho", "clt"]),
    "cdc": ("Código de Defesa do Consumidor",
            ["codigo de defesa do consumidor",
             "defesa do consumidor", "cdc"]),
    "ctn": ("Código Tributário Nacional",
            ["codigo tributario nacional", "codigo tributario", "ctn"]),
    "ctb": ("Código de Trânsito Brasileiro",
            ["codigo de transito brasileiro", "codigo de transito",
             "ctb"]),
    "ce": ("Código Eleitoral", ["codigo eleitoral", "ce"]),
    "cba": ("Código Brasileiro de Aeronáutica",
            ["codigo brasileiro de aeronautica", "cba"]),
    "ccom": ("Código Comercial", ["codigo comercial", "ccom"]),
    "cpm": ("Código Penal Militar", ["codigo penal militar", "cpm"]),
    "cppm": ("Código de Processo Penal Militar",
             ["codigo de processo penal militar",
              "processo penal militar", "cppm"]),
    "cpi": ("Código de Propriedade Industrial",
            ["codigo de propriedade industrial", "cpi"]),
    "ca": ("Código de Águas", ["codigo de aguas", "ca"]),
    "cbt": ("Código Brasileiro de Telecomunicações",
            ["codigo brasileiro de telecomunicacoes", "cbt"]),
    "cdm": ("Código de Minas", ["codigo de minas", "cdm"]),
    "cflorestal": ("Código Florestal",
                   ["codigo florestal", "cflorestal"]),
    "cpesca": ("Código de Pesca", ["codigo de pesca", "cpesca"]),
    "ccaca": ("Código de Caça", ["codigo de caca", "ccaca"]),
    "cdus": ("Código de Defesa do Usuário",
             ["codigo de defesa do usuario", "cdus"]),
}


def tema_chave(texto):
    sem_acento = "".join(
        c for c in unicodedata.normalize("NFD", texto)
        if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ",
                  re.sub(r"[^a-z0-9]+", " ",
                         sem_acento.lower())).strip()


def artigo_de_codigo(chave):
    """art 67 cp e variacoes viram slug e numero, ou None."""
    m = re.search(r"\b(?:art|artigo)\s*(\d{1,4})(?:\s+([a-z]))?(?=\s|$)",
                  chave)
    if not m:
        return None
    achado = None
    for slug, (nome, apelidos) in CODIGOS_LEI_SECA.items():
        for apelido in apelidos:
            if f" {apelido} " in f" {chave} ":
                if achado is None or len(apelido) > len(achado[1]):
                    achado = (slug, apelido, nome)
    if achado is None:
        return None
    base = str(int(m.group(1)))
    letra = (m.group(2) or "").upper()
    numero = f"{base}-{letra}" if letra else base
    com_ponto = f"{base[0]}.{base[1:]}" if len(base) == 4 else base
    variantes = sorted({numero, base, com_ponto,
                        f"{com_ponto}-{letra}" if letra else com_ponto})
    return {
        "slug": achado[0], "nome": achado[2], "numero": numero,
        "base": base, "variantes": variantes,
        "chave": f"art {numero.lower().replace('-', ' ')} {achado[0]}",
    }


def fechar_cache(pid):
    """Entrega pelo cache ou Lei Seca, sem gerar e sem gastar
    limite. Correcao 2026-12-23, pedidos art 67 CP e art 89
    CP presos em recebido. Sem audio pronto, nao mexe no
    pedido e avisa que e tema novo para gerar pela fila."""
    linha = psql(
        "select tema, tema_chave, estado from "
        f"public.audioaula_pedidos where id = {aspas(pid)};")
    if not linha:
        print("nenhum pedido com esse id, nada fechado")
        return
    tema, chave, estado = (linha.split("|") + ["", "", ""])[:3]
    if estado not in ("recebido", "verificando"):
        print(f"pedido em estado {estado}, nada a fechar pelo cache")
        return
    artigo = artigo_de_codigo(tema_chave(tema))
    chave_busca = artigo["chave"] if artigo else chave
    cache = psql(
        "select tema, audio_url, transcricao, estudo::text from "
        "public.audioaula_cache where tema_chave in "
        f"({aspas(chave_busca)}, {aspas(chave)}) limit 1;")
    if cache:
        tema_pronto, audio_url, transcricao, estudo = (
            cache.split("|", 3) + ["", "", "", "{}"])[:4]
        fonte = "cache"
    elif artigo:
        variantes = ", ".join(aspas(v) for v in artigo["variantes"])
        linha_audio = psql(
            "select a.numero, coalesce(a.epigrafe, ''), a.audio_url, "
            "coalesce(a.audio_roteiro, ''), "
            "coalesce(a.audio_ideia_central, '') "
            "from public.vade_mecum_artigos a "
            "join public.vade_mecum_leis l on l.id = a.lei_id "
            f"where l.slug = {aspas(artigo['slug'])} "
            f"and a.numero in ({variantes}) "
            "and a.audio_url like 'https://%' "
            "order by (replace(a.numero, '.', '') = "
            f"{aspas(artigo['numero'])}) desc limit 1;")
        if not linha_audio:
            print("sem audio pronto para este pedido, tema novo "
                  "para gerar pela fila do Muse")
            return
        numero, epigrafe, audio_url, transcricao, ideia = (
            linha_audio.split("|", 4) + [""] * 5)[:5]
        if numero.replace(".", "") != artigo["numero"]:
            print("sem audio pronto para este pedido, tema novo "
                  "para gerar pela fila do Muse")
            return
        tema_pronto = (f"Artigo {artigo['numero']} do "
                       f"{artigo['nome']}"
                       + (f", {epigrafe}" if epigrafe else ""))
        estudo = json.dumps(
            {"fonte": "lei_seca", "slug": artigo["slug"],
             "numero": artigo["numero"], "epigrafe": epigrafe,
             "ideia_central": ideia}, ensure_ascii=False)
        fonte = "lei_seca"
    else:
        print("sem audio pronto para este pedido, tema novo "
              "para gerar pela fila do Muse")
        return
    sql = f"""
begin;
insert into public.audioaula_cache
  (tema_chave, tema, audio_url, transcricao, estudo)
values ({aspas(chave_busca)}, {aspas(tema_pronto)},
        {aspas(audio_url)}, {aspas(transcricao)},
        {aspas(estudo)}::jsonb)
on conflict (tema_chave) do update set
  tema = excluded.tema, audio_url = excluded.audio_url,
  transcricao = excluded.transcricao, estudo = excluded.estudo;
update public.audioaula_pedidos set
  estado = 'pronto', etapa = 'pronto', tema = {aspas(tema_pronto)},
  tema_chave = {aspas(chave_busca)}, audio_url = {aspas(audio_url)},
  transcricao = {aspas(transcricao)},
  estudo = {aspas(estudo)}::jsonb,
  gastou_limite = false, pronto_em = now()
where id = {aspas(pid)}
  and estado in ('recebido', 'verificando')
returning id, estado, gastou_limite, audio_url;
commit;
"""
    saida = psql(sql)
    print(saida or "pedido mudou de estado, nada fechado")
    if saida:
        print(f"entregue pelo {fonte}, sem gerar e sem gastar limite")


def marcar(pid, estado, etapa):
    if estado not in ESTADOS:
        raise SystemExit(f"estado invalido: {estado}")
    saida = psql(
        "update public.audioaula_pedidos set estado = "
        f"{aspas(estado)}, etapa = {aspas(etapa[:60])} "
        f"where id = {aspas(pid)} "
        "returning id, estado, etapa;"
    )
    print(saida or "nenhum pedido com esse id, nada marcado")


def recusar(pid, motivo):
    saida = psql(
        "update public.audioaula_pedidos set estado = 'recusado', "
        "etapa = 'recusado', motivo_recusa = "
        f"{aspas(motivo[:500])}, gastou_limite = false "
        f"where id = {aspas(pid)} returning id, estado;"
    )
    print(saida or "nenhum pedido com esse id, nada recusado")


def erro(pid, motivo):
    saida = psql(
        "update public.audioaula_pedidos set estado = 'erro', "
        "etapa = 'erro', motivo_recusa = "
        f"{aspas(motivo[:500])} "
        f"where id = {aspas(pid)} returning id, estado;"
    )
    print(saida or "nenhum pedido com esse id, nada marcado")


def concluir(pid, audio_url, arq_transcricao, arq_estudo):
    if not audio_url.startswith("https://"):
        raise SystemExit("audio_url precisa ser https do R2 provado")
    with open(arq_transcricao, encoding="utf-8") as f:
        transcricao = f.read().strip()
    with open(arq_estudo, encoding="utf-8") as f:
        estudo = json.load(f)
    estudo_sql = aspas(json.dumps(estudo, ensure_ascii=False))
    sql = f"""
begin;
insert into public.audioaula_cache
  (tema_chave, tema, audio_url, transcricao, estudo)
select tema_chave, tema, {aspas(audio_url)},
       {aspas(transcricao)}, {estudo_sql}::jsonb
from public.audioaula_pedidos where id = {aspas(pid)}
on conflict (tema_chave) do update set
  tema = excluded.tema,
  audio_url = excluded.audio_url,
  transcricao = excluded.transcricao,
  estudo = excluded.estudo;
update public.audioaula_pedidos set
  estado = 'pronto', etapa = 'pronto',
  audio_url = {aspas(audio_url)},
  transcricao = {aspas(transcricao)},
  estudo = {estudo_sql}::jsonb,
  pronto_em = now()
where id = {aspas(pid)}
returning id, estado, tema_chave;
commit;
select 'minhas_audioaulas_tabela', tablename from pg_tables
where schemaname = 'public'
  and (tablename like '%minhas%audioaula%'
       or tablename like '%audioaulas%usuario%');
"""
    saida = psql(sql)
    print(saida)
    if "minhas_audioaulas_tabela" not in saida:
        print("sem tabela de Minhas Audioaulas no banco, o pedido "
              "pronto em audioaula_pedidos e a fonte da lista")


def main():
    args = sys.argv[1:]
    if not args or args[0] == "listar":
        listar()
    elif args[0] == "fechar-cache" and len(args) == 2:
        fechar_cache(pedido_id_valido(args[1]))
    elif args[0] == "marcar" and len(args) == 4:
        marcar(pedido_id_valido(args[1]), args[2], args[3])
    elif args[0] == "recusar" and len(args) >= 3:
        recusar(pedido_id_valido(args[1]), " ".join(args[2:]))
    elif args[0] == "erro" and len(args) >= 3:
        erro(pedido_id_valido(args[1]), " ".join(args[2:]))
    elif args[0] == "concluir" and len(args) == 5:
        concluir(pedido_id_valido(args[1]), args[2], args[3], args[4])
    else:
        print(__doc__)
        raise SystemExit(2)


if __name__ == "__main__":
    main()
