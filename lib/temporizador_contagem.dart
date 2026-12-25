import 'dart:async';

/// Contagem de 1 em 1 segundo centralizada, regra 424 teto de
/// Timer periodico: reenvio de codigo, Pix e limite do Professor
/// usam esta unica construcao em vez de repetir timer em cada
/// tela. Quem chama guarda o Timer e cancela no dispose.
Timer temporizadorCadaSegundoEstudos(void Function(Timer timer) aoBater) {
  return Timer.periodic(const Duration(seconds: 1), aoBater);
}
