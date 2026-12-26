// Pílulas, tela nova.
// Convertido da rota /pilulas do Vacatio real: pages/Pilulas.tsx,
// data/pilulas.ts, data/pilulas100.ts, lib/pilulasPessoais.ts e a regra
// de categorias de data/leisCatalog.ts. Painel padrao do Aprenda em
// audio igual Aulas Interativas, ordem de Wesley em 2026-12-23: bordas
// arredondadas, busca encaixada atras do painel, atalhos Em Alta,
// Favoritos, Recentes e Desempenho abrindo tela nova dedicada,
// codigos principais e Explorar Catalogo embaixo igual Vade Mecum e
// Lei Seca, sem carrossel Em Alta, sem Mais no catalogo e sem Outros
// codigos repetindo o que ja esta no catalogo. Tocar na categoria
// lista as leis dela, tocar na lei abre os artigos com audio real
// onde existe, artigo em breve sem audio inventado.
// Os artigos de cada lei vêm de vade_mecum_artigos no Supabase,
// com cache local por lei, arquitetura de Mason em 2026-12-21.
// Áudio só existe onde o real confirma: as 100 pílulas de
// [pilulasDisponiveis], no padrão R2
// pilulas/<slug>/artigo-<numero>.mp3, com slug de [slugsR2Pilulas]
// conferido no CATALOGO_R2 real (clt, eca e lei-8112, sem nome longo).
// Tocar abre o player global com a fila das pílulas da lei, e fechar a
// folha mantém o áudio no miniplayer cápsula.
import 'dart:async';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'capa_lei.dart' show assetCapaLeiMini;
import 'constituicoes_antigas.dart';
import 'conteudo_remoto.dart';
import 'design_vacatio.dart'
    show
        BuscaListaAudioEstudos,
        EsqueletoListaAudioEstudos,
        ExplorarCatalogoVacatio,
        GradeCodigosAudioEstudos,
        ItemCodigoAudioEstudos,
        ItemCatalogoVacatio,
        ItemFolhaAtalhoAprendaAudio,
        ItemListaAudioEstudos,
        ItemTituloAudioEstudos,
        PainelAprendaAudioEstudos,
        ProgressoListaAudioEstudos,
        TituloSecaoAudioEstudos,
        TitulosCapitulosAudioEstudos,
        acoesPadraoAudioEstudos;
import 'estrutura_progresso.dart';
import 'fase2_conta_local.dart';
import 'player_global.dart';
import 'r2_compartilhado.dart';
import 'icones_lei_pilulas.dart';
export 'icones_lei_pilulas.dart';
import 'rolagem_fluida.dart'
    show
        AcoesFlutuantesVoltarPesquisarEstudos,
        BotaoVoltarTopoEstudos,
        subirEFocarBuscaEstudos;
// Regra 598: arquivo gigante quebrado em partes da mesma
// biblioteca, tela, lista, player e dados separados, sem
// mudar comportamento. Quem importa continua importando
// pilulas.dart, parte nao se importa direto.
part 'pilulas_dados.dart';
part 'pilulas_catalogo_leis.dart';
part 'pilulas_catalogo_final.dart';
part 'pilulas_areas.dart';
part 'pilulas_areas_final.dart';
part 'pilulas_disponiveis.dart';
part 'pilulas_tela.dart';
part 'pilulas_tela_apoio.dart';
part 'pilulas_atalho.dart';
