import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 680 resposta da licao sobe de baixo para cima', () {
    final player = File('lib/artigo_praticar_cp.dart').readAsStringSync();
    final praticarArtigo = File('lib/praticar_artigo.dart').readAsStringSync();
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();

    int contar(String texto, String trecho) =>
        texto.split(trecho).length - 1;

    // Painel sobe de baixo para cima ao responder, em 250ms.
    expect(player.contains('class _PainelRespostaLicao'), isTrue);
    expect(player.contains('AnimatedSlide('), isTrue);
    expect(player.contains('const Offset(0, 0.35)'), isTrue);
    expect(player.contains('Offset.zero'), isTrue);
    expect(player.contains('AnimatedOpacity('), isTrue);
    expect(player.contains('AnimatedSize('), isTrue);
    expect(player.contains('alignment: Alignment.bottomCenter'), isTrue);
    expect(player.contains('Duration(milliseconds: 250)'), isTrue);
    expect(player.contains('Curves.easeOutCubic'), isTrue);

    // Feedback direto, certo verde e errado vermelho com icone.
    expect(player.contains('0xFF22C55E'), isTrue);
    expect(player.contains('0xFFFF3B30'), isTrue);
    expect(player.contains('Icons.check_circle'), isTrue);
    expect(player.contains('Icons.cancel'), isTrue);
    expect(player.contains('Você acertou!'), isTrue);
    expect(player.contains('Não foi dessa vez.'), isTrue);
    expect(player.contains("label: const Text('Ver artigo')"), isTrue);

    // Keys existentes mantidas, cada uma uma vez so, sem duplicar
    // o feedback antigo dentro da lista do exercicio.
    expect(contar(player, 'licao-cp-explicacao'), 1);
    expect(contar(player, 'licao-cp-verificar'), 1);
    expect(contar(player, 'licao-cp-continuar'), 1);

    // Na tela do player, o painel fica fixo embaixo, depois do
    // corpo do exercicio e acima do botao Continuar.
    final tela = player.substring(
      player.lastIndexOf(
        'final total = widget.artigo.licao.exercicios.length;',
      ),
    );
    expect(tela.contains('licao-cp-explicacao'), isFalse);
    expect(
      tela.indexOf('_corpoExercicio()'),
      lessThan(tela.indexOf('AnimatedSize(')),
    );
    expect(
      tela.indexOf('_PainelRespostaLicao('),
      lessThan(tela.indexOf('licao-cp-continuar')),
    );

    // Um player so cobre as 3 rotas: trilha e Praticar do artigo
    // no proprio arquivo, Licoes do dia na estrutura de licoes e
    // Praticar do artigo generico.
    expect(contar(player, 'builder: (_) => TelaLicaoCpPlayer('), 2);
    expect(licoes.contains('TelaLicaoCpPlayer('), isTrue);
    expect(praticarArtigo.contains('TelaLicaoCpPlayer('), isTrue);
  });
}
