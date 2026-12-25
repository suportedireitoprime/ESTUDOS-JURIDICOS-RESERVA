// Fase 2: dono e migracao, fila offline com dedupe e drenagem,
// favoritos numa verdade so, Drive com lista fechada e erro com
// tentar de novo diferente de vazio.
import 'package:estudos_juridicos_flutter/fase2_conta_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('dado local com dono e migracao', () {
    test('legado migra uma vez e a conta seguinte nao herda', () async {
      SharedPreferences.setMockInitialValues({
        'favoritos': ['lei-a', 'lei-b'],
      });
      final daPrimeira =
          await lerListaComDono('favoritos', userId: 'conta-1');
      expect(daPrimeira, ['lei-a', 'lei-b']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('favoritos'), isFalse);
      final daSegunda =
          await lerListaComDono('favoritos', userId: 'conta-2');
      expect(daSegunda, isEmpty);
      // Legado reaparecido nao entra em conta ja migrada.
      await prefs.setStringList('favoritos', ['plantado']);
      expect(await lerListaComDono('favoritos', userId: 'conta-1'),
          ['lei-a', 'lei-b']);
      expect(prefs.containsKey('favoritos'), isFalse);
    });

    test('gaveta com dono vence o legado', () async {
      SharedPreferences.setMockInitialValues({
        'favoritos': ['antigo'],
        'u:conta-1:favoritos': ['atual'],
      });
      expect(await lerListaComDono('favoritos', userId: 'conta-1'),
          ['atual']);
    });
  });

  group('fila offline drena com dedupe', () {
    test('dedupe guarda o estado final e o teto descarta o antigo',
        () {
      var fila = <Map<String, dynamic>>[];
      fila = mesclarFilaOffline(
          fila, {'card_id': '1', 'status': 'revisar', '_dedupe': 'c1'});
      fila = mesclarFilaOffline(fila,
          {'card_id': '1', 'status': 'compreendido', '_dedupe': 'c1'});
      expect(fila, hasLength(1));
      expect(fila.single['status'], 'compreendido');
      for (var i = 0; i < 5; i++) {
        fila = mesclarFilaOffline(
            fila, {'n': i, '_dedupe': 'n$i'},
            maximo: 3);
      }
      expect(fila, hasLength(3));
      expect(fila.last['n'], 4);
    });

    test('drena na ordem, para no erro e nao sobe item de outra conta',
        () async {
      SharedPreferences.setMockInitialValues({});
      await enfileirarOffline('fila_v1', {'n': 1, '_dedupe': 'a'},
          userId: 'conta-1');
      await enfileirarOffline('fila_v1', {'n': 2, '_dedupe': 'b'},
          userId: 'conta-2');
      await enfileirarOffline('fila_v1', {'n': 3, '_dedupe': 'c'},
          userId: 'conta-1');
      final enviados = <int>[];
      var resultado = await drenarFilaOffline(
        'fila_v1',
        userId: 'conta-1',
        enviar: (item) async {
          if (item['n'] == 3) throw StateError('sem rede');
          enviados.add(item['n'] as int);
          expect(item.containsKey('_dedupe'), isFalse);
        },
      );
      expect(enviados, [1]);
      expect(resultado.enviados, 1);
      // A fila ja nasce separada por conta: o item da conta-2 nem
      // entra nesta drenagem, fica na gaveta dela.
      expect(resultado.restantes, 1);
      resultado = await drenarFilaOffline(
        'fila_v1',
        userId: 'conta-1',
        enviar: (item) async => enviados.add(item['n'] as int),
      );
      expect(enviados, [1, 3]);
      expect(resultado.restantes, 0);
      final daOutra = await itensFilaOffline('fila_v1', userId: 'conta-2');
      expect(daOutra.single['n'], 2);
    });

    test('item corrompido nao trava a drenagem', () async {
      SharedPreferences.setMockInitialValues({
        'u:conta-1:fila_v1': ['{quebrado', '{"n":7,"user_id":"conta-1"}'],
      });
      final enviados = <int>[];
      final resultado = await drenarFilaOffline(
        'fila_v1',
        userId: 'conta-1',
        enviar: (item) async => enviados.add(item['n'] as int),
      );
      expect(enviados, [7]);
      expect(resultado.restantes, 0);
    });
  });

  group('favoritos numa verdade so', () {
    test('exclusao registrada vence conta e aparelho', () {
      final mesclado = mesclarFavoritos(
        daConta: {'a', 'b'},
        doAparelho: {'b', 'c'},
        excluidos: {'b'},
      );
      expect(mesclado, {'a', 'c'});
    });

    test('exclusao registrada fica com dono', () async {
      SharedPreferences.setMockInitialValues({});
      await registrarExclusaoFavorito('fav_excluidos', 'x',
          excluido: true, userId: 'conta-1');
      expect(await lerListaComDono('fav_excluidos', userId: 'conta-1'),
          ['x']);
      expect(await lerListaComDono('fav_excluidos', userId: 'conta-2'),
          isEmpty);
      await registrarExclusaoFavorito('fav_excluidos', 'x',
          excluido: false, userId: 'conta-1');
      expect(await lerListaComDono('fav_excluidos', userId: 'conta-1'),
          isEmpty);
    });
  });

  group('Drive com lista fechada', () {
    test('backup adulterado nao planta chave nem historico de chat',
        () {
      final filtrado = filtrarBackupDrive({
        'favoritos': ['lei-a'],
        'u:conta-1:pilulas_favoritos_v1': '[]',
        'grifo_CP_Art. 121': true,
        'chat_historico': 'conversa inteira',
        'telefone': '11999999999',
        'email': 'pessoa@exemplo.com',
        'token_sessao': 'abc',
        'chave_plantada': 'valor',
      });
      expect(filtrado.keys,
          containsAll(['favoritos', 'pilulas_favoritos_v1', 'grifo_CP_Art. 121']));
      expect(filtrado, hasLength(3));
    });

    test('formato e tamanho sao conferidos', () {
      expect(valorBackupDriveValido('favoritos', ['a']), isTrue);
      expect(valorBackupDriveValido('favoritos', [1, 2]), isFalse);
      expect(valorBackupDriveValido('favoritos', 'x' * 300000), isFalse);
      expect(
          valorBackupDriveValido(
              'questoes_cadernos_locais_v1', List.filled(5001, 'a')),
          isFalse);
      expect(valorBackupDriveValido('chat_historico', 'oi'), isFalse);
    });
  });

  testWidgets('erro tem tentar de novo e vazio nao tem', (tester) async {
    var tentou = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ErroTentarDeNovo(onTentar: () => tentou++),
      ),
    ));
    expect(find.text('Tentar de novo'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));
    expect(tentou, 1);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: VazioCarregamento(texto: 'Nada aqui ainda.')),
    ));
    expect(find.text('Nada aqui ainda.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsNothing);
  });
}
