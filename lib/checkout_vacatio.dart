// Checkout igual ao Assinatura.tsx real (view checkout).
//
// O billing nativo esta congelado no Vacatio real
// (lib/billing.ts: isBillingAvailable() retorna false, "Usando Asaas"),
// entao o pagamento e Asaas por cartao ou PIX, chamando as mesmas funcoes
// do mesmo Supabase: asaas-checkout e processar-pagamento
// (action check-pix-status). Nenhum pagamento e testado aqui e nenhum
// dado de cartao e salvo ou registrado, ele so vai no corpo da chamada,
// igual ao real.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'funil_assinatura_estudos.dart';
import 'motion_conta_estudos.dart';
import 'precos_planos_estudos.dart';
import 'temporizador_contagem.dart';
import 'velocidade_percebida_estudos.dart';
import 'conta_planos.dart'
    show
        CabecalhoAreaVacatio,
        PlanoOfertaVacatio,
        normalizarEmailVacatio,
        avisoVacatio,
        corBordaConta,
        corCardConta,
        corFundoConta,
        corMutedConta,
        corMutedTextoConta,
        corPrincipalConta,
        margemConta;

// Mascaras iguais as do Assinatura.tsx real.
String mascaraCartaoVacatio(String v) {
  final d = v.replaceAll(RegExp(r'\D'), '');
  final cortado = d.length > 16 ? d.substring(0, 16) : d;
  final partes = <String>[];
  for (var i = 0; i < cortado.length; i += 4) {
    partes.add(
      cortado.substring(i, i + 4 > cortado.length ? cortado.length : i + 4),
    );
  }
  return partes.join(' ');
}

String mascaraCpfVacatio(String v) {
  final d = v.replaceAll(RegExp(r'\D'), '');
  final c = d.length > 11 ? d.substring(0, 11) : d;
  if (c.length <= 3) return c;
  if (c.length <= 6) return '${c.substring(0, 3)}.${c.substring(3)}';
  if (c.length <= 9) {
    return '${c.substring(0, 3)}.${c.substring(3, 6)}.${c.substring(6)}';
  }
  return '${c.substring(0, 3)}.${c.substring(3, 6)}.${c.substring(6, 9)}-${c.substring(9)}';
}

String mascaraCepVacatio(String v) {
  final d = v.replaceAll(RegExp(r'\D'), '');
  final c = d.length > 8 ? d.substring(0, 8) : d;
  if (c.length <= 5) return c;
  return '${c.substring(0, 5)}-${c.substring(5)}';
}

String mascaraValidadeVacatio(String v) {
  final d = v.replaceAll(RegExp(r'\D'), '');
  final c = d.length > 4 ? d.substring(0, 4) : d;
  if (c.length <= 2) return c;
  return '${c.substring(0, 2)}/${c.substring(2)}';
}

String mascaraTelefoneVacatio(String v) {
  final d = v.replaceAll(RegExp(r'\D'), '');
  final c = d.length > 11 ? d.substring(0, 11) : d;
  if (c.isEmpty) return '';
  if (c.length <= 2) return '($c';
  if (c.length <= 7) return '(${c.substring(0, 2)}) ${c.substring(2)}';
  return '(${c.substring(0, 2)}) ${c.substring(2, 7)}-${c.substring(7)}';
}

String formatarRealVacatio(double valor) {
  final sinal = valor < 0 ? '-' : '';
  final fixo = valor.abs().toStringAsFixed(2);
  final partes = fixo.split('.');
  final inteiro = partes[0];
  final grupos = <String>[];
  for (var i = inteiro.length; i > 0; i -= 3) {
    grupos.insert(0, inteiro.substring(i - 3 < 0 ? 0 : i - 3, i));
  }
  return '${sinal}R\$ ${grupos.join('.')},${partes[1]}';
}

String _digitosCheckout(String v) => v.replaceAll(RegExp(r'\D'), '');

/// CPF com digito verificador. Tamanho certo com checksum errado
/// para aqui, antes de gastar rede e de o Asaas recusar sem explicar.
bool cpfValidoVacatio(String cpf) {
  final d = _digitosCheckout(cpf);
  if (d.length != 11) return false;
  if (RegExp(r'^(\d)\1{10}$').hasMatch(d)) return false;
  int digito(int quantidade) {
    var soma = 0;
    for (var i = 0; i < quantidade; i++) {
      soma += int.parse(d[i]) * (quantidade + 1 - i);
    }
    final resto = (soma * 10) % 11;
    return resto == 10 ? 0 : resto;
  }

  return digito(9) == int.parse(d[9]) && digito(10) == int.parse(d[10]);
}

/// Telefone brasileiro com DDD: DDD de 2 numeros, depois 8 numeros
/// de fixo ou 9 de celular comecando com 9. Codigo do pais 55 na
/// frente e aceito. Sem DDD ou faltando numero nao passa.
bool telefoneValidoVacatio(String telefone) {
  var d = _digitosCheckout(telefone);
  if ((d.length == 12 || d.length == 13) && d.startsWith('55')) {
    d = d.substring(2);
  }
  if (d.length != 10 && d.length != 11) return false;
  if (RegExp(r'^(\d)\1+$').hasMatch(d)) return false;
  final ddd = int.parse(d.substring(0, 2));
  if (ddd < 11 || ddd > 99) return false;
  // Celular tem 9 numeros e comeca com 9, fixo tem 8 e comeca de 2 a 5.
  return d.length == 11 ? d[2] == '9' : '2345'.contains(d[2]);
}

const _erroTelefoneVacatio =
    'Confira o celular com DDD. Exemplo: (11) 98765-4321.';

/// Validacao de formato antes de gastar rede e de cobrar. Campo
/// incompleto, CPF com digito errado, celular sem DDD, validade
/// vencida e CEP curto param aqui, com erro claro na tela.
String? validarCheckoutCartaoVacatio({
  required String numero,
  required String nome,
  required String validade,
  required String cvv,
  required String cpf,
  required String telefone,
  required String cep,
  required String numeroEndereco,
  DateTime? agora,
}) {
  final num = _digitosCheckout(numero);
  if (num.length < 13 || num.length > 19) {
    return 'Confira o número do cartão.';
  }
  if (nome.trim().length < 3) return 'Informe o nome como está no cartão.';
  final val = _digitosCheckout(validade);
  if (val.length != 4) return 'Confira a validade do cartão.';
  final mes = int.parse(val.substring(0, 2));
  final ano = 2000 + int.parse(val.substring(2));
  final hoje = agora ?? DateTime.now();
  if (mes < 1 ||
      mes > 12 ||
      ano < hoje.year ||
      (ano == hoje.year && mes < hoje.month)) {
    return 'Cartão vencido ou validade inválida.';
  }
  if (_digitosCheckout(cvv).length < 3 || _digitosCheckout(cvv).length > 4) {
    return 'Confira o código de segurança do cartão.';
  }
  if (!cpfValidoVacatio(cpf)) {
    return 'Confira o CPF do titular. Ele precisa ter 11 números válidos.';
  }
  if (!telefoneValidoVacatio(telefone)) return _erroTelefoneVacatio;
  if (_digitosCheckout(cep).length != 8) return 'Confira o CEP.';
  if (numeroEndereco.trim().isEmpty) {
    return 'Informe o número do endereço do titular.';
  }
  return null;
}

