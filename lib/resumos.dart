// Resumos Juridicos convertido do Vacatio real:
// pages/resumos-juridicos/ResumosJuridicosAreas.tsx,
// ResumosJuridicosTemas.tsx, ResumosJuridicosSubtemas.tsx e
// components/resumos-juridicos/ResumoJuridicoReaderSheet.tsx com
// CornellView, FeynmanView e metodologias.ts.
//
// Hierarquia real da base, sem dado inventado: tabela
// resumos_juridicos (area, tema, ordem_tema, subtema,
// ordem_subtema, markdown, exemplos, termos) e tabela
// resumo_metodologias (resumo_id, metodo, conteudo) para Cornell e
// Feynman ja gerados. Metodo que falta gera pela funcao
// assistente-juridica, recurso resumos: destino, modelo, Premium e
// cota sao do servidor. Se nao responder, estado honesto com tentar
// de novo, sem gastar a cota do Mason.
import 'registro_erros.dart';
import 'tema_estudos.dart'
    show BotaoVoltarEstudos, leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;
import 'transicoes_pagina.dart' show RotaPaginaEstudos;
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_resumos.dart' show montarResumoArtigo;
import 'auth_config.dart';
import 'paginacao_postgrest.dart';
import 'estrutura_progresso.dart';
import 'ia_servidor.dart';
import 'design_vacatio.dart'
    show
        BuscaListaAudioEstudos,
        EsqueletoListaAudioEstudos,
        ExplorarCatalogoVacatio,
        FiltrosListaAudioEstudos,
        ItemListaAudioEstudos,
        PainelAprendaAudioEstudos,
        ProgressoListaAudioEstudos,
        TituloSecaoAudioEstudos,
        TituloSecaoVacatio,
        acoesPadraoAudioEstudos,
        itensCatalogoVacatio,
        voltarEstudos;
import 'rolagem_fluida.dart'
    show
        BotoesFlutuantesVoltarPesquisarColunaEstudos,
        fisicaCarrosselEstudos,
        subirEFocarBuscaEstudos;
import 'metricas_supabase.dart';
import 'player_global.dart';
import 'r2_compartilhado.dart'; 
import 'resumos_catalogo_prime.dart';
import 'resumos_cornell_cp.dart';
import 'resumos_feynman_cp.dart';
import 'resumos_fluxograma_cp.dart';
import 'resumos_lei_seca.dart' show SecaoResumosLeiSeca;
import 'resumos_sq3r_comparativas_cp.dart';

export 'resumos_lei_seca.dart';

/// Verde esmeralda oficial dos Resumos no APP.PRIME.

// Regra 598: arquivo gigante quebrado em partes da mesma
// biblioteca, tela, lista, player e dados separados, sem
// mudar comportamento. Quem importa continua importando
// resumos.dart, parte nao se importa direto.
part 'resumos_dados.dart';
part 'resumos_markdown.dart';
part 'resumos_tela.dart';
part 'resumos_atalhos.dart';
part 'resumos_leitor.dart';
