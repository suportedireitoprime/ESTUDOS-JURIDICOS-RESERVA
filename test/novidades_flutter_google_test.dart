import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/deep_links.dart';
import 'package:estudos_juridicos_flutter/google_servicos.dart';
import 'package:estudos_juridicos_flutter/janela_desktop.dart';
import 'package:estudos_juridicos_flutter/previews_estudos.dart';
import 'package:estudos_juridicos_flutter/professor_genui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Impeller e Hybrid Composition', () {
    test('manifest liga HCPP e nao desliga Impeller', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('io.flutter.embedding.android.EnableHcpp'));
      expect(manifest, isNot(contains('EnableImpeller')));
      expect(manifest, isNot(contains('no-enable-impeller')));
    });

    test('workflows nao desligam Impeller e fixam Flutter', () {
      // Versao fixada e a do .fvmrc, fonte unica: subir o
      // Flutter nao pode deixar este teste preso na antiga.
      final versao =
          (jsonDecode(File('.fvmrc').readAsStringSync())
                  as Map<String, dynamic>)['flutter']
              as String;
      for (final caminho in [
        '.github/workflows/build-apk.yml',
        '.github/workflows/build-web.yml',
      ]) {
        final texto = File(caminho).readAsStringSync();
        expect(texto, contains('flutter-version: $versao'));
        expect(texto, isNot(contains('--no-enable-impeller')));
      }
    });
  });

  group('WebAssembly e Swift Package Manager', () {
    test('workflow web usa Wasm com fallback do Flutter', () {
      final texto = File('.github/workflows/build-web.yml').readAsStringSync();
      expect(texto, contains('flutter build web --wasm --release'));
      expect(texto, contains('--no-web-resources-cdn'));
      expect(texto, contains('useLocalCanvasKit'));
      final headers = File('web/_headers').readAsStringSync();
      expect(headers, contains('Cross-Origin-Opener-Policy: same-origin'));
      expect(headers,
          contains('Cross-Origin-Embedder-Policy: credentialless'));
      expect(headers, isNot(contains('require-corp')));
      expect(headers, contains('X-Content-Type-Options: nosniff'));
    });

    test('pubspec explicita SwiftPM e pacotes GenUI Firebase', () {
      final texto = File('pubspec.yaml').readAsStringSync();
      expect(texto, contains('enable-swift-package-manager: true'));
      expect(texto, contains('a2ui_flutter:'));
      expect(texto, contains('a2ui_agent:'));
      expect(texto, contains('firebase_ai:'));
      expect(texto, contains('firebase_app_check:'));
      expect(texto, contains('material_ui:'));
    });
  });

  group('GenUI Professor e Firebase AI', () {
    test('catalogo fechado sem midia, campo livre ou openUrl', () {
      final catalogo = catalogoProfessorGenUi();
      expect(catalogo.id, catalogoProfessorGenUiId);
      expect(
        catalogo.components.keys,
        containsAll(['Column', 'Row', 'Card', 'Text', 'Divider', 'Button']),
      );
      expect(catalogo.components.keys, isNot(contains('Image')));
      expect(catalogo.components.keys, isNot(contains('Video')));
      expect(catalogo.components.keys, isNot(contains('AudioPlayer')));
      expect(catalogo.components.keys, isNot(contains('TextField')));
      expect(catalogo.functions.keys, isNot(contains('openUrl')));
    });

    test('mensagens locais montam cards sem gastar quota', () {
      final mensagens = mensagensLocaisProfessorGenUi(
        tema: 'Habeas corpus',
        contexto: 'Protege a liberdade de locomocao contra ilegalidade.',
      );
      final json = jsonEncode(mensagens);
      expect(json, contains('Ideia central'));
      expect(json, contains('Pegadinha'));
      expect(json, contains('Questao rapida'));
      expect(json, contains(catalogoProfessorGenUiId));
      expect(json, isNot(contains('_titulo')));
      expect(json, isNot(contains('_acao')));
    });

    test(
      'Firebase AI bloqueia desligado, sem config, sem modelo e no limite',
      () {
        expect(
          bloqueioFirebaseAiProfessor(
            funcaoAtiva: false,
            firebasePronto: true,
            modelo: 'modelo-vigente',
            chamadasHoje: 0,
            limiteDia: 5,
          ),
          contains('desligado'),
        );
        expect(
          bloqueioFirebaseAiProfessor(
            funcaoAtiva: true,
            firebasePronto: false,
            modelo: 'modelo-vigente',
            chamadasHoje: 0,
            limiteDia: 5,
          ),
          contains('google-services.json'),
        );
        expect(
          bloqueioFirebaseAiProfessor(
            funcaoAtiva: true,
            firebasePronto: true,
            modelo: '',
            chamadasHoje: 0,
            limiteDia: 5,
          ),
          contains('firebase_ai_modelo_professor'),
        );
        expect(
          bloqueioFirebaseAiProfessor(
            funcaoAtiva: true,
            firebasePronto: true,
            modelo: 'modelo-vigente',
            chamadasHoje: 5,
            limiteDia: 5,
          ),
          contains('Limite diario'),
        );
        expect(
          bloqueioFirebaseAiProfessor(
            funcaoAtiva: true,
            firebasePronto: true,
            modelo: 'modelo-vigente',
            chamadasHoje: 0,
            limiteDia: 5,
          ),
          isEmpty,
        );
      },
    );

    test('config padrao mantem Firebase AI desligado', () {
      const config = ConfigGoogleEstudos();
      expect(config.funcaoAtiva('firebase_ai_professor'), isFalse);
      expect(config.modeloFirebaseAiProfessor, isEmpty);
      expect(config.limiteFirebaseAiProfessorDia, 5);
      expect(config.funcaoAtiva('professor'), isTrue);
    });

    testWidgets('painel abre local e nao chama modelo sem confirmacao', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      var chamadas = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PainelProfessorGenUi(
              temaInicial: 'Habeas corpus',
              contextoInicial: 'Liberdade de locomocao.',
              funcaoAtivaTeste: true,
              firebaseProntoTeste: true,
              modeloTeste: 'modelo-teste',
              limiteDiaTeste: 5,
              gerarTextoTeste:
                  ({required instrucaoSistema, required pedido}) async {
                    chamadas++;
                    return 'sem cards';
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cards do Professor'), findsOneWidget);
      expect(find.textContaining('Ideia central'), findsOneWidget);
      expect(chamadas, 0);

      await tester.tap(find.text('Gerar com Firebase AI, com aviso de quota'));
      await tester.pumpAndSettle();
      expect(find.text('Gerar cards com Firebase AI?'), findsOneWidget);
      expect(chamadas, 0);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(chamadas, 0);
    });
  });

  group('Multi-janela desktop', () {
    test('URL de segunda janela so aceita rota fechada', () {
      final base = Uri.parse('https://direitoprime.com.br/');
      expect(
        urlJanelaDesktopEstudos(base, '/me-explique').toString(),
        'https://direitoprime.com.br/me-explique?janela=1',
      );
      expect(urlJanelaDesktopEstudos(base, 'https://example.com'), isNull);
      expect(urlJanelaDesktopEstudos(base, '/admin'), isNull);
    });

    test('deep link aceita direitoprime para segunda janela', () {
      final rota = analisarDeepLinkVacatio(
        'https://direitoprime.com.br/me-explique?janela=1',
      );
      expect(rota, isNotNull);
      expect(rota!.caminhoInterno, contains('/me-explique'));
    });
  });

  group('Widget Preview', () {
    testWidgets('previews isoladas renderizam', (tester) async {
      for (final preview in [
        previewCardGenUiProfessor,
        previewBotaoPraticar,
        previewCapaVadeMecum,
        previewCardAudioaulas,
        previewEstadoErro,
      ]) {
        await tester.pumpWidget(preview());
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