/// Pix pede só o CPF. Nome e e-mail vêm da conta logada e o Asaas
/// não exige telefone, CEP nem endereço para gerar a cobrança Pix.
String? validarCheckoutPixVacatio({required String cpf}) {
  if (!cpfValidoVacatio(cpf)) {
    return 'Confira o CPF. Ele precisa ter 11 números válidos.';
  }
  return null;
}

/// Precos publicos unicos: mensal R$ 29,90, anual R$ 99,90 e
/// vitalicio R$ 149,90 em pagamento unico. Plano desconhecido e erro,
/// nunca cai em outro preco.
const valoresPlanosVacatio = valoresPlanosEstudos;

double valorPlanoVacatio(String planoId) {
  final valor = valoresPlanosVacatio[planoId];
  if (valor == null) {
    throw ArgumentError.value(planoId, 'planoId', 'Plano desconhecido');
  }
  return valor;
}

/// Parcelamento no cartao de 1 a 12 vezes no anual e no vitalicio,
/// batendo com parcelas_max do servidor em asaas_planos. Mensal e
/// recorrente e sempre cobra 1 vez por ciclo. Anual em 1 vez e
/// recorrencia anual, anual parcelado vale 1 ano sem renovacao
/// automatica e a primeira parcela confirmada libera o Premium.
int parcelasCheckoutVacatio(String planoId, int parcelas) =>
    planoId == 'vitalicio' || planoId == 'anual'
    ? parcelas.clamp(1, 12)
    : 1;

/// Confirmacao provada na resposta do servidor: confirmed true,
/// Premium ativo provado pelo servidor, intencao concluida ou
/// status de pagamento recebido. A resposta do asaas-checkout usa
/// status concluida e premiumAtivo, inclusive na primeira parcela
/// confirmada de compra parcelada. Sem isso, nada e sucesso.
bool pagamentoConfirmadoVacatio(Map<String, dynamic> dados) {
  if (dados['confirmed'] == true || dados['premiumAtivo'] == true) {
    return true;
  }
  final status = dados['status']?.toString().trim().toUpperCase();
  return status == 'CONFIRMED' ||
      status == 'RECEIVED' ||
      status == 'PAID' ||
      status == 'CONCLUIDA';
}

class DadosCartaoVacatio {
  const DadosCartaoVacatio({
    required this.numero,
    required this.nome,
    required this.validade,
    required this.cvv,
    required this.cpf,
    required this.telefone,
    required this.cep,
    required this.numeroEndereco,
    required this.parcelas,
  });

  final String numero;
  final String nome;
  final String validade;
  final String cvv;
  final String cpf;
  final String telefone;
  final String cep;
  final String numeroEndereco;
  final int parcelas;
}

/// Prazo para pagar o PIX: 10 minutos da geracao do codigo.
const prazoPixVacatio = Duration(minutes: 10);

/// Validade que vale na tela: 10 minutos da geracao, ou menos se o
/// servidor mandar validade menor. Validade maior do servidor nao
/// estica o prazo, e sem validade do servidor valem os 10 minutos.
DateTime expiracaoPixVacatio({
  required DateTime geradoEm,
  DateTime? expiraServidor,
}) {
  final teto = geradoEm.add(prazoPixVacatio);
  if (expiraServidor != null && expiraServidor.isBefore(teto)) {
    return expiraServidor;
  }
  return teto;
}

/// Contagem visivel do prazo, no formato 09:59.
String formatarRestantePixVacatio(Duration restante) {
  final segundos = restante.isNegative
      ? 0
      : (restante.inMilliseconds / 1000).ceil();
  final minutos = (segundos ~/ 60).toString().padLeft(2, '0');
  final resto = (segundos % 60).toString().padLeft(2, '0');
  return '$minutos:$resto';
}

class ResultadoPixVacatio {
  const ResultadoPixVacatio({
    this.qrBase64,
    this.copiaECola,
    this.paymentId,
    this.invoiceUrl,
    this.expiraEm,
    this.geradoEm,
  });

  final String? qrBase64;
  final String? copiaECola;
  final String? paymentId;
  final String? invoiceUrl;

  /// Validade do QR que o servidor devolve em pixExpirationDate.
  /// Sem ela a tela dizia aguardando para sempre, mesmo expirado.
  final DateTime? expiraEm;

  /// Quando o codigo foi gerado. Com ele a validade efetiva fecha
  /// em 10 minutos da geracao, ver [expiracaoPixVacatio].
  final DateTime? geradoEm;

  bool get temQr => qrBase64?.isNotEmpty ?? false;
  bool get temCopiaECola => copiaECola?.isNotEmpty ?? false;

  /// Mesmo PIX com geracao marcada e validade efetiva aplicada.
  /// Quem gera marca a hora, a tela marca na chegada se vier sem.
  ResultadoPixVacatio comGeracao(DateTime agora) {
    final geracao = geradoEm ?? agora;
    return ResultadoPixVacatio(
      qrBase64: qrBase64,
      copiaECola: copiaECola,
      paymentId: paymentId,
      invoiceUrl: invoiceUrl,
      expiraEm: expiracaoPixVacatio(
        geradoEm: geracao,
        expiraServidor: expiraEm,
      ),
      geradoEm: geracao,
    );
  }

  Duration? restanteEm(DateTime agora) => expiraEm?.difference(agora);

  bool expiradoEm(DateTime agora) =>
      expiraEm != null && !expiraEm!.isAfter(agora);
}

/// Estado do PIX conferido no servidor. Expirado e estado proprio,
/// nunca aguardando eterno.
enum EstadoPixVacatio { aguardando, confirmado, expirado }

