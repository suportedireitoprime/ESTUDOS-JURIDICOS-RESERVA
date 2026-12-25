import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/atlas_juridico_admin.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

void main() {
  test('regra 588 busca por leis ou matérias e nós nossos', () {
    expect(interpretarBuscaAtlas('artigo 5 do Código Penal')?.artigo, 5);
    expect(interpretarBuscaAtlas('CF artigo 5')?.lei.id, 'cf88');
    final materia = interpretarBuscaAtlas(
      'Penal artigo 5',
      tipo: TipoBuscaAtlas.materias,
    );
    expect(materia?.lei.id, 'cp');
    expect(materia?.artigo, 5);
    expect(materia?.materia?.nome, 'Penal');
    expect(
      nosAtlas.map((n) => n.rotulo),
      [
        'Flashcards',
        'Ler artigo',
        'Questões',
        'Lição',
        'Resumo',
        'Lei Seca',
        'Mapa',
        'Chat',
      ],
    );
    final pergunta = perguntaChatAtlas(
      lei: catalogoAtlas.firstWhere((l) => l.id == 'cp'),
      artigo: 5,
    );
    expect(pergunta, contains('artigo 5'));
    expect(pergunta, contains('Código Penal'));
    expect(pergunta, contains('pegadinhas'));
  });

  test('regra 588 artigo exato não confunde 5 com 50', () {
    const certa = QuestaoPrime(
      id: '1',
      enunciado: 'Pergunta',
      alternativas: {'a': 'A', 'b': 'B'},
      gabarito: 'a',
      disciplina: 'Direito Penal',
      baseLegal: 'Art. 5º do Código Penal',
    );
    const errada = QuestaoPrime(
      id: '2',
      enunciado: 'Pergunta',
      alternativas: {'a': 'A', 'b': 'B'},
      gabarito: 'a',
      disciplina: 'Direito Penal',
      baseLegal: 'Art. 50 do Código Penal',
    );
    expect(
      questaoCombinaLeiArtigoPrime(
        certa,
        leiSlug: 'cp',
        artigo: 5,
        leiNome: 'Código Penal',
        materia: 'Penal',
      ),
      isTrue,
    );
    expect(
      questaoCombinaLeiArtigoPrime(
        errada,
        leiSlug: 'cp',
        artigo: 5,
        leiNome: 'Código Penal',
        materia: 'Penal',
      ),
      isFalse,
    );
    const card = FlashcardPrime(
      id: '3',
      pergunta: 'Frente',
      resposta: 'Verso',
      leiSlug: 'cp',
      artigoNumero: '5',
    );
    expect(
      flashcardCombinaLeiArtigoPrime(
        card,
        leiSlug: 'cp',
        artigo: 5,
        leiNome: 'Código Penal',
      ),
      isTrue,
    );
  });

  test('regra 588 Atlas limpo, globo maior e sem duplicações', () {
    final view =
        File('assets/atlas-juridico/src/AtlasJuridicoView.tsx')
            .readAsStringSync();
    final globe =
        File('assets/atlas-juridico/src/components/AtlasGlobe.tsx')
            .readAsStringSync();
    final css =
        File('assets/atlas-juridico/src/styles/atlas.css').readAsStringSync();
    final dados =
        File('assets/atlas-juridico/src/data/article5.ts').readAsStringSync();
    final bundle = File('assets/atlas-juridico/bundle.js').readAsStringSync();
    final tela = File('lib/atlas_juridico_admin.dart').readAsStringSync();
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();

    expect(globe, contains("import * as THREE from 'three'"));
    expect(globe, contains('buildThemisHand'));
    expect(globe, contains('CAM_TARGET'));
    expect(globe, contains('a < 0.65 ? 6.55'));
    expect(css, contains('min-height: 48px'));
    expect(css, contains('font-size: 1rem'));
    expect(view, contains('atlas-funcao:'));
    expect(dados, contains("label: 'Ler artigo'"));
    expect(dados, contains("label: 'Mapa'"));

    for (final proibido in [
      'PlanetNav',
      'FooterMenu',
      'FunctionSheet',
      'PreviewCard',
      'FpsMeter',
      'Viajar',
      'progress-ring',
      'fps-meter',
    ]) {
      expect(view, isNot(contains(proibido)), reason: proibido);
      expect(globe, isNot(contains(proibido)), reason: proibido);
      expect(css, isNot(contains(proibido)), reason: proibido);
      expect(bundle, isNot(contains(proibido)), reason: proibido);
    }
    for (final antigo in [
      'Ouvir',
      'Assistir',
      'Entender',
      'Praticar',
      'Aprofundar',
      'Meu Estudo',
    ]) {
      expect(dados, isNot(contains(antigo)), reason: antigo);
      expect(bundle, isNot(contains(antigo)), reason: antigo);
    }
    expect(
      File('assets/atlas-juridico/src/components/PlanetNav.tsx').existsSync(),
      isFalse,
    );
    expect(
      File('assets/atlas-juridico/src/components/FooterMenu.tsx').existsSync(),
      isFalse,
    );
    expect(
      File('assets/atlas-juridico/src/components/FpsMeter.tsx').existsSync(),
      isFalse,
    );
    expect(tela, contains("label: const Text('Leis')"));
    expect(tela, contains("label: const Text('Matérias')"));
    expect(tela, isNot(contains('atlas-carrossel-funcoes')));
    expect(tela, contains('WebViewWidget'));
    expect(tela, contains('atlasLiteralWeb'));
    expect(rotas, contains('_abrirFuncaoAtlas'));
    expect(rotas, contains('leiSlug: leiId'));
    expect(rotas, contains('artigoNumero: artigo'));
    expect(rotas, contains('perguntaInicial: pergunta'));
    expect(TelaAtlasJuridicoAdmin.assetHtml,
        'assets/atlas-juridico/index.html');
  });

  test('regra 581 clique Admin abre Atlas, sem aviso nao migrado', () {
    final admin = File('lib/admin_funcoes.dart').readAsStringSync();
    expect(admin, contains("item.rota == '/admin-atlas-juridico'"));
    expect(admin, contains('TelaAtlasJuridicoAdminDeferred()'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main,
        contains("'/admin-atlas-juridico': TelaAtlasJuridicoAdminDeferred.new"));
    final deferred = File('lib/rotas_deferred.dart').readAsStringSync();
    expect(deferred, contains('class TelaAtlasJuridicoAdminDeferred'));
    expect(deferred, contains('atlas_admin.TelaAtlasJuridicoAdmin('));
    expect(deferred, contains('onAbrirFuncao:'));
  });
}
