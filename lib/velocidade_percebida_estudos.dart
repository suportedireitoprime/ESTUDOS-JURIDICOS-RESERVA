// Velocidade percebida, regra 660, ordem de Wesley em
// 2026-12-29 pelo reel das 9 regras para qualquer aplicativo
// parecer mais rápido. Componente único das regras que faltavam
// ou estavam parciais: Lei de Postel no e-mail, validação na
// hora com check verde, ilusão do trabalho com etapas, espera
// com prazo, tela esqueleto, mostrar aos poucos e selo do
// padrão já escolhido. Interface otimista e reação imediata do
// botão moram nas telas, usando estes ajudantes quando couber.
import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart';

const corCheckCampoEstudos = Color(0xFF22C55E);
const corErroCampoEstudos = Color(0xFFF87171);

/// Lei de Postel no e-mail: a pessoa digita do jeito dela e o
/// aplicativo arruma sozinho. Tira espaços, baixa a caixa,
/// troca a vírgula do domínio por ponto e junta arrobas
/// repetidas, sem inventar endereço novo.
String normalizarEmailEstudos(String valor) {
  var texto = valor.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
  texto = texto.replaceAll(RegExp(r'@{2,}'), '@');
  final arroba = texto.indexOf('@');
  if (arroba >= 0) {
    final antes = texto.substring(0, arroba);
    final depois = texto.substring(arroba + 1).replaceAll(',', '.');
    texto = '$antes@$depois';
  }
  return texto;
}

const _dominiosComunsEmail = <String, String>{
  'gmial.com': 'gmail.com',
  'gamil.com': 'gmail.com',
  'gmail.con': 'gmail.com',
  'gmail.com.br': 'gmail.com',
  'hotmial.com': 'hotmail.com',
  'hotmail.con': 'hotmail.com',
  'outlok.com': 'outlook.com',
  'outlook.con': 'outlook.com',
  'yaho.com': 'yahoo.com',
  'yahoo.con': 'yahoo.com',
};

/// Validação na hora do e-mail, com erro específico antes de a
/// pessoa sair do campo. Retorna null quando está certo.
String? erroEmailEstudos(String valor) {
  final email = normalizarEmailEstudos(valor);
  if (email.isEmpty) return 'Informe seu e-mail.';
  final arroba = email.indexOf('@');
  if (arroba <= 0) return 'Falta o @ no e-mail. Exemplo: voce@gmail.com';
  final dominio = email.substring(arroba + 1);
  if (dominio.isEmpty || !dominio.contains('.')) {
    return 'Falta o ponto depois do @. Exemplo: voce@gmail.com';
  }
  final sugestao = _dominiosComunsEmail[dominio];
  if (sugestao != null) {
    return 'Confira o e-mail. Você quis dizer '
        '${email.substring(0, arroba)}@$sugestao?';
  }
  final valido = RegExp(
    r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$',
  ).hasMatch(email);
  if (!valido) return 'Confira o e-mail. Exemplo: voce@gmail.com';
  return null;
}

bool emailValidoEstudos(String valor) => erroEmailEstudos(valor) == null;

/// Senha com o mínimo que o servidor já exige, dito na hora.
String? erroSenhaEstudos(String valor) {
  if (valor.isEmpty) return 'Informe sua senha.';
  if (valor.length < 6) {
    return 'A senha precisa de pelo menos 6 caracteres.';
  }
  return null;
}

/// Check verde do campo certo, regra do vídeo: a pessoa vê na
/// hora que aquele campo já passou, sem esperar o envio.
class CheckCampoEstudos extends StatelessWidget {
  const CheckCampoEstudos({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Campo certo',
      child: Icon(
        Icons.check_circle,
        size: 20,
        color: corCheckCampoEstudos,
      ),
    );
  }
}

