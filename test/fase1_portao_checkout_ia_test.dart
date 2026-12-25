import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/checkout_vacatio.dart';
import 'package:estudos_juridicos_flutter/ia_servidor.dart';
import 'package:estudos_juridicos_flutter/onboarding.dart';

void main() {
  group('Fase 1, portao de login', () {
    test('sair no meio da conferencia invalida a liberacao', () {
      final conferencia = ConferenciaPortaoVacatio();
      final geracao = conferencia.iniciar('conta-a');
      expect(conferencia.valida(geracao, 'conta-a', 'conta-a'), isTrue);
      conferencia.invalidar();
      expect(conferencia.valida(geracao, 'conta-a', null), isFalse);
      expect(conferencia.valida(geracao, 'conta-a', 'conta-a'), isFalse);
    });

    test('trocar de conta invalida a conferencia antiga', () {
      final conferencia = ConferenciaPortaoVacatio();
      final geracaoA = conferencia.iniciar('conta-a');
      final geracaoB = conferencia.iniciar('conta-b');
      expect(conferencia.valida(geracaoA, 'conta-a', 'conta-b'), isFalse);
      expect(conferencia.valida(geracaoB, 'conta-b', 'conta-b'), isTrue);
      // Voltar para a conta A e conferencia nova, a primeira nao revive.
      final geracaoA2 = conferencia.iniciar('conta-a');
      expect(conferencia.valida(geracaoA, 'conta-a', 'conta-a'), isFalse);
      expect(conferencia.valida(geracaoA2, 'conta-a', 'conta-a'), isTrue);
    });
  });

  group('Fase 1, checkout', () {
    test('tentativa guardada vale 24 horas e depois vence', () {
      final agora = DateTime(2026, 12, 18, 12);
      final gravada =
          '${agora.subtract(const Duration(hours: 2)).millisecondsSinceEpoch}|anual-pix-1';
      expect(chaveTentativaValidaVacatio(gravada, agora), 'anual-pix-1');
      final vencida =
          '${agora.subtract(const Duration(hours: 25)).millisecondsSinceEpoch}|anual-pix-1';
      expect(chaveTentativaValidaVacatio(vencida, agora), isNull);
      expect(chaveTentativaValidaVacatio('lixo', agora), isNull);
      expect(chaveTentativaValidaVacatio(null, agora), isNull);
    });

    test('PIX expirado e estado proprio, nao aguardando', () {
      final agora = DateTime(2026, 12, 18, 12);
      expect(estadoPixVacatio({'status': 'OVERDUE'}, agora: agora),
          EstadoPixVacatio.expirado);
      expect(
          estadoPixVacatio(
              {'status': 'PENDING', 'pixExpirationDate': '2026-12-18T11:00:00'},
              agora: agora),
          EstadoPixVacatio.expirado);
      expect(
          estadoPixVacatio(
              {'status': 'PENDING', 'pixExpirationDate': '2026-12-18T13:00:00'},
              agora: agora),
          EstadoPixVacatio.aguardando);
      expect(estadoPixVacatio({'status': 'RECEIVED'}, agora: agora),
          EstadoPixVacatio.confirmado);
      const pix = ResultadoPixVacatio(invoiceUrl: 'https://fatura.exemplo');
      expect(pix.temCopiaECola, isFalse);
      expect(pix.temQr, isFalse);
    });
  });

  group('Fase 1, IA no servidor', () {
    test('corpo so leva recurso e mensagens, sem destino nem modelo', () {
      final corpo = corpoIaServidorVacatio(
        recurso: 'chat',
        mensagens: [
          {'role': 'user', 'content': 'oi'},
        ],
      );
      expect(corpo.keys, containsAll(['mode', 'recurso', 'messages']));
      expect(corpo.containsKey('url'), isFalse);
      expect(corpo.containsKey('model'), isFalse);
      expect(corpo.containsKey('payload'), isFalse);
      expect(
          () => corpoIaServidorVacatio(recurso: 'inventado', mensagens: []),
          throwsArgumentError);
    });

    test('texto da resposta nos formatos do servidor', () {
      expect(
          textoRespostaIaServidorVacatio({
            'choices': [
              {
                'message': {'content': ' resposta '}
              }
            ]
          }),
          'resposta');
      expect(textoRespostaIaServidorVacatio({'reply': 'oi'}), 'oi');
      expect(textoRespostaIaServidorVacatio({}), '');
    });
  });
}
