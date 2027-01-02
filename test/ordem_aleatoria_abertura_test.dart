// Trava da ordem aleatoria por abertura, ordem de Mason em
// 2026-12-21: toda abertura do aplicativo Ferramentas nasce
// aleatorio com funcao aleatoria centralizada e Audiobooks
// nasce aleatorio, sem mudar durante o uso.
import 'dart:io';

import 'package:estudos_juridicos_flutter/audiobooks_secao_inicio.dart';
import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:estudos_juridicos_flutter/livro_audio_resumo.dart';
import 'package:estudos_juridicos_flutter/ordem_aleatoria_abertura.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('embaralhar nao toca na lista original e nao perde item', () {
    final original = [1, 2, 3, 4, 5, 6, 7, 8, 9];
    final embaralhada = embaralharNaAbertura(original, semente: 42);
    expect(original, [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(embaralhada.toSet(), original.toSet());
    expect(embaralhada, hasLength(9));
    // Mesma semente, mesma ordem: rebuild nao reembaralha.
    expect(embaralharNaAbertura(original, semente: 42), embaralhada);
    // Semente de outra abertura, ordem diferente.
    expect(
      embaralharNaAbertura(original, semente: 43),
      isNot(embaralhada),
    );
  });

  test('ferramentas aleatorio com funcao centralizada no indice 0', () {
    // Centros conferidos com o gerador estavel: sementes
    // diferentes centralizam funcoes diferentes.
    final centros = <String>{};
    for (final semente in [1, 3, 4, 7, 10, 251]) {
      final ordem = ferramentasCarrosselAbertura(412, semente: semente);
      // Regra 678: 7 visiveis, sem Desktop.
      expect(ordem, hasLength(8));
      expect(ordem.map((f) => f.id).toSet(), hasLength(8));
      expect(ordem.map((f) => f.id), isNot(contains('desktop')));
      centros.add(ordem[0].id);
    }
    expect(centros.length, greaterThan(3));
    // Semente fixa de teste com 7 ferramentas visiveis,
    // regra 678: Noticias no meio com zoom, indice 0
    // centralizado pelo padEnds, Boletins a direita.
    expect(
      ferramentasCarrosselAbertura(412, semente: 251)
          .take(3)
          .map((f) => f.id),
      ['noticias', 'documentos', 'dicionario'],
    );
    // Tela larga igual: 7 ferramentas, centro sorteado
    // dentro das visiveis, nunca o card Desktop.
    final larga = ferramentasCarrosselAbertura(1366, semente: 251);
    expect(larga, hasLength(8));
    expect(larga.map((f) => f.id), isNot(contains('desktop')));
    expect(larga[0].id, 'noticias');
  });

  test('ordem da sessao nao muda durante o uso', () {
    // Sem semente vale a abertura atual, guardada: chamar de
    // novo, como num rebuild ou volta ao Inicio, devolve a
    // mesma lista, nao um sorteio novo.
    final primeira = ferramentasCarrosselAbertura(412);
    final segunda = ferramentasCarrosselAbertura(412);
    expect(identical(primeira, segunda), isTrue);
    final audioPrimeira = audiobooksCarrosselAbertura();
    final audioSegunda = audiobooksCarrosselAbertura();
    expect(identical(audioPrimeira, audioSegunda), isTrue);
  });

  test('audiobooks aleatorio, 25 sem perder nem repetir', () {
    final ordem = audiobooksCarrosselAbertura(semente: 3);
    expect(ordem, hasLength(25));
    expect(ordem.map((a) => a.slug).toSet(), hasLength(25));
    expect(
      ordem.map((a) => a.slug).toSet(),
      audiobooksLivrosClassicos.map((a) => a.slug).toSet(),
    );
    // Semente fixa de teste mantem Dos Delitos primeiro, como
    // as travas antigas do carrossel esperam.
    expect(ordem.first.slug, 'dos-delitos-e-das-penas');
    // Outra abertura comeca com outro audiobook na frente.
    expect(
      audiobooksCarrosselAbertura(semente: 42).first.slug,
      isNot(ordem.first.slug),
    );
    // Catalogo original intacto para a tela Ver todos.
    expect(audiobooksLivrosClassicos.first.slug, 'dos-delitos-e-das-penas');
  });

  test('carrosseis consomem a ordem da abertura, telas nao', () {
    final carrossel =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(carrossel, contains('ferramentasCarrosselAbertura('));
    expect(carrossel, contains('semente: widget.sementeAleatoria'));
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    expect(audiobooks, contains('audiobooksCarrosselAbertura('));
    expect(audiobooks, contains('semente: widget.sementeAleatoria'));
    // Tela de Ferramentas e Ver todos seguem ordem do catalogo.
    final tela = File('lib/ferramentas.dart').readAsStringSync();
    expect(tela, contains('ferramentasVisiveis('));
    expect(tela, isNot(contains('ferramentasCarrosselAbertura(')));
  });
}
