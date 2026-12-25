// Trava da regra 536: push dos boletins com categoria nas
// configuracoes de notificacao, Leis 9h, Concursos 20h e
// Noticias 21h ligados por padrao, registro automatico do token,
// disparo no servidor com capa, clique no player certo e trava
// de um push por pessoa por boletim.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:estudos_juridicos_flutter/deep_links.dart'
    show destinoPushVacatio, TipoRotaVacatio;
import 'package:estudos_juridicos_flutter/push_boletins.dart';

String ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('categoria Boletins com 3 tipos e horarios certos', () {
    expect(tiposPushBoletim.length, 3);
    expect(tiposPushBoletim[0].nome, 'Boletim de Leis');
    expect(tiposPushBoletim[0].horario, contains('9h'));
    expect(tiposPushBoletim[1].nome, 'Boletim de Concursos');
    expect(tiposPushBoletim[1].horario, contains('20h'));
    expect(tiposPushBoletim[2].nome, 'Boletim de Notícias');
    expect(tiposPushBoletim[2].horario, contains('21h'));
    for (final tipo in tiposPushBoletim) {
      expect(tipo.horario, contains('Brasília'));
    }
  });

  test('padrao ligado e desligado respeitado na conta', () {
    const padrao = PreferenciasPushBoletins();
    expect(padrao.leis && padrao.concursos && padrao.noticias, isTrue);
    final desligado = PreferenciasPushBoletins.deMapa(const {
      'boletim_leis_push': false,
      'boletim_concursos_push': true,
    });
    expect(desligado.leis, isFalse);
    expect(desligado.concursos, isTrue);
    // Sem coluna gravada vale ligado, padrao de quem permitiu.
    expect(desligado.noticias, isTrue);
    expect(desligado.paraConta()['boletim_leis_push'], isFalse);
  });

  testWidgets('tela da categoria mostra interruptores e resumo',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'push_boletim_noticias': false,
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CategoriaPushBoletins()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Boletins'), findsOneWidget);
    expect(find.text('Boletim de Leis'), findsOneWidget);
    expect(find.text('Boletim de Concursos'), findsOneWidget);
    expect(find.text('Boletim de Notícias'), findsOneWidget);
    expect(find.textContaining('Último push'), findsOneWidget);
    final interruptores =
        tester.widgetList<SwitchListTile>(find.byType(SwitchListTile)).toList();
    expect(interruptores.length, 3);
    expect(interruptores[0].value, isTrue);
    expect(interruptores[2].value, isFalse);
  });

  test('clique do push abre o boletim certo por tipo e id', () {
    final leis = destinoPushVacatio(
        {'deep_link': '/boletins/abc-1', 'boletim_tipo': 'juridico'});
    expect(leis?.tipo, TipoRotaVacatio.boletins);
    expect(leis?.id, 'abc-1');
    final noticias =
        destinoPushVacatio({'deep_link': '/boletins-noticias/abc-2'});
    expect(noticias?.tipo, TipoRotaVacatio.boletinsNoticias);
    expect(noticias?.id, 'abc-2');
    final concursos =
        destinoPushVacatio({'deep_link': '/boletins-concursos/abc-3'});
    expect(concursos?.tipo, TipoRotaVacatio.boletinsConcursos);
    expect(concursos?.id, 'abc-3');
  });

  test('token registra sozinho, sem depender de botao manual', () {
    final servicos = ler('lib/conta_servicos.dart');
    expect(servicos, contains('registrarSePermitido'));
    expect(servicos, contains('getNotificationSettings'));
    expect(servicos, contains('onAuthStateChange'));
    // Permissao do primeiro play, regra 479, tambem registra.
    expect(servicos, contains('if (permitido) unawaited'));
    final main = ler('lib/main.dart');
    expect(main, contains('PushService.registrarSePermitido()'));
  });

  test('configuracao de notificacao tem a categoria Boletins', () {
    final conta = ler('lib/conta_planos.dart');
    expect(conta, contains('CategoriaPushBoletins'));
    expect(conta, contains('Lembretes e boletins'));
  });

  test('servidor nao duplica, exige audio completo e capa', () {
    final funcao = ler('supabase/functions/push-boletins/index.ts');
    // Trava reivindicada antes do envio, linha unica no banco.
    expect(funcao, contains("from(\"boletim_push_envios\")"));
    expect(funcao, contains('ja_enviados'));
    // Audio em todas as cenas, sem generico sem boletim pronto.
    expect(funcao, contains('audio_url'));
    expect(funcao, contains('sem_boletim_pronto_com_audio_completo'));
    // Sem credencial nao queima a trava de ninguem.
    expect(funcao, contains('sem_credencial_fcm'));
    // Capa da primeira cena e clique por tipo com id.
    expect(funcao, contains('imagem_url'));
    expect(funcao, contains('/boletins-noticias'));
    expect(funcao, contains('/boletins-concursos'));
    // Desligado na conta respeitado por tipo.
    expect(funcao, contains('boletim_leis_push'));
    expect(funcao, contains('boletim_concursos_push'));
    expect(funcao, contains('boletim_noticias_push'));
    // Teste limitado a uma pessoa.
    expect(funcao, contains('somente_user_id'));

    final sql = ler('supabase/push-boletins-2026-12-23.sql');
    expect(sql, contains('unique (boletim_id, user_id)'));
    expect(sql, contains('boletim_leis_push boolean not null default true'));
    expect(sql, contains('boletim_push_resumo'));
  });

  test('push em primeiro plano mostra capa grande', () {
    final google = ler('lib/google_servicos_base.dart');
    expect(google, contains('BigPictureStyleInformation'));
    expect(google, contains("mensagem.data['image']"));
  });
}
