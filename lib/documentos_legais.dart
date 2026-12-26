import 'package:material_ui/material_ui.dart';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;

import 'motion_cenas_estudos.dart';
import 'precos_planos_estudos.dart';

/// Documentos legais próprios do Estudos Jurídicos, do Direito
/// Prime, em direitoprime.com.br. Nenhum lugar do aplicativo
/// abre Termos ou Privacidade de outro produto.
const emailSuporteDireitoPrime = 'suporte@direitoprime.com.br';
const siteDireitoPrime = 'https://direitoprime.com.br';

class SecaoDocumentoLegalEstudos {
  const SecaoDocumentoLegalEstudos(this.titulo, this.texto);
  final String titulo;
  final String texto;
}

const secoesTermosEstudos = <SecaoDocumentoLegalEstudos>[
  SecaoDocumentoLegalEstudos(
    '1. O serviço',
    'O Estudos Jurídicos, do Direito Prime, é uma plataforma de estudo '
        'jurídico com leis, Vade Mecum, questões, flashcards, biblioteca, '
        'audioaulas, resumos, mapas e ferramentas de inteligência '
        'artificial. O conteúdo é de apoio ao estudo e não substitui '
        'consulta a profissional habilitado nem a fonte oficial da norma.',
  ),
  SecaoDocumentoLegalEstudos(
    '2. Conta e acesso',
    'Para usar o conteúdo é preciso criar conta e manter os dados de '
        'acesso em sigilo. A pessoa responde pelo uso feito com a sua '
        'conta e deve avisar o suporte se suspeitar de acesso indevido.',
  ),
  SecaoDocumentoLegalEstudos(
    '3. Planos e preços',
    'Os preços públicos atuais são mensal de $precoMensalTextoEstudos '
        'por mês, anual de $precoAnualTextoEstudos por ano e vitalício '
        'de $precoVitalicioTextoEstudos em pagamento único, sem '
        'renovação. O plano básico gratuito continua disponível nos '
        'limites mostrados no aplicativo. Preço de loja de aplicativo, '
        'quando houver, aparece antes da compra na própria loja.',
  ),
  SecaoDocumentoLegalEstudos(
    '4. Pagamento, cancelamento e reembolso',
    'O pagamento é processado pelo meio escolhido na tela de compra, '
        'como Pix, cartão ou loja de aplicativo. Mensal e anual podem '
        'ser cancelados para não renovar, mantendo o acesso até o fim '
        'do período já pago. Pedido de reembolso segue a lei brasileira '
        'e as regras do meio de pagamento usado.',
  ),
  SecaoDocumentoLegalEstudos(
    '5. Uso permitido',
    'É proibido revender o acesso, compartilhar conta para uso '
        'coletivo, copiar o acervo em massa, tentar burlar limites do '
        'plano ou prejudicar o funcionamento do serviço. O descumprimento '
        'pode suspender ou encerrar a conta, com aviso quando possível.',
  ),
  SecaoDocumentoLegalEstudos(
    '6. Conteúdo e inteligência artificial',
    'Textos de leis devem ser conferidos na fonte oficial antes de '
        'uso profissional. Respostas, resumos e áudios gerados com '
        'inteligência artificial podem conter erro e servem como apoio '
        'de estudo, não como parecer jurídico.',
  ),
  SecaoDocumentoLegalEstudos(
    '7. Mudanças e contato',
    'Estes termos podem ser atualizados para refletir mudança do '
        'serviço ou da lei. Mudança relevante de preço ou de uso será '
        'avisada no aplicativo ou no site $siteDireitoPrime. Dúvidas '
        'pelo e-mail $emailSuporteDireitoPrime.',
  ),
];

const secoesPrivacidadeEstudos = <SecaoDocumentoLegalEstudos>[
  SecaoDocumentoLegalEstudos(
    '1. Quem trata os dados',
    'O Estudos Jurídicos, do Direito Prime, trata dados pessoais para '
        'criar e proteger a conta, entregar o estudo, cobrar plano '
        'quando contratado e melhorar o serviço, conforme a Lei Geral '
        'de Proteção de Dados, Lei nº 13.709/2018.',
  ),
  SecaoDocumentoLegalEstudos(
    '2. Dados usados',
    'Podem ser usados nome, e-mail, foto de perfil quando enviada, '
        'plano e situação da assinatura, progresso de estudo, grifos, '
        'anotações, favoritos, respostas de questões e flashcards, '
        'registros técnicos de acesso e mensagens enviadas ao suporte. '
        'Microfone e câmera so são usados quando a pessoa aciona a '
        'função que pede esses recursos.',
  ),
  SecaoDocumentoLegalEstudos(
    '3. Pagamento',
    'Dados de cartão não ficam salvos no aplicativo. A cobrança e '
        'feita pelo meio de pagamento escolhido, que trata os dados '
        'necessários para concluir a compra e evitar fraude.',
  ),
  SecaoDocumentoLegalEstudos(
    '4. Compartilhamento',
    'Dados são compartilhados apenas com fornecedores necessários '
        'para hospedagem, login, pagamento, notificação, áudio, '
        'inteligência artificial e suporte, sempre no limite da '
        'finalidade. Não vendemos dados pessoais.',
  ),
  SecaoDocumentoLegalEstudos(
    '5. Direitos da pessoa',
    'A pessoa pode pedir acesso, correção, portabilidade, exclusão '
        'quando cabível e informação sobre o tratamento dos seus dados '
        'pelo e-mail $emailSuporteDireitoPrime. Alguns registros podem '
        'ser mantidos pelo prazo exigido por lei ou para prova de '
        'pagamento e segurança.',
  ),
  SecaoDocumentoLegalEstudos(
    '6. Seguranca e retenção',
    'Usamos controle de acesso, conexão protegida e regras de acesso '
        'por conta no banco de dados. Dados de estudo ficam enquanto a '
        'conta existir ou enquanto forem necessários para a finalidade '
        'informada.',
  ),
  SecaoDocumentoLegalEstudos(
    '7. Mudanças e contato',
    'Esta politica pode ser atualizada para refletir mudança do '
        'serviço ou da lei. A versão vigente fica no aplicativo e no '
        'site $siteDireitoPrime. Dúvidas pelo e-mail '
        '$emailSuporteDireitoPrime.',
  ),
];

class TelaDocumentoLegalEstudos extends StatelessWidget {
  const TelaDocumentoLegalEstudos({super.key, required this.tipo});

  /// 'termos' ou 'privacidade'.
  final String tipo;

  bool get _termos => tipo == 'termos';

  @override
  Widget build(BuildContext context) {
    final secoes = _termos ? secoesTermosEstudos : secoesPrivacidadeEstudos;
    final titulo = _termos ? 'Termos de Uso' : 'Política de Privacidade';
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: const Color(0xFF181819),
        foregroundColor: Colors.white,
        title: Text(titulo),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Estudos Jurídicos · Direito Prime',
                    style: TextStyle(
                      color: Color(0xFFE61942),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    titulo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Atualizado em 23 de dezembro de 2026.',
                    style: TextStyle(color: Color(0xFFB8BCC6), fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  // Fatia decorativa motion: floreio de papel sob
                  // o titulo do documento, uma vez so, sem loop.
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: FloreioMotion(
                      visivel: true,
                      estilo: EstiloFloreioEstudos.vinha,
                      cor: Color(0xFFE61942),
                      tamanho: Size(220, 44),
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (final secao in secoes) ...[
                    Text(
                      secao.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      secao.texto,
                      style: const TextStyle(
                        color: Color(0xFFD7DAE0),
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