EstadoPixVacatio estadoPixVacatio(
  Map<String, dynamic> dados, {
  DateTime? agora,
}) {
  if (pagamentoConfirmadoVacatio(dados) || dados['pago'] == true) {
    return EstadoPixVacatio.confirmado;
  }
  final status = dados['status']?.toString().trim().toUpperCase();
  if (const {
    'OVERDUE',
    'EXPIRED',
    'CANCELLED',
    'CANCELED',
    'DELETED',
    'REFUNDED',
    'CHARGEBACK_REQUESTED',
    'CHARGEBACK_DISPUTE',
  }.contains(status)) {
    return EstadoPixVacatio.expirado;
  }
  final validade = DateTime.tryParse(
    '${dados['pixExpirationDate'] ?? dados['expirationDate'] ?? dados['expiresAt'] ?? ''}',
  );
  if (validade != null && !validade.isAfter(agora ?? DateTime.now())) {
    return EstadoPixVacatio.expirado;
  }
  return EstadoPixVacatio.aguardando;
}

/// Tentativa de compra guardada fora da tela, por usuario, plano e
/// metodo. Sair e voltar reaproveita a mesma chave e o servidor
/// reconhece a mesma intencao, sem cobrar duas vezes. A tentativa
/// vence em 24 horas e nasce outra depois de recusa definitiva ou
/// de PIX expirado, quando a pessoa pede um codigo novo.
const validadeTentativaCheckoutVacatio = Duration(hours: 24);

String? chaveTentativaValidaVacatio(String? gravada, DateTime agora) {
  final partes = (gravada ?? '').split('|');
  if (partes.length != 2) return null;
  final criada = int.tryParse(partes[0]);
  final chave = partes[1].trim();
  if (criada == null || chave.isEmpty) return null;
  final idade = agora.difference(DateTime.fromMillisecondsSinceEpoch(criada));
  if (idade.isNegative || idade > validadeTentativaCheckoutVacatio) {
    return null;
  }
  return chave;
}

/// Porta do checkout. A implementacao real e o SupabaseCheckoutGateway.
/// Testes injetam outra implementacao e nenhum pagamento real acontece.
abstract class CheckoutGateway {
  Future<void> pagarCartao({
    required String planoId,
    required String email,
    required DadosCartaoVacatio dados,
  });

  Future<ResultadoPixVacatio> gerarPix({
    required String planoId,
    required String email,
    required String cpf,
  });

  /// True quando o PIX foi recebido ou confirmado, igual ao polling real.
  Future<bool> pixConfirmado(String paymentId);

  /// Estado completo do PIX. Implementacao antiga so sabe confirmado
  /// ou aguardando, a real tambem sabe expirado.
  Future<EstadoPixVacatio> estadoPix(String paymentId) async =>
      await pixConfirmado(paymentId)
      ? EstadoPixVacatio.confirmado
      : EstadoPixVacatio.aguardando;

  /// PIX expirado pede tentativa nova: a chave antiga nao volta.
  Future<void> prepararNovaTentativaPix(String planoId) async {}
}

/// Recusa que o servidor ja decidiu. So ela renova a tentativa:
/// erro de rede e pagamento pendente mantem a mesma chave, porque a
/// cobranca pode existir e repetir com chave nova cobraria de novo.
class _RecusaDefinitivaCheckout extends StateError {
  _RecusaDefinitivaCheckout(super.mensagem);
}

class SupabaseCheckoutGateway implements CheckoutGateway {
  String _novaChave(String planoId, String metodo) =>
      '$planoId-$metodo-'
      '${DateTime.now().microsecondsSinceEpoch}-'
      '${Random.secure().nextInt(1 << 32)}';

  /// Chave da tentativa guardada no aparelho, por usuario, plano e
  /// metodo. Fechar a tela ou o aplicativo nao cria cobranca nova.
  Future<String> chaveTentativaVacatio(
    String planoId,
    String metodo, {
    bool renovar = false,
  }) async {
    final usuarioId = _db?.auth.currentUser?.id ?? 'sem-login';
    final prefs = await SharedPreferences.getInstance();
    final chavePrefs = 'checkout_tentativa_v1:$usuarioId:$planoId:$metodo';
    if (!renovar) {
      final valida = chaveTentativaValidaVacatio(
        prefs.getString(chavePrefs),
        DateTime.now(),
      );
      if (valida != null) return valida;
    }
    final nova = _novaChave(planoId, metodo);
    await prefs.setString(
      chavePrefs,
      '${DateTime.now().millisecondsSinceEpoch}|$nova',
    );
    return nova;
  }

  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _invocar(
    String funcao,
    Map<String, dynamic> corpo,
  ) async {
    final db = _db;
    if (db == null || db.auth.currentUser == null) {
      throw StateError('Faça login para assinar');
    }
    final FunctionResponse resposta;
    try {
      resposta = await db.functions
          .invoke(funcao, body: corpo)
          .timeout(const Duration(seconds: 30));
    } on FunctionException catch (e) {
      // Non-2xx chega como excecao, nao como resposta. So mensagem
      // curta do servidor vai para a tela, sem detalhe interno.
      final detalhes = e.details;
      final bruto = detalhes is Map
          ? (detalhes['error'] ?? detalhes['message'])?.toString()
          : null;
      final limpo = (bruto ?? '').trim();
      throw _RecusaDefinitivaCheckout(
        limpo.isNotEmpty && limpo.length <= 160
            ? limpo
            : 'Erro ao processar pagamento.',
      );
    }
    final dados = resposta.data;
    if (dados is Map && dados['error'] != null) {
      final limpo = dados['error'].toString().trim();
      throw _RecusaDefinitivaCheckout(
        limpo.isNotEmpty && limpo.length <= 160
            ? limpo
            : 'Erro ao processar pagamento.',
      );
    }
    if (resposta.status >= 400) {
      throw _RecusaDefinitivaCheckout('Erro ao processar pagamento.');
    }
    return dados is Map
        ? Map<String, dynamic>.from(dados)
        : <String, dynamic>{};
  }

