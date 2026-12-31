import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Trava da regra 687, relato de Wesley em 2026-12-31 na build
// 187, livro A Republica: pagina aberta so com o nome numa
// pagina em branco e botao Resumo sem abrir tela nenhuma.
// A pagina mostra titulo, autor e texto do resumo ou do sobre,
// e o Resumo abre painel subindo de baixo para cima com o
// audio tocando, pausar e continuar e erro com tentar de novo.
void main() {
  final fonte = File('lib/biblioteca.dart').readAsStringSync();

  test('pagina aberta do livro tem conteudo, nao so o nome', () {
    expect(fonte, contains("key: const Key('biblioteca-pagina-livro')"));
    expect(fonte, contains('resumo?.descricao ??'));
    expect(fonte, contains('sobreReservaLivro(livro)'));
    // A pagina antiga era so o titulo em texto solto.
    expect(
        fonte,
        isNot(contains('''pagina: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(livro.titulo,''')));
  });

  test('resumo abre painel de baixo para cima com audio', () {
    expect(fonte, contains('void mostrarResumoLivroBiblioteca('));
    expect(fonte, contains('showModalBottomSheet<void>('));
    expect(
        fonte, contains("key: const Key('biblioteca-painel-resumo-livro')"));
    expect(fonte,
        contains("key: const Key('biblioteca-resumo-pausar-continuar')"));
    expect(fonte,
        contains("key: const Key('biblioteca-resumo-tentar-de-novo')"));
    // Os 2 caminhos chamam o painel: botao do detalhe e card
    // de Resumos sem livro correspondente. Definicao mais 2.
    expect('mostrarResumoLivroBiblioteca('.allMatches(fonte).length, 3);
    // O botao do detalhe nao fecha mais a folha para tocar no
    // miniplayer sem tela.
    // A faixa do resumo nasce num lugar so, dentro do painel.
    expect("id: 'resumo-livro:".allMatches(fonte).length, 1);
  });
}
