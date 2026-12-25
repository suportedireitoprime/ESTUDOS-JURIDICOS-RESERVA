import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regra 424, ordem de Mason em 2026-12-23: arquitetura leve
// permanente. Os tetos abaixo sao o estado medido em
// 2026-12-23 e so podem cair, nunca subir sem ordem dele e
// sem atualizar esta trava junto com a regra.
void main() {
  final lib = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
  final fontes = {for (final f in lib) f.path: f.readAsStringSync()};

  int contar(String padrao) => fontes.values
      .fold(0, (soma, fonte) => soma + padrao.allMatches(fonte).length);

  test('arquitetura leve tetos nao pioram regra 424', () {
    // Deferred so cresce: tela pesada fora da abertura.
    expect(contar('deferred as'), greaterThanOrEqualTo(76));
    // Consulta sem coluna nomeada so cai: select com colunas,
    // filtro e range ou limit, nunca tabela inteira no cliente.
    expect(contar('.select()'), lessThanOrEqualTo(22));
    // Lista encolhida dentro de rolagem so cai: builder preguiçoso.
    // Medido 42 em 2026-12-24, shrinkWrap fora de Flexible.
    expect(contar('shrinkWrap: true'), lessThanOrEqualTo(42));
    // Efeito caro so cai: opacidade em grupo e blur de fundo.
    // Medido 54 em 2026-12-24, sem contar AnimatedOpacity.
    expect(contar('Opacity(') - contar('AnimatedOpacity('),
        lessThanOrEqualTo(54));
    expect(contar('BackdropFilter'), lessThanOrEqualTo(0));
    // Recorte so cai: barra de progresso usa o raio proprio dela.
    // Medido 93 em 2026-12-24, barra usa o raio proprio.
    expect(contar('ClipRRect'), lessThanOrEqualTo(93));
    // Altura intrinseca so cai: faixa esticada ate o texto fica
    // so onde tirar muda o desenho aprovado. Medido 15, sendo
    // 14 usos e 1 citacao em comentario.
    expect(contar('IntrinsicHeight'), lessThanOrEqualTo(15));
    // Leitura de tela por aspecto: sizeOf, paddingOf e
    // viewInsetsOf no lugar da leitura inteira, que reconstrói
    // a tela quando qualquer medida muda. Medido 10 restantes,
    // sendo copia inteira para MediaQuery novo e telas sujas
    // de frente paralela.
    expect(contar('MediaQuery.of('), lessThanOrEqualTo(6));
    // Animacao e timer permanente so caem: so central, so visivel.
    // Contagem por construcao, declaracao nao conta duas vezes.
    // Medido 57 em 2026-12-24.
    expect(contar('AnimationController('), lessThanOrEqualTo(57));
    // Teto 18 mantido, medido 17 em 2026-12-25 sobre a base
    // verde: login, Horus e desafio no relogio compartilhado
    // da regra 623, Pix e Professor no temporizador central.
    expect(contar('Timer.periodic'), lessThanOrEqualTo(18));
    // Nenhum arquivo novo gigante, regra 598: maior medido 4897
    // linhas em conta_planos.dart em 2026-12-24.
    for (final entrada in fontes.entries) {
      expect(entrada.value.split('\n').length, lessThanOrEqualTo(4900),
          reason: '${entrada.key} passou do teto de linhas da regra 424');
    }
  });

  test('assets declarados dentro do teto regra 424', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final secao = pubspec.substring(
        pubspec.indexOf('  assets:'), pubspec.indexOf('  fonts:'));
    final caminhos = RegExp(r'-\s+(assets/[^\s#]+)')
        .allMatches(secao)
        .map((m) => m.group(1)!)
        .toList();
    var bytes = 0;
    final contados = <String>{};
    for (final caminho in caminhos) {
      final entidade = FileSystemEntity.typeSync(caminho);
      if (entidade == FileSystemEntityType.directory) {
        // Flutter empacota so os arquivos diretos da pasta
        // declarada; subpasta entra quando declarada a parte.
        // Contar recursivo duplicava subpasta declarada e
        // inflava a medida sem apagar asset nenhum.
        for (final f in Directory(caminho).listSync().whereType<File>()) {
          if (contados.add(f.path)) bytes += f.lengthSync();
        }
      } else if (entidade == FileSystemEntityType.file) {
        if (contados.add(caminho)) bytes += File(caminho).lengthSync();
      }
    }
    // Teto vigente: assets ate 50 MB crus desde a regra 611,
    // textos das 138 leis dentro da build por ordem de Wesley
    // em 2026-12-24, 13.825.804 bytes crus e cerca de 3,7 MB
    // comprimidos. Medido 43.978.687 bytes em 1.010 arquivos
    // diretos declarados em 2026-12-24, sem apagar asset.
    // Midia pesada nova vai para o R2, nunca para a build.
    expect(bytes, lessThanOrEqualTo(50000000),
        reason: 'assets declarados $bytes bytes acima do teto');
    // Topico 19: orfao provado fora da build, original no disco.
    // Pasta inteira de auth e boletins nao volta sem referencia.
    expect(secao, isNot(contains('- assets/images/auth/\n')));
    expect(secao, contains('assets/images/auth/capa-3.webp'));
    expect(secao, isNot(contains('- assets/images/boletins/\n')));
    expect(secao, isNot(contains('- assets/images/boletins/boletim-juridico.webp')));
  });

  test('topicos 15 16 22 24 tamanho e pacote pesado fora da abertura', () {
    final apk = File('.github/workflows/build-apk.yml').readAsStringSync();
    final web = File('.github/workflows/build-web.yml').readAsStringSync();
    // 15 e 16: analyze-size Android com JSON em artefato na build
    // ordenada. Web nao tem a flag na lista oficial, usa o JSON
    // de peso por arquivo ja guardado como artefato.
    expect(apk, contains('--analyze-size'));
    expect(apk, contains('tamanho-android-build-'));
    expect(apk, contains('actions/upload-artifact@v4'));
    expect(web, contains('peso-web-build-'));
    expect(File('tool/medir_peso_web.py').readAsStringSync(),
        contains('arquivos_maiores'));
    // 22: obfuscate e split-debug-info so com decisao de Wesley.
    // Proposta exata e risco dos simbolos no checklist oficial.
    expect(apk, isNot(contains('--obfuscate')));
    expect(apk, isNot(contains('--split-debug-info')));
    // 24: pacote pesado de uso unico nao entra pelo main. O uso
    // real fica na tela deferred que chama a funcao.
    final main = fontes['lib/main.dart']!;
    for (final pacote in [
      'pdfrx', 'camera', 'google_maps_flutter', 'youtube_player_flutter',
      'google_mlkit_text_recognition', 'google_mlkit_translation',
      'record', 'speech_to_text', 'geolocator', 'firebase_ai',
      'a2ui_flutter', 'webview_flutter', 'file_picker',
    ]) {
      expect(main, isNot(contains("package:$pacote/")),
          reason: '$pacote voltou para a abertura pelo main');
    }
  });
}
