// Ordem aleatoria por abertura do aplicativo, ordem de Mason
// em 2026-12-21: toda vez que a pessoa abre o aplicativo, a
// ordem de Ferramentas e aleatoria com uma funcao aleatoria
// centralizada no carrossel, e Audiobooks tambem nasce
// aleatorio, para a pessoa ver coisa diferente e ter dinamica
// melhor. Embaralha uma vez por abertura, na semente da sessao,
// e nao muda durante o uso: rebuild, troca de aba, voltar ao
// Inicio e rotacao leem a mesma ordem guardada. So fechar e
// abrir o aplicativo de novo sorteia outra.
import 'dart:math' as math;

/// Semente unica desta abertura do aplicativo. Nasce com o
/// processo e morre com ele; nunca e guardada no aparelho,
/// porque guardar faria a ordem repetir na proxima abertura.
final int sementeAberturaEstudos =
    (DateTime.now().microsecondsSinceEpoch ^
            (math.Random().nextInt(1 << 30) << 1)) &
        0x7fffffff;

/// Gerador pequeno e estavel entre plataformas, so para ordem
/// de exibicao. Nao serve para seguranca nem sorteio de premio;
/// serve para a mesma semente dar a mesma ordem em qualquer
/// aparelho, o que tambem deixa o teste conferir sem flakiness.
class _GeradorOrdem {
  _GeradorOrdem(int semente)
      : _estado = (semente & 0xffffffff) == 0
            ? 0x9e3779b9
            : semente & 0xffffffff;

  int _estado;

  int proximo(int limite) {
    // LCG classico de 32 bits, usando os bits altos, que sao os
    // que variam melhor neste gerador.
    _estado = (_estado * 1664525 + 1013904223) & 0xffffffff;
    return ((_estado >> 16) & 0xffff) % limite;
  }
}

/// Copia embaralhada da lista, sem tocar na original. Mesma
/// semente, mesma ordem; semente nova de abertura, ordem nova.
List<T> embaralharNaAbertura<T>(List<T> itens, {int? semente}) {
  final copia = [...itens];
  if (copia.length < 2) return copia;
  final gerador = _GeradorOrdem(semente ?? sementeAberturaEstudos);
  for (var i = copia.length - 1; i > 0; i--) {
    final j = gerador.proximo(i + 1);
    final troca = copia[i];
    copia[i] = copia[j];
    copia[j] = troca;
  }
  return copia;
}

/// Embaralha e ainda sorteia quem nasce no centro do carrossel:
/// o item centralizado e aleatorio a cada abertura, nao apenas
/// o segundo de um embaralhamento qualquer. [indiceCentro] e a
/// posicao do card do meio na abertura, 1 no carrossel de
/// Ferramentas, onde a pagina atual ancora a esquerda e o zoom
/// fica no card seguinte.
List<T> embaralharComCentroNaAbertura<T>(
  List<T> itens, {
  int? semente,
  int indiceCentro = 1,
}) {
  final embaralhados = embaralharNaAbertura(itens, semente: semente);
  if (embaralhados.length < 2 ||
      indiceCentro < 0 ||
      indiceCentro >= embaralhados.length) {
    return embaralhados;
  }
  // Semente deslocada para o sorteio do centro nao repetir o
  // ultimo passo do embaralhamento.
  final gerador =
      _GeradorOrdem((semente ?? sementeAberturaEstudos) ^ 0x5f3759df);
  final escolhido = gerador.proximo(embaralhados.length);
  final troca = embaralhados[indiceCentro];
  embaralhados[indiceCentro] = embaralhados[escolhido];
  embaralhados[escolhido] = troca;
  return embaralhados;
}
