// Pílulas do Vacatio Flutter, tela nova.
//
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
//
// Os artigos de cada lei vêm de vade_mecum_artigos no Supabase,
// com cache local por lei, arquitetura de Mason em 2026-12-21.
// Regra 654: as 6.728 pílulas já produzidas das 10 leis
// principais estão ligadas pelo catálogo da tabela
// pilulas_catalogo no Supabase, texto no banco e áudio no R2
// no padrão pilulas/<slug>/artigo-<numero>.mp3, com slug de
// slug_r2 da linha, reserva [slugsR2PilulasReserva]. As 100 de [pilulasDisponiveis] seguem
// como prévia instantânea dos artigos 1 a 10, regra 642.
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
        TituloSecaoAudioEstudos,
        TitulosCapitulosAudioEstudos,
        acoesPadraoAudioEstudos,
        corFundoBrancoEstudos;
import 'estrutura_progresso.dart';
import 'fase2_conta_local.dart';
import 'player_global.dart';
import 'resumos_contagem_estudos.dart' show carregarResumoPilulasLeiArea;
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
part 'pilulas_areas.dart';
part 'pilulas_disponiveis.dart';
part 'pilulas_tela.dart';
part 'pilulas_atalho.dart';
