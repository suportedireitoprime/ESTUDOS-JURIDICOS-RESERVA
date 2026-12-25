import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Trava das regras de Mason de 2026-12-18: Flutter fixado em 3.50.4,
// Material novo em todo arquivo, nunca import depreciado do SDK e
// nunca workflow em stable solto. Ver AGENTS.md na raiz do projeto.
void main() {
  test('nenhum arquivo proprio importa Material ou Cupertino do SDK', () {
    final proibidos = <String>[];
    for (final pasta in ['lib', 'test']) {
      for (final entidade
          in Directory(pasta).listSync(recursive: true, followLinks: false)) {
        if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
        if (entidade.path.endsWith('regras_flutter_test.dart')) continue;
        final texto = entidade.readAsStringSync();
        if (texto.contains("import 'package:flutter/material.dart'") ||
            texto.contains('import "package:flutter/material.dart"') ||
            texto.contains("import 'package:flutter/cupertino.dart'") ||
            texto.contains('import "package:flutter/cupertino.dart"')) {
          proibidos.add(entidade.path);
        }
      }
    }
    expect(proibidos, isEmpty,
        reason:
            'Use package:material_ui/material_ui.dart. Arquivos: $proibidos');
  });

  test('workflows fixam Flutter 3.50.4, nunca stable solto', () {
    for (final caminho in [
      '.github/workflows/build-apk.yml',
      '.github/workflows/build-web.yml',
    ]) {
      final texto = File(caminho).readAsStringSync();
      expect(texto, contains('flutter-version: 3.50.4'),
          reason: '$caminho precisa fixar a versao do Flutter');
    }
  });

  test('pacote Android e o antigo da Play, para atualizar o aplicativo', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    const pacote =
        'br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456';
    expect(gradle, contains('namespace = "$pacote"'));
    expect(gradle, contains('applicationId = "$pacote"'));
    final mainActivity = File(
      'android/app/src/main/kotlin/br/com/app/gpu2675756/'
      'gpu0e7509bfb7bde52aef412888bb17a456/MainActivity.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('package $pacote'));
  });

  test('build Android entrega 1 APK e 1 AAB com a versao visivel', () {
    final texto =
        File('.github/workflows/build-apk.yml').readAsStringSync();
    expect(texto, contains('--split-per-abi --target-platform android-arm64'));
    // Nome pela versao que aparece para a pessoa, regra 175: a versao
    // nasce do pubspec, bate com a tela Sobre e nomeia arquivo e
    // artefato, nunca mais pelo numero interno da build.
    expect(texto, contains('VERSAO_APP'));
    expect(texto, contains('versaoAppVacatio'));
    expect(
      texto,
      contains(r'estudos-juridicos-${{ env.VERSAO_APP }}.apk'),
    );
    expect(
      texto,
      contains(r'estudos-juridicos-${{ env.VERSAO_APP }}-play.aab'),
    );
    // Sem artefato do GitHub para APK e AAB, ordem de Mason em
    // 2026-12-21: a cota estourou e derrubou a build 164. APK e
    // AAB vao direto para a Release da build e para o Cloudflare
    // R2, no lugar do Drive, com prova de tamanho de volta.
    // Regra nova dos topicos 15 e 16: o unico upload-artifact e
    // o JSON leve do analyze-size, nunca APK nem AAB.
    expect('upload-artifact'.allMatches(texto), hasLength(1));
    expect(texto, contains('Guardar JSON de tamanho Android'));
    expect(texto, contains('tamanho-android-build-'));
    expect(texto, contains('code-size-analysis'));
    final inicioArtefato = texto.indexOf('upload-artifact');
    final trechoArtefato = texto.substring(
      inicioArtefato,
      inicioArtefato + 400 > texto.length
          ? texto.length
          : inicioArtefato + 400,
    );
    expect(trechoArtefato, isNot(contains('.apk')));
    expect(trechoArtefato, isNot(contains('.aab')));
    expect(texto, contains('Publicar APK e AAB na Release'));
    expect(
      texto,
      contains('Publicar APK e AAB direto no Cloudflare R2'),
    );
    expect(texto, contains('gh release upload'));
    expect(texto, contains('aws s3 cp'));
    expect(texto, isNot(contains('rclone copy')));
    expect(texto, isNot(contains('estudos-juridicos-build')));
    expect(texto, isNot(contains('app-armeabi-v7a-release.apk')));
    expect(texto, isNot(contains('app-x86_64-release.apk')));
    expect(texto, isNot(contains('app-*-release.apk')));
    expect('flutter build apk'.allMatches(texto), hasLength(1));
    // 1 AAB de entrega mais 1 AAB de medicao analyze-size dos
    // topicos 15 e 16, que nao vira arquivo entregue.
    expect('flutter build appbundle'.allMatches(texto), hasLength(2));
    expect(
      'flutter build appbundle --release --analyze-size'
          .allMatches(texto),
      hasLength(1),
    );
  });

  test('fvmrc e pubspec dizem a mesma versao fixada', () {
    expect(File('.fvmrc').readAsStringSync(), contains('3.50.4'));
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('sdk: ^3.14.0'));
    expect(pubspec, contains('flutter: ">=3.50.4 <3.51.0"'));
    expect(pubspec, contains('material_ui:'));
  });
}