  @override
  Future<void> pagarCartao({
    required String planoId,
    required String email,
    required DadosCartaoVacatio dados,
  }) async {
    // Casamento pelo login: Asaas recebe sempre o e-mail da sessao
    // autenticada normalizado, nunca um e-mail divergente da tela.
    final emailConta = normalizarEmailVacatio(
      _db?.auth.currentUser?.email ?? email,
    );
    final partes = dados.validade.split('/');
    final mes = partes.isNotEmpty ? partes[0] : '';
    final anoBruto = partes.length > 1 ? partes[1] : '';
    // Plano desconhecido para aqui, antes de qualquer cobranca.
    valorPlanoVacatio(planoId);
    // Parcelas de 1 a 12 no anual e no vitalicio, igual ao
    // servidor. Mensal recorrente nao parcela.
    final Map<String, dynamic> resposta;
    try {
      resposta = await _invocar('asaas-checkout', {
        'plan': planoId,
        'email': emailConta,
        'cpfCnpj': dados.cpf,
        'phone': dados.telefone,
        'idempotencyKey': await chaveTentativaVacatio(planoId, 'cartao'),
        'installmentCount': parcelasCheckoutVacatio(planoId, dados.parcelas),
        'creditCard': {
          'holderName': dados.nome,
          'number': dados.numero.replaceAll(' ', ''),
          'expiryMonth': mes,
          'expiryYear': anoBruto.length == 2 ? '20$anoBruto' : anoBruto,
          'ccv': dados.cvv,
        },
        'creditCardHolderInfo': {
          'name': dados.nome,
          'email': emailConta,
          'cpfCnpj': dados.cpf,
          'postalCode': dados.cep,
          'addressNumber': dados.numeroEndereco.trim(),
          'phone': dados.telefone,
        },
      });
    } on _RecusaDefinitivaCheckout {
      // Cartao recusado de forma definitiva: corrigir o cartao e uma
      // tentativa nova, com chave nova. Sem isto a chave antiga
      // prendia a compra recusada.
      await chaveTentativaVacatio(planoId, 'cartao', renovar: true);
      rethrow;
    }
    if (!pagamentoConfirmadoVacatio(resposta)) {
      throw StateError(
        'Pagamento ainda não confirmado. Ele pode estar pendente, '
        'confira sua assinatura antes de tentar de novo.',
      );
    }
  }

  @override
  Future<ResultadoPixVacatio> gerarPix({
    required String planoId,
    required String email,
    required String cpf,
  }) async {
    // PIX nos tres planos, sem transformar o plano. Desconhecido e erro.
    valorPlanoVacatio(planoId);
    final emailConta = normalizarEmailVacatio(
      _db?.auth.currentUser?.email ?? email,
    );
    final dados = await _invocar('asaas-checkout', {
      'plan': planoId,
      'email': emailConta,
      'cpfCnpj': cpf,
      'idempotencyKey': await chaveTentativaVacatio(planoId, 'pix'),
    });
    String? texto(Object? v) {
      final t = v?.toString().trim() ?? '';
      return t.isEmpty ? null : t;
    }

    // Geracao marcada na chegada da resposta: a validade efetiva
    // fecha em 10 minutos daqui, ou antes se o servidor mandar menos.
    final resultado = ResultadoPixVacatio(
      qrBase64: texto(dados['pixQrCode']),
      copiaECola: texto(dados['pixCopyPaste']),
      paymentId: texto(dados['paymentId']),
      invoiceUrl: texto(dados['invoiceUrl']),
      expiraEm: DateTime.tryParse(
        '${dados['pixExpirationDate'] ?? dados['expirationDate'] ?? dados['expiresAt'] ?? ''}',
      ),
    ).comGeracao(DateTime.now());
    if (!resultado.temQr &&
        !resultado.temCopiaECola &&
        resultado.invoiceUrl == null) {
      throw StateError('Erro ao gerar PIX');
    }
    return resultado;
  }

  @override
  Future<EstadoPixVacatio> estadoPix(String paymentId) async {
    final dados = await _invocar('processar-pagamento', {
      'action': 'check-pix-status',
      'paymentId': paymentId,
    });
    return estadoPixVacatio(dados);
  }

  @override
  Future<bool> pixConfirmado(String paymentId) async =>
      await estadoPix(paymentId) == EstadoPixVacatio.confirmado;

  @override
  Future<void> prepararNovaTentativaPix(String planoId) async {
    await chaveTentativaVacatio(planoId, 'pix', renovar: true);
  }
}

/// Tela Checkout: abas Cartao e PIX nos tres planos, mesmos campos,
/// parcelas de 1 a 12 no anual e no vitalicio, QR do PIX com copia e cola,
/// prazo de 10 minutos com contagem visivel e conferencia a cada
/// 5 segundos ate expirar. Premium so libera apos a confirmacao.
class TelaCheckoutVacatio extends StatefulWidget {
  const TelaCheckoutVacatio({
    super.key,
    required this.plano,
    required this.email,
    this.gateway,
    this.onConcluido,
    this.agora,
  });

  final PlanoOfertaVacatio plano;
  final String email;
  final CheckoutGateway? gateway;

  /// Relogio da contagem do PIX. Teste injeta, uso real e o aparelho.
  final DateTime Function()? agora;

  /// Chamado quando o pagamento confirma. A integracao recarrega a
  /// assinatura e mostra as boas-vindas Premium, igual ao welcome real.
  final VoidCallback? onConcluido;

  @override
  State<TelaCheckoutVacatio> createState() => _TelaCheckoutVacatioState();
}

