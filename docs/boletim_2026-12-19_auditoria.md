# Auditoria — Boletins Jurídicos e de Notícias (`2026-12-19`)

## 1. Diagnóstico do Supabase Estudos (`https://api-estudos.direitoprime.com.br`)

Verificação somente-leitura realizada em `2026-12-19`:

| Tabela | Status | Registros | Observação |
| --- | --- | ---: | --- |
| `noticias_juridicas` | ✅ Existe | 42 | Todos de `2026-12-18` (`30 Concursos`, `12 OAB`, fontes `gran_concursos` e `gran_oab`) |
| `boletins_juridicos` | ❌ Ausente (`PGRST205`) | — | Schema pronto em `docs/sql/boletins_juridicos_schema.sql` |
| `resenha_diaria` | ❌ Ausente (`PGRST205`) | — | Necessária para coletar leis/decretos/MPs do DOU |
| `boletim_likes` | ❌ Ausente (`PGRST205`) | — | Curtidas por cena no player |
| `boletim_comentarios` | ❌ Ausente (`PGRST205`) | — | Comentários por cena no player |
| `boletim_tipo_imagens` | ❌ Ausente (`PGRST205`) | — | Cores e imagens por tipo de norma (seed incluído no SQL) |
| `boletim_config` | ❌ Ausente (`PGRST205`) | — | Vozes (`Sulafat` / `Kore`), prompts e `max_normas = 6` |

## 2. Diagnóstico do R2 Compartilhado e Áudios (`VACATIO-APP`)

Bucket `https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev` (`r2BaseCompartilhado`):

- ✅ `boletins/news-bg.mp3` — **HTTP 200** (`1.071.063 bytes`, `audio/mpeg`)
- ✅ `boletins/lei-padrao.webp` — **HTTP 200** (`46.884 bytes`)
- ✅ `boletins/capa-juridico.webp` — **HTTP 200** (`53.196 bytes`)
- ✅ `boletins/capa-noticias.webp` — **HTTP 200** (`57.014 bytes`)
- ❌ `boletins/swoosh.mp3` — **HTTP 404** (adicionado localmente em `assets/audio/swoosh.mp3`, `33.792 bytes`, copiado de `VACATIO-APP/remotion-boletim/public/swoosh.mp3`)

## 3. Auditoria de Conteúdo (`2026-12-19`)

### Boletim Jurídico (Leis do DOU)
- `2026-12-19` é sábado e a tabela `resenha_diaria` ainda não existe no Supabase Estudos.
- Seguindo a regra do `VACATIO-APP`, **não inventamos leis falsas**: o dia deve ser registrado como `status = 'sem_leis'` até que a coleta oficial do DOU alimente `resenha_diaria`.

### Boletim de Notícias (10 registros reais de `noticias_juridicas`, `2026-12-18`)
1. `Concurso DPE PI: regulamento publicado; saiba mais!` (`gran_concursos`) — ⚠️ *auditoria: resumo cita "maio de 2023" embora esteja datado `2026-12-18` (matéria atualizada/republicada pelo Gran).*
2. `Concursos Defensorias Públicas 2027: confira os certames!` (`gran_concursos`)
3. `Concurso DPU Defensor: banca definida; edital iminente!` (`gran_concursos`) — cita Dispensa nº 299/2026, homologada em 17/12/2026.
4. `Concurso Franca SP: oferta iniciais de até R$ 6,4 mil! Confira` (`gran_concursos`)
5. `Concurso DPE RN Defensor paga R$ 32,3 mil; inscrições abertas!` (`gran_concursos`)
6. `Concurso Público: 1.756 vagas abertas nesta sexta-feira (18/12)` (`gran_concursos`)
7. `Concurso Quiterianópolis CE: publicado! São 67 vagas; veja!` (`gran_concursos`)
8. `Concurso DPU Defensor: Cebraspe é definido como banca; veja!` (`gran_concursos`) — ⚠️ *mesma pauta do item 3 (deduplicar antes de publicar com TTS).*
9. `Concurso AGU 403 vagas solicitadas! Inicial de R$ 8,7 mil` (`gran_concursos`) — ⚠️ *resumo cita movimentação de janeiro de 2026.*
10. `Concurso Lajeado Grande SC: SAIU! Inicial de até R$ 8,7 mil!` (`gran_concursos`)

## 4. Próximo passo para publicar com narração TTS
1. Executar `docs/sql/boletins_juridicos_schema.sql` no SQL Editor do Supabase Estudos (`api-estudos.direitoprime.com.br`).
2. Configurar a coleta de `resenha_diaria` (DOU) na VPS/Muse.
3. Gerar narração TTS **somente via Muse ou com aprovação explícita de custo** (Regra 22). Até lá, o app carrega o preview textual real das notícias com trilha `news-bg.mp3` (ducking `0.06` / `0.12`), `swoosh.mp3` (`0.60`) e transições idênticas ao `VACATIO-APP`.
