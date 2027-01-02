import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  test('frente1 imports duplicados fora', () {
    for (final fn in [
      'lib/anotacoes.dart',
      'lib/indice_lei_desktop.dart',
      'lib/lembretes.dart',
      'lib/pessoal.dart',
      'lib/tela_artigo_aberto.dart',
      'lib/tela_busca_leis.dart',
      'lib/tela_catalogo_completo.dart',
      'lib/tela_conteudo_legado.dart',
      'lib/tela_lei_aberta.dart',
      'lib/tela_menu_lateral.dart',
      'lib/tela_todas_funcoes.dart',
    ]) {
      final texto = ler(fn);
      expect("import 'rotas_deferred.dart';".allMatches(texto).length, 1,
          reason: fn);
    }
    final busca = ler('lib/busca_geral_inicio.dart');
    expect("import 'biblioteca_modelo.dart'".allMatches(busca).length, 1);
    expect("import 'tela_conteudo_legado.dart'".allMatches(busca).length, 1);
    final secoes = ler('lib/secoes_inicio.dart');
    expect("import 'rotas_deferred.dart'".allMatches(secoes).length, 1);
    expect(secoes, contains('TelaLicoes,'));
    final espaco = ler('lib/meu_espaco.dart');
    expect("import 'meu_espaco_modelos.dart';".allMatches(espaco).length, 1);
    expect("export 'meu_espaco_modelos.dart';".allMatches(espaco).length, 1);
    expect("import 'rotas_deferred.dart';".allMatches(espaco).length, 1);
  });

  test('frente1 biblioteca erro com tentar de novo nos 3 pontos', () {
    final biblioteca = ler('lib/biblioteca.dart');
    expect(biblioteca, contains('biblioteca-estatistica-tentar-de-novo'));
    expect(biblioteca, contains('biblioteca-livros-tentar-de-novo'));
    expect(biblioteca, contains('biblioteca-busca-tentar-de-novo'));
    expect('snap.hasError'.allMatches(biblioteca).length,
        greaterThanOrEqualTo(4));
  });

  test('frente1 selects com teto nomeado ou paginacao', () {
    expect(ler('lib/radar_dados.dart'), contains('.limit(600)'));
    expect(ler('lib/radar_dados.dart'), contains('pagina <= 10'));
    expect(ler('lib/conteudo_remoto.dart'),
        isNot(contains('limit(limite > 0 ? limite : 1000)')));
    expect(ler('lib/artigo_praticar_cp.dart'),
        contains("from('lei_seca_progresso')"));
    expect(ler('lib/artigo_praticar_cp.dart'), contains('.range(inicio, inicio + 999)'));
    expect(ler('lib/feed_posts_modelo.dart'), contains('.limit(200)'));
    // Regra 703: geracao ao vivo fora, sem upsert de resumo gerado.
    expect(ler('lib/resumos_dados.dart'), isNot(contains('ignoreDuplicates')));
  });

  test('frente1 funcao vazia escondida sem apagar rota', () {
    final catalogo = ler('lib/videoaulas_catalogo.dart');
    expect(catalogo, isNot(contains("'oab-segunda-fase',")));
    expect(catalogo, contains('videoaulas_oab_segunda_fase zerada'));
    final jurisprudencia = ler('lib/jurisprudencia.dart');
    expect(jurisprudencia, isNot(contains("tooltip: 'Mais coleções'")));
    expect(jurisprudencia, contains('_abrirMaisColecoes'));
    final biblioteca = ler('lib/biblioteca.dart');
    expect(biblioteca, isNot(contains("('oab', 'OAB')")));
  });

  test('frente1 push com trava de idempotencia', () {
    final geral = ler('supabase/functions/send-push/index.ts');
    expect(geral, contains('push_envios_gerais'));
    expect(geral, contains('ja_enviado: true'));
    final boletins = ler('supabase/functions/push-boletins/index.ts');
    expect(boletins, contains('boletim_push_envios'));
    final sql = ler('supabase/auditoria-frente1-2026-12-31.sql');
    expect(sql, contains('push_envios_gerais_unica_idx'));
    expect(sql, contains('boletim_push_envios_boletim_id_user_id_key'));
    expect(sql, contains('revoke all privileges on all tables in schema public from anon'));
    expect(sql, contains('alter default privileges'));
    // Aparelho registra pelo identificador novo do Firebase
    // (register e onRegistered), entao o envio usa fid nas 3
    // funcoes, nunca token, que e o campo do registro antigo.
    for (final fn in [
      'supabase/functions/send-push/index.ts',
      'supabase/functions/push-boletins/index.ts',
      'supabase/functions/trial-avisos/index.ts',
    ]) {
      expect(ler(fn), contains('fid: aparelho.token'), reason: fn);
      expect(ler(fn), isNot(contains('token: aparelho.token')), reason: fn);
    }
  });
}
