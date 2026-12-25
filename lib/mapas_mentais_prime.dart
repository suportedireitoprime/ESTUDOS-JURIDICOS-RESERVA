// Mapas Mentais convertido do APP.PRIME:
// MapasMentaisHeader, Grid, Detalhes, FormatModal, Sobre e Viewer.
// Categorias, busca, favoritos, recentes, sugeridos, formatos e
// geração usam o mesmo contrato visual-juridico-gerar e a tabela
// visuais_juridicos. Sem tabela ou função no banco novo, a tela
// mostra o erro real e não finge mapa pronto.
import 'registro_erros.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;

import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'conta_planos.dart';
import 'conteudo_remoto.dart';
import 'estrutura_progresso.dart';
import 'design_vacatio.dart'
    show
        BrilhoAmbiente,
        DesignVacatioTokens,
        sombrasContornoTituloCardEstudos;
import 'mapa_mental_aprofundamento.dart';
import 'mapa_narracao_player.dart';
import 'mapa_palavra_chave.dart';
import 'rolagem_fluida.dart' show fisicaCarrosselEstudos;
import 'json_lotes.dart';
import 'mapa_pdf_export.dart';
import 'metricas_supabase.dart';
import 'resumos.dart' show carregarSubtemasResumos, carregarTemasResumos;
import 'resumos_catalogo_prime.dart';
import 'zoom_entrada_capa.dart';

// Regra 598: arquivo gigante quebrado em partes da mesma
// biblioteca, tela, lista, player e dados separados, sem
// mudar comportamento. Quem importa continua importando
// mapas_mentais_prime.dart, parte nao se importa direto.
part 'mapas_mentais_prime_dados.dart';
part 'mapas_mentais_prime_funcoes.dart';
part 'mapas_mentais_prime_componentes.dart';
part 'mapas_mentais_prime_tela.dart';
part 'mapas_mentais_prime_visualizador.dart';
part 'mapas_mentais_prime_folha_pdf.dart';
part 'mapas_mentais_prime_diagrama.dart';
