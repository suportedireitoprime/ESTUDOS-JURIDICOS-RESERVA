import 'dart:async';
import 'dart:io';

import 'package:estudos_juridicos_flutter/carregamento_honesto.dart';
import 'package:estudos_juridicos_flutter/professor.dart'
    show deteccaoAtividadeProfessor, setupEconomicoProfessorLive;
import 'package:estudos_juridicos_flutter/professor_modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  test('prazo honesto estoura em vez de girar para sempre', () async {
    final nunca = Completer<int>().future;
    await expectLater(
      nunca.comPrazoHonesto(const Duration(milliseconds: 10)),
      throwsA(isA<TimeoutException>()),
    );
    expect(prazoCarregamentoPadraoEstudos, const Duration(seconds: 20));
  });

  testWidgets('erro honesto mostra mensagem e tentar de novo',
      (tester) async {
    var tentou = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErroCarregamentoHonestoEstudos(
            mensagem: 'Não consegui ler agora.',
            aoTentarDeNovo: () => tentou++,
          ),
        ),
      ),
    );
    expect(find.text('Não consegui ler agora.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('erro-carregamento-tentar-de-novo')));
    expect(tentou, 1);
  });

  test('teto do Professor ligado na constante e travado local', () {
    final token = TokenProfessor.deJson({
      'token': 'abc',
      'modelo': 'gemini-live-1',
      'limiteSegundos': 9999,
      'alertaCustoUsd': 9.0,
      'tetoCustoUsd': 9.0,
    });
    expect(token.limiteSegundos, 300);
    expect(token.tetoCustoUsd, 0.15);
    expect(token.alertaCustoUsd, lessThanOrEqualTo(token.tetoCustoUsd));
    final modelos = ler('lib/professor_modelos.dart');
    expect(modelos.contains('tetoCustoProfessorLiveUsd'), isTrue);
    expect(modelos.contains('alertaCustoProfessorLiveUsd'), isTrue);
  });

  test('deteccao de atividade espelha o setup economico', () {
    expect(
      setupEconomicoProfessorLive['realtimeInputConfig'],
      deteccaoAtividadeProfessor,
    );
  });

  test('telas nomeadas com prazo e erro honesto', () {
    final conta = ler('lib/conta_planos.dart');
    final praticar = ler('lib/praticar.dart');
    final espaco = ler('lib/meu_espaco.dart');
    final estatistica = ler('lib/estatisticas_pessoa.dart');
    final dados = ler('lib/estudos_dados.dart');
    final checkout = ler('lib/checkout_vacatio.dart');
    expect('comPrazoHonesto'.allMatches(conta).length, greaterThanOrEqualTo(4));
    expect(conta.contains('Não consegui ler sua conta agora'), isTrue);
    expect('comPrazoHonesto'.allMatches(praticar).length, 3);
    expect(praticar.contains('ErroCarregamentoHonestoEstudos'), isTrue);
    expect(espaco.contains('_parcial'), isTrue);
    expect(estatistica.contains('sessoesComErroHonesto'), isTrue);
    expect(estatistica.contains('snap.hasError'), isTrue);
    expect(dados.contains('sessoesComErroHonesto'), isTrue);
    expect(checkout.contains('timeout(const Duration(seconds: 30))'), isTrue);
  });

  test('listas altas preguicosas e busca com teto de exibicao', () {
    final transcricao = ler('lib/transcricao_sincronizada.dart');
    final lei = ler('lib/tela_lei_aberta.dart');
    final normas = ler('lib/internas_normas.dart');
    final mapas = ler('lib/mapas_mentais_prime_tela.dart');
    final busca = ler('lib/busca_universal.dart');
    expect(transcricao.contains('ListView.builder'), isTrue);
    expect(transcricao.contains('if (!ehAtual)'), isTrue);
    expect(lei.contains('SliverList.builder'), isTrue);
    expect(lei.contains('mostrarArtigosLei'), isTrue);
    expect(normas.contains('SliverList.builder'), isTrue);
    expect(mapas.contains('SliverGrid.builder'), isTrue);
    expect(busca.contains('_limiteExibicaoCategoria = 60'), isTrue);
    expect(busca.contains('? 6 : 10000'), isFalse);
  });

  test('tela sem entrada ligada e orfaos nomeados', () {
    final rotas = ler('lib/rotas_deferred.dart');
    final admin = ler('lib/admin_funcoes.dart');
    expect(rotas.contains('TelaAdminAnimacoesMotor1829Deferred'), isTrue);
    expect(admin.contains('/admin-animacoes-joao'), isTrue);
    expect(ler('lib/modo_foco_artigo.dart').contains('Sem entrada'), isTrue);
    expect(ler('lib/horus_personagem.dart').contains('Sem entrada'), isTrue);
    expect(ler('lib/previews_estudos.dart').contains('desenvolvimento'),
        isTrue);
    expect(ler('lib/checkout_vacatio.dart')
        .contains('temporizadorCadaSegundoEstudos'), isTrue);
    expect(ler('lib/professor.dart')
        .contains('temporizadorCadaSegundoEstudos'), isTrue);
  });
}