/// Erro colado no campo, aparece antes de sair dele.
class ErroCampoEstudos extends StatelessWidget {
  const ErroCampoEstudos({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            size: 16,
            color: corErroCampoEstudos,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                color: corErroCampoEstudos,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ilusão do trabalho mais espera com prazo: em vez de rodinha
/// sem fim, mostra as etapas, em qual está, o que já achou e
/// quanto falta. Etapa feita ganha check, a atual pulsa no
/// texto, a próxima fica apagada.
class ProgressoEtapasEstudos extends StatelessWidget {
  const ProgressoEtapasEstudos({
    super.key,
    required this.etapas,
    required this.etapaAtual,
    this.detalhe,
    this.prazoTexto,
    this.cor = corPrincipal,
  });

  final List<String> etapas;

  /// Índice da etapa em andamento, começando em zero. Valor
  /// igual ao total significa tudo feito.
  final int etapaAtual;
  final String? detalhe;
  final String? prazoTexto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final total = etapas.isEmpty ? 1 : etapas.length;
    final feitas = etapaAtual.clamp(0, total);
    final fracao = feitas / total;
    return Semantics(
      label:
          'Progresso, etapa ${feitas + 1 > total ? total : feitas + 1} '
          'de $total',
      child: Container(
        key: const Key('progresso-etapas-estudos'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: corSuperficieLista,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: corBordaLista),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: cor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    feitas >= total
                        ? 'Pronto'
                        : etapas[feitas],
                    style: const TextStyle(
                      fontSize: 14,
                      color: corTexto,
                    ),
                  ),
                ),
                Text(
                  '${feitas + 1 > total ? total : feitas + 1} de $total',
                  style: const TextStyle(
                    fontSize: 12,
                    color: corMutedTexto,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Raio proprio da barra: teto da arquitetura
            // leve, regra 424.
            LinearProgressIndicator(
              value: fracao == 0 ? null : fracao,
              minHeight: 6,
              borderRadius: BorderRadius.circular(99),
              color: cor,
              backgroundColor: corBordaLista,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < etapas.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      i < feitas
                          ? Icons.check_circle
                          : i == feitas
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 16,
                      color: i < feitas
                          ? corCheckCampoEstudos
                          : i == feitas
                          ? cor
                          : corMutedTexto,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        etapas[i],
                        style: TextStyle(
                          fontSize: 12.5,
                          color: i <= feitas
                              ? corTexto
                              : corMutedTexto,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (detalhe != null && detalhe!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                detalhe!,
                style: const TextStyle(
                  fontSize: 12,
                  color: corMutedTexto,
                ),
              ),
            ],
            if (prazoTexto != null && prazoTexto!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 14,
                    color: corMutedTexto,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      prazoTexto!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: corMutedTexto,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tela esqueleto de lista: estrutura cinza no lugar de tela em
/// branco ou rodinha sozinha. O conteúdo entra no mesmo lugar.
class EsqueletoListaEstudos extends StatelessWidget {
  const EsqueletoListaEstudos({
    super.key,
    this.linhas = 5,
    this.alturaLinha = 64,
  });

  final int linhas;
  final double alturaLinha;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando',
      child: Column(
        key: const Key('esqueleto-lista-estudos'),
        children: [
          for (var i = 0; i < linhas; i++)
            Container(
              height: alturaLinha,
              margin: EdgeInsets.only(bottom: i == linhas - 1 ? 0 : 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: corSuperficieLista,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: corBordaLista),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: corBordaLista,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 12,
                          width: 150,
                          decoration: BoxDecoration(
                            color: corBordaLista,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 10,
                          width: 96,
                          decoration: BoxDecoration(
                            color: corBordaLista,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Mostrar aos poucos: só as opções mais usadas na tela e o
/// resto atrás do botão Mais, expansível no mesmo lugar.
class MostrarAosPoucosEstudos extends StatefulWidget {
  const MostrarAosPoucosEstudos({
    super.key,
    required this.filhos,
    this.visiveisInicial = 3,
    this.rotuloMais = 'Mais opções',
    this.rotuloMenos = 'Mostrar menos',
  });

  final List<Widget> filhos;
  final int visiveisInicial;
  final String rotuloMais;
  final String rotuloMenos;

  @override
  State<MostrarAosPoucosEstudos> createState() =>
      _MostrarAosPoucosEstudosState();
}

class _MostrarAosPoucosEstudosState
    extends State<MostrarAosPoucosEstudos> {
  bool _aberto = false;

  @override
  Widget build(BuildContext context) {
    final total = widget.filhos.length;
    final mostrar = _aberto || total <= widget.visiveisInicial
        ? total
        : widget.visiveisInicial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < mostrar; i++) widget.filhos[i],
        if (total > widget.visiveisInicial)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('mostrar-aos-poucos-botao'),
              onPressed: () => setState(() => _aberto = !_aberto),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              icon: Icon(
                _aberto ? Icons.expand_less : Icons.expand_more,
                size: 20,
              ),
              label: Text(
                _aberto
                    ? widget.rotuloMenos
                    : '${widget.rotuloMais} (${total - mostrar})',
              ),
            ),
          ),
      ],
    );
  }
}

/// Selo do efeito do padrão: a opção já escolhida, a mais
/// comum, ganha o selo para a pessoa decidir sem pensar muito.
class SeloPadraoEstudos extends StatelessWidget {
  const SeloPadraoEstudos({
    super.key,
    this.texto = 'Mais escolhido',
    this.cor = corPrincipal,
  });

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('selo-padrao-estudos'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 11,
          color: Colors.white,
        ),
      ),
    );
  }
}