class _TelaCheckoutVacatioState extends State<TelaCheckoutVacatio>
    with SingleTickerProviderStateMixin {
  late final CheckoutGateway _gateway =
      widget.gateway ?? SupabaseCheckoutGateway();
  final _numero = TextEditingController();
  final _nome = TextEditingController();
  final _validade = TextEditingController();
  final _cvv = TextEditingController();
  final _cpf = TextEditingController();
  final _telefone = TextEditingController();
  final _cep = TextEditingController();
  final _numeroEndereco = TextEditingController();
  int _parcelas = 1;
  bool _processando = false;
  bool _pixCopiado = false;
  bool _pixConfirmado = false;
  bool _pixExpirado = false;
  bool _conferindoManual = false;
  ResultadoPixVacatio? _pix;
  Timer? _timerContagemPix;
  Timer? _timerCopiado;
  bool _conferindoPix = false;
  bool _conferenciaFinalPix = false;
  // Contagem do Pix fora do setState da tela toda: so o texto
  // e a barra do prazo redesenham a cada segundo.
  final _restantePix = ValueNotifier<Duration?>(null);
  Uint8List? _qrBytes;
  int _abaCheckout = 0;
  final _camposTocados = <TextEditingController>{};
  late final TabController _controladorAbas;
  final Map<String, Future<void>> _preencheuInformacoesFuturos = {};

  bool get _parcelavel =>
      widget.plano.id == 'vitalicio' || widget.plano.id == 'anual';
  double get _valor => valorPlanoVacatio(widget.plano.id);
  DateTime _agora() => widget.agora?.call() ?? DateTime.now();

  List<TextEditingController> get _controladoresFormulario => [
    _numero,
    _nome,
    _validade,
    _cvv,
    _cpf,
    _telefone,
    _cep,
    _numeroEndereco,
  ];

  @override
  void initState() {
    super.initState();
    _controladorAbas = TabController(length: 2, vsync: this)
      ..addListener(_ouvirAbaCheckout);
    for (final controlador in _controladoresFormulario) {
      controlador.addListener(_conferirPreencheuInformacoes);
    }
    registrarEventoFunilAssinaturaSemEsperarEstudos(
      eventoAbriuCheckoutEstudos,
      plano: widget.plano.id,
    );
  }

  bool get _formularioCartaoValido =>
      validarCheckoutCartaoVacatio(
        numero: _numero.text,
        nome: _nome.text,
        validade: _validade.text,
        cvv: _cvv.text,
        cpf: _cpf.text,
        telefone: _telefone.text,
        cep: _cep.text,
        numeroEndereco: _numeroEndereco.text,
        agora: _agora(),
      ) ==
      null;

  bool get _formularioPixValido =>
      validarCheckoutPixVacatio(cpf: _cpf.text) == null;

  Future<void> _registrarPreencheuInformacoes(String metodo) {
    final existente = _preencheuInformacoesFuturos[metodo];
    if (existente != null) return existente;
    final futuro = registrarEventoFunilAssinaturaEstudos(
      eventoPreencheuInformacoesEstudos,
      plano: widget.plano.id,
      metodo: metodo,
    );
    _preencheuInformacoesFuturos[metodo] = futuro;
    return futuro;
  }

  /// Preencheu informacoes nasce quando o formulario da aba aberta
  /// fica valido, antes de enviar pagamento. So plano e metodo vao
  /// para o funil, nenhum dado digitado sai da tela por este evento.
  void _conferirPreencheuInformacoes() {
    if (_abaCheckout == 0 && _formularioCartaoValido) {
      unawaited(_registrarPreencheuInformacoes('cartao'));
    } else if (_abaCheckout == 1 && _formularioPixValido) {
      unawaited(_registrarPreencheuInformacoes('pix'));
    }
  }

  void _trocarAbaCheckout(int aba) {
    if (_abaCheckout == aba) return;
    _abaCheckout = aba;
    _conferirPreencheuInformacoes();
  }

  void _ouvirAbaCheckout() => _trocarAbaCheckout(_controladorAbas.index);

  @override
  void dispose() {
    _timerContagemPix?.cancel();
    _timerCopiado?.cancel();
    for (final c in _controladoresFormulario) {
      c.removeListener(_conferirPreencheuInformacoes);
      c.dispose();
    }
    _controladorAbas
      ..removeListener(_ouvirAbaCheckout)
      ..dispose();
    _restantePix.dispose();
    super.dispose();
  }

  Future<void> _pagarCartao() async {
    if (_processando) return;
    final erro = validarCheckoutCartaoVacatio(
      numero: _numero.text,
      nome: _nome.text,
      validade: _validade.text,
      cvv: _cvv.text,
      cpf: _cpf.text,
      telefone: _telefone.text,
      cep: _cep.text,
      numeroEndereco: _numeroEndereco.text,
      agora: _agora(),
    );
    if (erro != null) {
      avisoVacatio(context, erro);
      return;
    }
    setState(() => _processando = true);
    await _registrarPreencheuInformacoes('cartao');
    await registrarEventoFunilAssinaturaEstudos(
      eventoEnviouPagamentoEstudos,
      plano: widget.plano.id,
      metodo: 'cartao',
    );
    try {
      await _gateway.pagarCartao(
        planoId: widget.plano.id,
        email: widget.email,
        dados: DadosCartaoVacatio(
          numero: _numero.text,
          nome: _nome.text,
          validade: _validade.text,
          cvv: _cvv.text,
          cpf: _cpf.text,
          telefone: _telefone.text,
          cep: _cep.text,
          numeroEndereco: _numeroEndereco.text,
          parcelas: _parcelas,
        ),
      );
      if (!mounted) return;
      avisoVacatio(context, 'Pagamento processado com sucesso!');
      widget.onConcluido?.call();
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        final detalhe = e is StateError ? e.message : '';
        avisoVacatio(context, 'Erro ao processar pagamento. $detalhe'.trim());
      }
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  void _pararTimersPix() {
    _timerContagemPix?.cancel();
  }

  /// Premium so libera aqui, com confirmacao do servidor na mao.
  void _marcarPixConfirmado() {
    if (_pixConfirmado) return;
    _pararTimersPix();
    setState(() {
      _pixConfirmado = true;
      _pixExpirado = false;
    });
    avisoVacatio(context, 'Pagamento PIX confirmado!');
    widget.onConcluido?.call();
  }

  void _marcarPixExpirado() {
    _pararTimersPix();
    if (mounted && !_pixConfirmado) {
      setState(() => _pixExpirado = true);
    }
  }

  /// Uma conferencia no servidor, sem sobrepor outra. Retorna null
  /// em falha de rede ou se ja houver conferencia em andamento.
  Future<EstadoPixVacatio?> _consultarEstadoPix(ResultadoPixVacatio pix) async {
    if (pix.paymentId == null || _conferindoPix || _pixConfirmado) {
      return null;
    }
    _conferindoPix = true;
    try {
      final estado = await _gateway.estadoPix(pix.paymentId!);
      if (!mounted || _pixConfirmado || !identical(_pix, pix)) {
        return estado;
      }
      if (estado == EstadoPixVacatio.confirmado) {
        _marcarPixConfirmado();
      } else if (estado == EstadoPixVacatio.expirado) {
        _marcarPixExpirado();
      }
      return estado;
    } catch (_) {
      // Falha de conferencia nao derruba a tela nem libera Premium.
      return null;
    } finally {
      _conferindoPix = false;
    }
  }

  /// Prazo acabou: conferencia final no servidor antes de expirar.
  /// Pagamento feito no ultimo instante confirma e libera. Sem
  /// confirmacao, expira, e a tela de expirado mantem o botao
  /// manual de conferir para quem ja pagou.
  Future<void> _expirarPix() async {
    final pix = _pix;
    if (pix == null ||
        _pixConfirmado ||
        _pixExpirado ||
        _conferenciaFinalPix ||
        _conferindoPix) {
      // Conferencia em andamento: o proximo tique tenta de novo.
      return;
    }
    _conferenciaFinalPix = true;
    _pararTimersPix();
    final estado = await _consultarEstadoPix(pix);
    if (!mounted || _pixConfirmado) return;
    if (estado != EstadoPixVacatio.expirado) _marcarPixExpirado();
  }

  /// Contagem visivel de 1 em 1 segundo e polling de 5 em 5
  /// segundos, os dois so ate o prazo de 10 minutos acabar.
  void _iniciarContagemEPollingPix(ResultadoPixVacatio pix) {
    _pararTimersPix();
    _conferenciaFinalPix = false;
    _restantePix.value = pix.restanteEm(_agora());
    // Um timer so: contagem de 1 em 1 segundo e conferencia
    // do Pix a cada 5 batidas, sem timer permanente duplicado.
    var batidas = 0;
    _timerContagemPix = temporizadorCadaSegundoEstudos((_) {
      if (!mounted || _pixConfirmado || _pixExpirado) return;
      batidas++;
      final restante = pix.restanteEm(_agora());
      if (restante == null) return;
      if (restante <= Duration.zero) {
        _restantePix.value = Duration.zero;
        _expirarPix();
        return;
      }
      _restantePix.value = restante;
      if (batidas % 5 != 0 || _conferindoPix) return;
      if (pix.expiradoEm(_agora())) {
        _expirarPix();
        return;
      }
      _consultarEstadoPix(pix);
    });
  }

  Future<void> _gerarPix() async {
    if (_processando || (_pix != null && !_pixExpirado)) return;
    final erro = validarCheckoutPixVacatio(cpf: _cpf.text);
    if (erro != null) {
      avisoVacatio(context, erro);
      return;
    }
    setState(() => _processando = true);
    await _registrarPreencheuInformacoes('pix');
    await registrarEventoFunilAssinaturaEstudos(
      eventoEnviouPagamentoEstudos,
      plano: widget.plano.id,
      metodo: 'pix',
    );
    try {
      if (_pixExpirado) {
        // Codigo expirado nao se reaproveita: tentativa nova, chave
        // nova, e a tela volta a aguardar o codigo novo.
        await _gateway.prepararNovaTentativaPix(widget.plano.id);
        _pararTimersPix();
        _pix = null;
        _qrBytes = null;
        _pixExpirado = false;
        _restantePix.value = null;
      }
      final pixBruto = await _gateway.gerarPix(
        planoId: widget.plano.id,
        email: widget.email,
        cpf: _cpf.text,
      );
      if (!mounted) return;
      // Validade efetiva na tela: 10 minutos da geracao, ou menos
      // se o servidor tiver mandado validade menor.
      final pix = pixBruto.comGeracao(_agora());
      Uint8List? qr;
      if (pix.qrBase64 != null) {
        try {
          qr = base64Decode(pix.qrBase64!);
        } catch (_) {
          qr = null;
        }
      }
      setState(() {
        _pix = pix;
        _qrBytes = qr;
        _pixConfirmado = false;
        _pixExpirado = pix.expiradoEm(_agora());
        _restantePix.value = pix.restanteEm(_agora());
      });
      if (!_pixExpirado) _iniciarContagemEPollingPix(pix);
    } catch (e) {
      if (mounted) {
        avisoVacatio(
          context,
          e is StateError ? e.message : 'Erro ao gerar PIX',
        );
      }
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  /// Conferencia manual para quem ja pagou e nao quer esperar o
  /// polling. Expirado aqui tambem vira estado expirado na tela.
  Future<void> _conferirPixAgora() async {
    final pix = _pix;
    if (pix?.paymentId == null ||
        _conferindoManual ||
        _conferindoPix ||
        _pixConfirmado) {
      return;
    }
    setState(() => _conferindoManual = true);
    try {
      final estado = await _consultarEstadoPix(pix!);
      if (!mounted || _pixConfirmado) return;
      if (estado == null) {
        avisoVacatio(context, 'Não consegui conferir agora. Tente de novo.');
      } else if (estado == EstadoPixVacatio.aguardando) {
        if (pix.expiradoEm(_agora())) {
          _marcarPixExpirado();
        } else {
          avisoVacatio(
            context,
            'Ainda não confirmou. Aguarde alguns instantes.',
          );
        }
      }
    } finally {
      if (mounted) setState(() => _conferindoManual = false);
    }
  }

  // O BotaoCopiarMotionEstudos copia o codigo; aqui fica so o
  // aviso e o estado copiado, igual ao comportamento anterior.
  void _aoCopiarPix() {
    if (!mounted) return;
    setState(() => _pixCopiado = true);
    avisoVacatio(context, 'Código PIX copiado!');
    _timerCopiado?.cancel();
    _timerCopiado = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _pixCopiado = false);
    });
  }

  Widget _campo({
    required String rotulo,
    required TextEditingController controller,
    required String placeholder,
    TextInputType teclado = TextInputType.text,
    String Function(String)? mascara,
    bool maiusculas = false,
    int? maxLength,
    List<String>? autofill,
    String? Function(String)? validador,
  }) {
    // Regra 660: mascara ja existia, Lei de Postel. Agora o campo
    // confere na hora, check verde quando passa e erro colado
    // quando a pessoa sai dele ou completa o tamanho esperado.
    final erro = validador?.call(controller.text);
    final mostrarErro =
        erro != null &&
        controller.text.isNotEmpty &&
        _camposTocados.contains(controller);
    final certo =
        validador != null && erro == null && controller.text.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: const TextStyle(fontSize: 12, color: corMutedTextoConta),
          ),
          const SizedBox(height: 6),
          Focus(
            onFocusChange: (focado) {
              if (!focado && mounted) {
                setState(() => _camposTocados.add(controller));
              }
            },
            child: TextField(
              controller: controller,
              keyboardType: teclado,
              maxLength: maxLength,
              autofillHints: autofill,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: maiusculas
                  ? TextCapitalization.characters
                  : TextCapitalization.none,
              onChanged: (valor) {
                var novo = maiusculas ? valor.toUpperCase() : valor;
                if (mascara != null) novo = mascara(novo);
                if (novo != valor) {
                  controller.value = TextEditingValue(
                    text: novo,
                    selection: TextSelection.collapsed(
                      offset: novo.length,
                    ),
                  );
                }
                if (mounted) setState(() {});
              },
              decoration: InputDecoration(
                labelText: rotulo,
                floatingLabelBehavior: FloatingLabelBehavior.never,
                hintText: placeholder,
                counterText: '',
                suffixIcon: certo
                    ? const Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: CheckCampoEstudos(),
                      )
                    : null,
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                filled: true,
                fillColor: corCardConta,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: mostrarErro
                        ? corErroCampoEstudos
                        : corBordaConta,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: mostrarErro
                        ? corErroCampoEstudos
                        : corBordaConta,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: mostrarErro
                        ? corErroCampoEstudos
                        : corPrincipalConta,
                  ),
                ),
              ),
            ),
          ),
          if (mostrarErro) ErroCampoEstudos(texto: erro),
        ],
      ),
    );
  }

  Widget _abaCartao() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(margemConta, 16, margemConta, 32),
      children: [
        _campo(
          rotulo: 'Número do cartão',
          autofill: const [AutofillHints.creditCardNumber],
          controller: _numero,
          placeholder: '0000 0000 0000 0000',
          teclado: TextInputType.number,
          mascara: mascaraCartaoVacatio,
          validador: (v) =>
              _digitosCheckout(v).length >= 13 &&
                      _digitosCheckout(v).length <= 19
                  ? null
                  : 'Confira o número do cartão.',
        ),
        _campo(
          rotulo: 'Nome no cartão',
          autofill: const [AutofillHints.creditCardName],
          controller: _nome,
          placeholder: 'Nome como está no cartão',
          maiusculas: true,
          validador: (v) => v.trim().length >= 3
              ? null
              : 'Informe o nome como está no cartão.',
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _campo(
                rotulo: 'Validade',
                autofill: const [AutofillHints.creditCardExpirationDate],
                controller: _validade,
                placeholder: 'MM/AA',
                teclado: TextInputType.number,
                mascara: mascaraValidadeVacatio,
                validador: (v) {
                  final d = _digitosCheckout(v);
                  if (d.length != 4) return 'Confira a validade.';
                  final mes = int.parse(d.substring(0, 2));
                  final ano = 2000 + int.parse(d.substring(2));
                  final hoje = _agora();
                  final vencido =
                      mes < 1 ||
                      mes > 12 ||
                      ano < hoje.year ||
                      (ano == hoje.year && mes < hoje.month);
                  return vencido
                      ? 'Cartão vencido ou validade inválida.'
                      : null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _campo(
                rotulo: 'CVV',
                autofill: const [AutofillHints.creditCardSecurityCode],
                controller: _cvv,
                placeholder: '000',
                teclado: TextInputType.number,
                maxLength: 4,
                mascara: (v) => v.replaceAll(RegExp(r'\D'), ''),
                validador: (v) =>
                    _digitosCheckout(v).length >= 3
                        ? null
                        : 'Confira o código de segurança.',
              ),
            ),
          ],
        ),
        _campo(
          rotulo: 'CPF do titular',
          controller: _cpf,
          placeholder: '000.000.000-00',
          teclado: TextInputType.number,
          mascara: mascaraCpfVacatio,
          validador: (v) => cpfValidoVacatio(v)
              ? null
              : 'Confira o CPF do titular. Ele precisa ter 11 números válidos.',
        ),
        _campo(
          rotulo: 'Telefone',
          autofill: const [AutofillHints.telephoneNumber],
          controller: _telefone,
          placeholder: '(00) 00000-0000',
          teclado: TextInputType.phone,
          mascara: mascaraTelefoneVacatio,
          validador: (v) =>
              telefoneValidoVacatio(v) ? null : _erroTelefoneVacatio,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: _campo(
                rotulo: 'CEP do titular',
                autofill: const [AutofillHints.postalCode],
                controller: _cep,
                placeholder: '00000-000',
                teclado: TextInputType.number,
                mascara: mascaraCepVacatio,
                validador: (v) => _digitosCheckout(v).length == 8
                    ? null
                    : 'Confira o CEP.',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _campo(
                rotulo: 'Nº do endereço',
                controller: _numeroEndereco,
                placeholder: 'Nº',
                validador: (v) => v.trim().isNotEmpty
                    ? null
                    : 'Informe o número do endereço do titular.',
              ),
            ),
          ],
        ),
        if (_parcelavel) ...[
          const Text(
            'Parcelas',
            style: TextStyle(fontSize: 12, color: corMutedTextoConta),
          ),
          const SizedBox(height: 6),
          ListaSuspensaMotionEstudos<int>(
            itens: [for (var n = 1; n <= 12; n++) n],
            valor: _parcelas,
            dica: 'Parcelas',
            corDestaque: corPrincipalConta,
            corMenu: corCardConta,
            rotuloDe: (n) =>
                '${n}x de ${formatarRealVacatio(_valor / n)} ${n == 1 ? '(à vista)' : 'sem juros'}',
            aoMudar: (v) => setState(() => _parcelas = v),
          ),
          const SizedBox(height: 8),
          Text(
            widget.plano.id == 'anual'
                ? 'Em 1 vez, renova todo ano. Parcelado, vale por 1 ano, sem renovação automática.'
                : 'Pagamento único, sem renovação. A primeira parcela confirmada libera o Premium.',
            style: const TextStyle(fontSize: 12, color: corMutedTextoConta),
          ),
          const SizedBox(height: 16),
        ],
        LayoutBuilder(
          builder: (context, limites) => BotaoEstadoMotionEstudos(
            fase: _processando
                ? FaseBotaoMotion.carregando
                : FaseBotaoMotion.pronto,
            rotulo:
                'Pagar ${_parcelavel && _parcelas > 1 ? '$_parcelas'
                            'x de ${formatarRealVacatio(_valor / _parcelas)}' : formatarRealVacatio(_valor)}',
            aoTocar: _processando ? null : _pagarCartao,
            largura: limites.maxWidth,
            altura: 52,
            cor: corPrincipalConta,
          ),
        ),
        const SizedBox(height: 16),
        const _RodapeSeguroCheckout(),
      ],
    );
  }

  Widget _abaPix() {
    final pix = _pix;
    return ListView(
      padding: const EdgeInsets.fromLTRB(margemConta, 16, margemConta, 32),
      children: [
        if (_pixConfirmado) ...[
          // O sucesso toma a tela no build, com titulo, mensagem
          // e o botao Voltar ao app.
          const SizedBox(height: 32),
        ] else if (pix == null) ...[
          _campo(
            rotulo: 'CPF',
            controller: _cpf,
            placeholder: '000.000.000-00',
            teclado: TextInputType.number,
            mascara: mascaraCpfVacatio,
            validador: (v) => cpfValidoVacatio(v)
                ? null
                : 'Confira o CPF. Ele precisa ter 11 números válidos.',
          ),
          LayoutBuilder(
            builder: (context, limites) => BotaoEstadoMotionEstudos(
              fase: _processando
                  ? FaseBotaoMotion.carregando
                  : FaseBotaoMotion.pronto,
              rotulo: 'Gerar PIX, ${formatarRealVacatio(_valor)}',
              aoTocar: _processando ? null : _gerarPix,
              largura: limites.maxWidth,
              altura: 52,
              cor: corPrincipalConta,
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Você terá 10 minutos para pagar depois de gerar o código. '
              'O Premium só libera após a confirmação do pagamento.',
              textAlign: TextAlign.center,
              style: TextStyle(color: corMutedTextoConta, fontSize: 12),
            ),
          ),
        ] else if (_pixExpirado) ...[
          const SizedBox(height: 32),
          const Center(
            child: IndicadorVerificacaoMotionEstudos(
              fase: FaseVerificacaoMotion.falha,
              tamanho: 72,
              corFalha: Color(0xFFE0A23C),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Este código PIX expirou',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'O prazo para pagar acabou e ele não recebe mais pagamento. '
              'Se você já pagou, confira agora. Se não pagou, gere um código novo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: corMutedTextoConta, fontSize: 14),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _processando ? null : _gerarPix,
            style: FilledButton.styleFrom(
              backgroundColor: corPrincipalConta,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(_processando ? 'Gerando...' : 'Gerar novo código PIX'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _conferindoManual ? null : _conferirPixAgora,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Já paguei, conferir agora'),
          ),
        ] else ...[
          Center(
            child: Text(
              pix.temCopiaECola || pix.temQr
                  ? 'Escaneie o QR Code ou copie o código'
                  : 'Abra o link da fatura para pagar',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
            ),
          ),
          const SizedBox(height: 16),
          if (_qrBytes != null)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Image.memory(
                  _qrBytes!,
                  width: 208,
                  height: 208,
                  semanticLabel: 'QR Code do PIX',
                  errorBuilder: (_, __, ___) => const SizedBox(
                    width: 208,
                    height: 208,
                    child: Icon(Icons.qr_code_2, size: 96, color: Colors.black),
                  ),
                ),
              ),
            )
          else
            const Center(
              child: Text(
                'Use o código copia e cola abaixo para pagar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: corMutedTextoConta, fontSize: 14),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: corCardConta,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: corBordaConta),
                  ),
                  child: SelectableText(
                    // Fatura so com endereco e link, nunca codigo PIX.
                    pix.copiaECola ?? pix.invoiceUrl ?? '',
                    maxLines: 2,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
              if (pix.temCopiaECola) ...[
                const SizedBox(width: 8),
                BotaoCopiarMotionEstudos(
                  texto: pix.copiaECola ?? '',
                  rotulo: 'Copiar',
                  rotuloCopiado: 'Copiado',
                  cor: _pixCopiado
                      ? const Color(0xFF10B981)
                      : corMutedTextoConta,
                  aoCopiar: _aoCopiarPix,
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<Duration?>(
            valueListenable: _restantePix,
            builder: (_, restantePix, _) {
              final restante =
                  restantePix ?? pix.restanteEm(_agora()) ?? prazoPixVacatio;
              return Column(
                children: [
                  Center(
                    child: Text(
                      'Pague em até 10 minutos. Tempo restante: '
                      '${formatarRestantePixVacatio(restante)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w400),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Regra 660, espera com prazo: barra do tempo que
                  // falta, junto da contagem, nunca espera sem prazo.
                  LinearProgressIndicator(
                    value: (restante.inSeconds / prazoPixVacatio.inSeconds)
                        .clamp(0.0, 1.0),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(99),
                    color: corPrincipalConta,
                    backgroundColor: corBordaConta,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IndicadorVerificacaoMotionEstudos(
                fase: FaseVerificacaoMotion.conferindo,
                tamanho: 28,
                espessura: 3,
                cor: corPrincipalConta,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Aguardando confirmação do pagamento. '
                  'O Premium só libera depois que ele confirmar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: corMutedTextoConta),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _conferindoManual ? null : _conferirPixAgora,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              _conferindoManual ? 'Conferindo...' : 'Já paguei, conferir agora',
            ),
          ),
        ],
        const SizedBox(height: 16),
        const _RodapeSeguroCheckout(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final abas = <Tab>[
      const Tab(
        icon: Icon(Icons.credit_card_outlined, size: 16),
        text: 'Cartão',
      ),
      const Tab(icon: Icon(Icons.pix_outlined, size: 16), text: 'PIX'),
    ];
    return Scaffold(
      backgroundColor: corFundoConta,
      body: SucessoTelaMotionEstudos(
        concluido: _pixConfirmado,
        titulo: 'Pagamento confirmado!',
        mensagem: 'Seu plano Premium já está ativo.',
        cor: const Color(0xFF12734A),
        acao: FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF12734A),
            minimumSize: const Size(220, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Voltar ao app'),
        ),
        filho: Column(
          children: [
            CabecalhoAreaVacatio(
              titulo: 'Checkout',
              icone: Icons.credit_card_outlined,
              subtitulo: widget.plano.nome,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                margemConta,
                12,
                margemConta,
                0,
              ),
              child: EtapasPacoteMotionEstudos(
                etapas: const ['Plano', 'Pagamento', 'Premium ativo'],
                atual: _pixConfirmado
                    ? 2
                    : (_pix != null || _processando ? 1 : 0),
                cor: corPrincipalConta,
                corPacote: corPrincipalConta,
              ),
            ),
          Container(
            margin: const EdgeInsets.fromLTRB(margemConta, 12, margemConta, 0),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: corMutedConta,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _controladorAbas,
              tabs: abas,
              onTap: _trocarAbaCheckout,
              indicator: BoxDecoration(
                color: corCardConta,
                borderRadius: BorderRadius.circular(10),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: corMutedTextoConta,
              dividerColor: Colors.transparent,
            ),
          ),
            Expanded(
              child: TabBarView(
                controller: _controladorAbas,
                children: [_abaCartao(), _abaPix()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RodapeSeguroCheckout extends StatelessWidget {
  const _RodapeSeguroCheckout();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.lock_outline, size: 14, color: corMutedTextoConta),
      SizedBox(width: 6),
      Flexible(
        child: Text(
          'Criptografia SSL, processado por Asaas',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: corMutedTextoConta),
        ),
      ),
    ],
  );
}
