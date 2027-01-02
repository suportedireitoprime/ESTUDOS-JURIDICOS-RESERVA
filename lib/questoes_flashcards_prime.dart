// Questoes e Flashcards com a mecanica do APP.PRIME, ligados ao
// Supabase novo. Referencia somente leitura: useQuestoes.ts,
// ResolverPadrao.tsx, useQuestoesExtras.ts, useFlashcardsEngine.ts e
// flashcardsQueries.ts. Sem RPC ou tabela importada, cai nas tabelas
// reais disponiveis e mostra vazio honesto, nunca conteudo inventado.
import 'registro_erros.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart'
    show HapticFeedback, KeyDownEvent, LogicalKeyboardKey;
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'design_vacatio.dart'
    show BrilhoAmbiente, PesoNormalSemNegritoForcadoEstudos;
import 'fase2_conta_local.dart';
import 'main.dart';
import 'tela_conteudo_legado.dart';
import 'metricas_supabase.dart';
import 'paginacao_postgrest.dart';
import 'transicoes_pagina.dart' show TransicaoConteudoResponsivaEstudos;
import 'velocidade_percebida_estudos.dart' show EsqueletoListaEstudos;
// Regra 598: arquivo gigante quebrado em partes da mesma
// biblioteca, tela, lista, player e dados separados, sem
// mudar comportamento. Quem importa continua importando
// questoes_flashcards_prime.dart, parte nao se importa direto.
part 'questoes_flashcards_prime_dados.dart';
part 'questoes_flashcards_prime_gateway.dart';
part 'questoes_flashcards_prime_componentes.dart';
part 'questoes_flashcards_prime_tela_questoes.dart';
part 'questoes_flashcards_prime_tela_flashcards.dart';
