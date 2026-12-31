import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Prazo padrao de leitura de tela, leva da regra 692: esqueleto
/// ou girando sem prazo e tela prometendo o que o caminho nao
/// entrega. Vinte segundos cobre rede ruim sem prender a pessoa
/// para sempre, e o erro honesto oferece tentar de novo.
const prazoCarregamentoPadraoEstudos = Duration(seconds: 20);

/// Aplica o prazo padrao a qualquer leitura de tela. Estourar o
/// prazo vira TimeoutException, que a tela traduz em erro honesto
/// com tentar de novo, nunca em lista vazia fingindo zero.
extension PrazoHonestoEstudos<T> on Future<T> {
  Future<T> comPrazoHonesto([
    Duration prazo = prazoCarregamentoPadraoEstudos,
  ]) => timeout(prazo);
}

/// Erro de carregamento com tentar de novo, mesmo desenho escuro
/// das telas: fundo cinza escuro, card #2E3036 e botao vermelho.
class ErroCarregamentoHonestoEstudos extends StatelessWidget {
  const ErroCarregamentoHonestoEstudos({
    super.key,
    required this.mensagem,
    required this.aoTentarDeNovo,
  });

  final String mensagem;
  final VoidCallback aoTentarDeNovo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: .12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: Color(0xFFE61942),
                size: 36,
              ),
              const SizedBox(height: 12),
              Text(
                mensagem,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, height: 1.45),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('erro-carregamento-tentar-de-novo'),
                onPressed: aoTentarDeNovo,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE61942),
                  minimumSize: const Size(180, 48),
                ),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
