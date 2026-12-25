// Frente B, uso real: fila local de metricas e favoritos, downloads
// offline simultaneos sem perder registro, armazenamento seguro e
// lembrete que nao religa nem duplica.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/main.dart';
import 'package:estudos_juridicos_flutter/metricas_supabase.dart';
import 'package:estudos_juridicos_flutter/offline_downloads.dart';
import 'package:estudos_juridicos_flutter/offline_store_io.dart';
import 'package:estudos_juridicos_flutter/lembretes.dart';

final _mp3 = <int>[0x49, 0x44, 0x33, ...List.filled(200, 7)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('fila local de metricas', () {
    test('favorito ligado e desligado sem rede guarda so o final', () {
      var fila = mesclarFilaMetricas(const [], {
        'acao': 'favorito_ligar',
        'dedupe': 'favorito:lei:cp',
      });
      fila = mesclarFilaMetricas(fila, {
        'acao': 'favorito_desligar',
        'dedupe': 'favorito:lei:cp',
      });
      expect(fila.length, 1);
      expect(fila.single['acao'], 'favorito_desligar');
    });

    test('sessao de estudo sem dedupe conta cada uma e fila tem teto',
        () {
      var fila = <Map<String, dynamic>>[];
      for (var i = 0; i < 5; i++) {
        fila = mesclarFilaMetricas(
            fila, {'acao': 'insert', 'ordem': i}, maximo: 3);
      }
      expect(fila.map((f) => f['ordem']), [2, 3, 4]);
    });

    test('favorito pendente aparece e some, outra conta nao vaza', () {
      final fila = <Map<String, dynamic>>[
        {
          'acao': 'favorito_ligar',
          'user_id': 'u1',
          'dados': {'feature_key': 'favorito_lei', 'scope_value': 'cp'},
        },
        {
          'acao': 'favorito_desligar',
          'user_id': 'u1',
          'dados': {'feature_key': 'favorito_lei', 'scope_value': 'cf'},
        },
        {
          'acao': 'favorito_ligar',
          'user_id': 'u2',
          'dados': {'feature_key': 'favorito_lei', 'scope_value': 'eca'},
        },
      ];
      expect(aplicarFavoritosPendentes({'cf'}, fila, 'lei', 'u1'), {'cp'});
    });
  });

  group('offline simultaneo', () {
    late Directory pasta;
    late ServicoDownloadsOfflineVacatio servico;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      pasta = await Directory.systemTemp.createTemp('frente-b-offline');
      servico = ServicoDownloadsOfflineVacatio(
        armazenamento: ArmazenamentoOfflineDisco(raiz: pasta),
        cliente: MockClient((request) async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return http.Response.bytes(_mp3, 200,
              headers: {'content-type': 'audio/mpeg'});
        }),
        espacoLivreBytes: () async => 1000000,
      );
    });

    tearDown(() async {
      if (await pasta.exists()) await pasta.delete(recursive: true);
    });

    test('seis audios ao mesmo tempo registram os seis', () async {
      await Future.wait([
        for (var i = 0; i < 6; i++)
          servico.baixarAudio(
            id: 'audioaula:$i',
            titulo: 'Aula $i',
            url: 'https://exemplo.test/aula-$i.mp3',
          ),
      ]);
      final itens = await servico.itens();
      expect(itens.length, 6);
      expect(itens.map((i) => i.id).toSet().length, 6);
      for (final item in itens) {
        expect(item.bytes, _mp3.length);
      }
    });

    test('mesmo item pedido duas vezes baixa uma vez so', () async {
      final resultados = await Future.wait([
        servico.baixarAudio(
            id: 'audioaula:1',
            titulo: 'Aula 1',
            url: 'https://exemplo.test/aula-1.mp3'),
        servico.baixarAudio(
            id: 'audioaula:1',
            titulo: 'Aula 1',
            url: 'https://exemplo.test/aula-1.mp3'),
      ]);
      expect(resultados[0].id, resultados[1].id);
      expect((await servico.itens()).length, 1);
    });

    test('apagar pasta vazia nao apaga a raiz e listar usa barra comum',
        () async {
      final armazenamento = ArmazenamentoOfflineDisco(raiz: pasta);
      await armazenamento.gravarBytes(
          'leitura-nativa/livro__1/content.json', [123, 125]);
      await armazenamento.apagarPasta('');
      await armazenamento.apagarPasta('..');
      final arquivos = await armazenamento.listar('leitura-nativa');
      expect(arquivos.length, 1);
      expect(arquivos.single.caminhoRelativo,
          'leitura-nativa/livro__1/content.json');
      expect(await armazenamento.lerBytes('leitura-nativa\\livro__1\\content.json'),
          [123, 125]);
    });
  });

  group('lembretes sem repetir', () {
    test('editar desligado nao religa e horario sai valido', () {
      const lembrete = LembreteLeituraVacatio(
        id: 'abc',
        enabled: false,
        title: 'Ler CP',
        timeOfDay: '25:99',
        daysOfWeek: [1, 1, 3],
      );
      final payload = lembrete.paraSalvar('u1', canais: const ['local']);
      expect(payload['enabled'], isFalse);
      expect(payload['time_of_day'], '23:59:00');
      expect(payload['days_of_week'], [1, 3]);
    });

    test('mapa da base com dia repetido, invalido e texto nao quebra',
        () {
      final config = ConfigLembreteEstudoVacatio.deMapa({
        'id': 'x',
        'dias': ['seg', 'seg', 'xyz', 'qua'],
        'horario': '9:5:00',
      });
      expect(config.dias, ['seg', 'qua']);
      expect(config.horario, '09:05');
      final leitura = LembreteLeituraVacatio.deMapa({
        'id': 'y',
        'days_of_week': [0, '1', 1, 9, 'lixo'],
        'time_of_day': 'lixo',
      });
      expect(leitura.daysOfWeek, [0, 1]);
      expect(leitura.timeOfDay, '20:00');
      expect(horarioCurtoLembreteVacatio(null, padrao: '09:00'), '09:00');
    });
  });
}
