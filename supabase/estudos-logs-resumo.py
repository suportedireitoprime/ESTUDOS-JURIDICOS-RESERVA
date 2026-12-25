#!/usr/bin/env python3
"""Resumo seguro dos logs do Supabase Estudos na VPS.

Nao imprime query string, email, IP, token, chave ou corpo de requisicao.
Uso: estudos-logs-resumo.py [horas]
"""
import collections
import datetime as dt
import pathlib
import re
import subprocess
import sys
import urllib.parse

HORAS = max(1, min(168, int(sys.argv[1]) if len(sys.argv) > 1 else 24))
CONTAINERS = [
    "estudos-db", "estudos-auth", "estudos-rest", "estudos-functions",
    "estudos-storage", "estudos-realtime", "estudos-api-gw",
    "estudos-supavisor",
]


def logs(container):
    p = subprocess.run(
        ["docker", "logs", "--since", f"{HORAS}h", container],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, errors="replace", timeout=120,
    )
    return p.stdout.splitlines()


def normalizar_caminho(path):
    path = re.sub(r"/[0-9a-f]{8}-[0-9a-f-]{27,}", "/<uuid>", path, flags=re.I)
    path = re.sub(r"/\d+(?=/|$)", "/<id>", path)
    return path


def main():
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    print(f"ESTUDOS LOGS {agora} janela={HORAS}h")

    ps = subprocess.run(
        ["docker", "ps", "--filter", "name=estudos-",
         "--format", "{{.Names}} {{.Status}}"],
        stdout=subprocess.PIPE, text=True, timeout=30,
    )
    print("\nCONTAINERS")
    print(ps.stdout.strip())

    gateway = logs("estudos-api-gw")
    status = collections.Counter()
    erros = collections.Counter()
    servicos = collections.Counter()
    for line in gateway:
        m = re.search(r'"([A-Z]+) ([^ ]+) HTTP/[^"]+" (\d{3})', line)
        if not m:
            continue
        method, url, code = m.groups()
        path = normalizar_caminho(urllib.parse.urlparse(url).path)
        parts = path.strip("/").split("/")
        service = "/" + "/".join(parts[:2]) if len(parts) >= 2 and parts[1] == "v1" else "/outros"
        status[code] += 1
        servicos[service] += 1
        if int(code) >= 400 and service != "/outros":
            erros[(code, method, path)] += 1
    print("\nAPI STATUS", dict(sorted(status.items())))
    print("API SERVICOS", dict(servicos.most_common()))
    print("API ERROS TOP")
    for (code, method, path), total in erros.most_common(40):
        print(total, code, method, path)

    db = logs("estudos-db")
    severidade = collections.Counter()
    for line in db:
        m = re.search(r"\b(FATAL|ERROR|WARNING|PANIC):\s*(.*)", line)
        if m:
            msg = re.sub(r'"[^"]+"', '"<x>"', m.group(2))
            msg = re.sub(r"\d+", "#", msg)[:180]
            severidade[(m.group(1), msg)] += 1
    print("\nBANCO SEVERIDADE")
    for (sev, msg), total in severidade.most_common(30):
        print(total, sev, msg)
    if not severidade:
        print("nenhum FATAL ERROR WARNING PANIC")

    functions = logs("estudos-functions")
    chamadas = collections.Counter()
    falhas = collections.Counter()
    for line in functions:
        m = re.search(r'"msg":"(GET|POST|PUT|PATCH|DELETE) /([^" ]+) (\d{3})"', line)
        if m:
            chamadas[m.groups()] += 1
        if '"level":"error"' in line or " erro:" in line or "ilegivel" in line:
            m = re.search(r'"msg":"([^"]{0,180})', line)
            if m:
                msg = re.sub(r"[0-9a-f]{8}-[0-9a-f-]{27,}", "<uuid>", m.group(1), flags=re.I)
                msg = re.sub(r"(?i)(bearer|token|apikey|api_key|password|secret|authorization)[=: ]+\S+", r"\1=<redacted>", msg)
                falhas[re.sub(r"\d+", "#", msg)] += 1
    print("\nFUNCOES CHAMADAS")
    for key, total in chamadas.most_common(40):
        print(total, *key)
    print("FUNCOES ERROS")
    for msg, total in falhas.most_common(30):
        print(total, msg)
    if not falhas:
        print("nenhum erro estruturado")

    for container in ("estudos-auth", "estudos-storage", "estudos-rest", "estudos-realtime", "estudos-supavisor"):
        lines = logs(container)
        erros_n = sum(1 for x in lines if re.search(r"(?i)(\[error\]|level.?[:=].?(error|50)|fatal|panic)", x))
        avisos_n = sum(1 for x in lines if re.search(r"(?i)(\[warning\]|level.?[:=].?40)", x))
        print(f"\n{container} linhas={len(lines)} erros={erros_n} avisos={avisos_n}")

    # Alerta RLS: tabela publica sem RLS e erro repetido das tabelas backup
    # da Lei Seca em 2026-12-23. Toda tabela nova nasce com RLS ligado e
    # grants anon e authenticated revogados na mesma transacao da criacao.
    rls = subprocess.run(
        ["docker", "exec", "-i", "estudos-db", "psql", "-U", "postgres",
         "-d", "postgres", "-At", "-c",
         "select c.relname from pg_class c join pg_namespace n "
         "on n.oid=c.relnamespace where n.nspname='public' "
         "and c.relkind='r' and not c.relrowsecurity order by 1"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, timeout=60,
    )
    sem_rls = [x for x in rls.stdout.splitlines() if x.strip()]
    print(f"\nRLS TABELAS PUBLICAS SEM RLS {len(sem_rls)}")
    for nome in sem_rls:
        print("ALERTA tabela publica sem RLS:", nome)

    for cmd in (["df", "-h", "/"], ["free", "-h"], ["uptime"]):
        p = subprocess.run(cmd, stdout=subprocess.PIPE, text=True, timeout=30)
        print("\n" + p.stdout.strip())


if __name__ == "__main__":
    main()
