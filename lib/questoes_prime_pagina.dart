// Pagina Questoes 100% APP.PRIME (github.com/suportedireitoprime/APP.PRIME,
// somente leitura): hub com hero de desempenho, Filtro Rapido, atalhos
// Historico, Cadernos, Revisao e Desempenho, areas com contagem, e as
// subpaginas Cadernos, Desafios, Conquistas, Desempenho, Historico e
// Lembretes. Ligado ao Supabase Estudos: questoes_areas, questoes_cargos,
// questoes_desempenho, questoes_sortear, questoes_filtrar,
// questoes_para_revisar, questoes_respostas, questoes_cadernos,
// questoes_desafio_status, questoes_desafios_progresso,
// questoes_sessoes_historico, questoes_lembretes e favoritos da conta.
// Sem chave, sem login ou sem tabela, mostra vazio honesto e espelho local.
import 'registro_erros.dart';

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'contagem_inicio_praticar.dart';
import 'folha_atalho_estudos.dart';
import 'main.dart';
import 'praticar_padrao_estudos.dart';
import 'metricas_supabase.dart';
import 'questoes_flashcards_prime.dart';
import 'trilha_praticar.dart';
import 'velocidade_percebida_estudos.dart' show EsqueletoListaEstudos;

// Regra 598: arquivo gigante quebrado em partes da mesma biblioteca,
// tela, atalhos, lista, player e dados separados, sem mudar
// comportamento. Importar este arquivo, parte nao se importa direto.
part 'questoes_prime_pagina_apoio.dart';
part 'questoes_prime_pagina_tela.dart';
part 'questoes_prime_pagina_atalhos.dart';
part 'questoes_prime_pagina_filtro.dart';
