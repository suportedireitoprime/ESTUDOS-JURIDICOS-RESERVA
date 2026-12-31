// Conta, Planos, Minha Assinatura e Configuracoes convertidos do Vacatio
// real (Perfil.tsx, Assinatura.tsx, PlanosAtivos.tsx,
// MinhaAssinaturaView.tsx, CancelarAssinaturaSheet.tsx e
// componentes/perfil), mesmo Supabase da VPS. O checkout fica em
// checkout_vacatio.dart, igual a view checkout do Assinatura.tsx.
//
// Regras de preco e pagamento:
// - Precos publicos unicos: mensal R$ 29,90, anual R$ 99,90 com selo
//   -72% e equivalente a R$ 8,33/mes, vitalicio R$ 149,90 em pagamento
//   unico, sem renovacao. Sem promo que transforme o plano.
// - Billing nativo congelado no real (lib/billing.ts retorna false,
//   usando Asaas): assinar abre o checkout Asaas, cartao ou PIX nos
//   tres planos, parcelas de 1 a 12 no anual e no vitalicio no cartao. Nenhum pagamento
//   real e testado aqui.
// - Teste de 3 dias nasce no servidor, tabela
//   assinatura_trials_estudos com RLS de leitura do dono e RPC
//   idempotente do onboarding Jornada Visual, regra 612. O cache
//   local vacatio:trial:v2 so espelha o servidor e fica de reserva.
// - Assinatura lida de assinaturas (Asaas), play_subscriptions e
//   apple_subscriptions. Recorrente Asaas ativo vem primeiro para a
//   opcao de cancelar nao ficar escondida por vitalicio ou loja.
//   Admin pela mesma lista do lib/adminEmails.ts, Premium Anual
//   concedido sem cobranca. Vitalicio gravado no perfil
//   (profiles.plano com vitalicio ou is_premium) tambem e reconhecido,
//   sem renovacao e sem cancelar.
// - Quem ja e Premium ve Minha Assinatura (PlanosAtivos), nao a lista
//   de planos, igual ao redirecionamento real.
// - Excluir conta chama a funcao real excluir-conta, com confirmacao.
// - Cancelar e confirmado pelo servidor na funcao
//   cancelar-assinatura. O cliente nao grava direto em
//   assinatura_cancelamentos nem em assinaturas. Compra de loja
//   antiga so cancela na loja.
import 'registro_erros.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'carregamento_honesto.dart';
import 'checkout_vacatio.dart';
import 'funil_assinatura_estudos.dart';
import 'conta_comum.dart';
import 'foto_pessoa_estudos.dart';
import 'package:file_picker/file_picker.dart';
export 'conta_comum.dart';
import 'horus.dart' show AbaHorus, TelaHorus;
import 'login.dart' show sairVacatio;
import 'motion_conta_estudos.dart';
import 'precos_planos_estudos.dart';
import 'velocidade_percebida_estudos.dart';
import 'push_boletins.dart' show CategoriaPushBoletins;
import 'versao_app.dart' show versaoComBuildVacatio;

export 'checkout_vacatio.dart';

// Tokens iguais aos do main.dart, repetidos aqui para este arquivo nao
// importar o main (que importa conta.dart e fecharia ciclo).
const corPrincipalConta = Color(0xFFE61942);
const corFundoConta = Color(0xFF181819);
const corCardConta = Color(0xFF2E3036);
const corMutedConta = Color(0xFF34373E);
const corMutedTextoConta = Color(0xFF9E9E9E);
const corBordaConta = Color(0xFF444852);
const corSuperficieAssinatura = Color(0xFF2E3036);
const corSuperficieAssinaturaSuave = Color(0xFF2E3036);
const corBordaAssinatura = Color(0xFF444852);
// Vermelho de acento da Assinatura: profundo e contido, só em selo,
// suporte, aba ativa e ícones. Nada de degradê nem fundo chamativo.
const corVermelhoAssinatura = Color(0xFFC9143A);
const corVermelhoAssinaturaClaro = Color(0xFFFF718D);
const corVermelhoAssinaturaSuave = Color(0xFF2B1118);
const corBordaVermelhaAssinatura = Color(0xFF5C1D2B);
const margemConta = 16.0;

enum OrigemAssinatura {
  play,
  apple,
  asaas,
  vitalicio,
  admin,
  perfil,
  trial,
  nenhuma,
}

extension OrigemAssinaturaRotulo on OrigemAssinatura {
  String get rotulo => switch (this) {
        OrigemAssinatura.play => 'Google Play',
        OrigemAssinatura.apple => 'App Store',
        OrigemAssinatura.asaas => 'Asaas',
        OrigemAssinatura.vitalicio => 'Premium vitalício',
        OrigemAssinatura.admin => 'Acesso administrativo',
        OrigemAssinatura.perfil => 'Conta Estudos Jurídicos',
        OrigemAssinatura.trial => 'Teste de 3 dias',
        OrigemAssinatura.nenhuma => 'Sem assinatura',
      };
}

class AssinaturaVacatio {
  const AssinaturaVacatio({
    required this.premium,
    this.plano,
    this.origem = OrigemAssinatura.nenhuma,
    this.status,
    this.expiraEm,
    this.iniciadoEm,
  });

  const AssinaturaVacatio.gratuita()
      : premium = false,
        plano = null,
        origem = OrigemAssinatura.nenhuma,
        status = null,
        expiraEm = null,
        iniciadoEm = null;

  final bool premium;
  final String? plano;
  final OrigemAssinatura origem;
  final String? status;
  final DateTime? expiraEm;
  final DateTime? iniciadoEm;

  bool get vitalicio => origem == OrigemAssinatura.vitalicio;
  bool get admin => origem == OrigemAssinatura.admin;
  bool get trial => origem == OrigemAssinatura.trial;

  bool get anual {
    final p = (plano ?? '').toLowerCase();
    return p.contains('anual') || p.contains('annual') || p.contains('year');
  }

  bool get mensal {
    final p = (plano ?? '').toLowerCase();
    return p.contains('mensal') || p.contains('monthly') || p.contains('month');
  }

  bool get recorrente => premium && (anual || mensal);

  /// Cancelar renovacao so existe onde ha cobranca recorrente provada.
  /// Admin, vitalicio, teste e Premium apenas marcado no perfil nao
  /// geram cobranca nova e nao devem fingir cancelamento no Asaas.
  bool get podeCancelarRenovacao {
    final s = (status ?? '').trim().toLowerCase();
    final jaCancelado = s == 'cancel_at_period_end' ||
        s == 'canceled' ||
        s == 'cancelled';
    return recorrente &&
        !jaCancelado &&
        (origem == OrigemAssinatura.asaas ||
            origem == OrigemAssinatura.play ||
            origem == OrigemAssinatura.apple);
  }

  /// Titulo e descricao iguais ao planoLabel do Perfil.tsx real.
  String get titulo {
    if (!premium) return 'Gratuito';
    if (vitalicio) return 'Premium Vitalício';
    if (admin) return 'Premium Anual';
    if (trial) return 'Premium (teste de 3 dias)';
    final p = (plano ?? '').toLowerCase();
    if (p.contains('anual') || p.contains('year')) return 'Premium Anual';
    if (p.contains('mensal') || p.contains('month')) return 'Premium Mensal';
    return 'Premium';
  }

  String get descricao {
    if (!premium) {
      return 'Acesso limitado, 3 usos/mês em recursos premium.';
    }
    if (vitalicio) return 'Acesso Premium sem renovação, para sempre.';
    if (admin) return 'Premium liberado para a conta administrativa.';
    if (trial) return 'Teste gratuito de 3 dias ativo nesta conta.';
    final p = (plano ?? '').toLowerCase();
    if (p.contains('anual') || p.contains('year')) {
      return 'Renovação anual via ${origem.rotulo}.';
    }
    if (p.contains('mensal') || p.contains('month')) {
      return 'Renovação mensal via ${origem.rotulo}.';
    }
    return 'Ativa via ${origem.rotulo}.';
  }

  String get tag {
    if (!premium) return 'FREE';
    if (vitalicio) return 'VITALÍCIO';
    if (trial) return 'TESTE';
    final p = (plano ?? '').toLowerCase();
    if (p.contains('anual') || p.contains('year') || admin) return 'ANUAL';
    if (p.contains('mensal') || p.contains('month')) return 'MENSAL';
    return 'PRO';
  }
}

class PerfilVacatio {
  const PerfilVacatio({
    required this.id,
    required this.email,
    this.nome = '',
    this.avatarUrl,
    this.telefone,
    this.provider = 'email',
    this.emailVerificado = false,
    this.criadoEm,
    this.ultimoAcesso,
    this.perfilTipos = const [],
    this.perfilContexto,
    this.categoriaPerfil,
    this.isPremiumPerfil = false,
    this.planoPerfil,
    this.planoInteresse,
  });

  final String id;
  final String email;
  final String nome;
  final String? avatarUrl;
  final String? telefone;
  final String provider;
  final bool emailVerificado;
  final DateTime? criadoEm;
  final DateTime? ultimoAcesso;
  final List<String> perfilTipos;
  final String? perfilContexto;
  final String? categoriaPerfil;
  final bool isPremiumPerfil;
  final String? planoPerfil;

  /// Plano escolhido na triagem, regra 684: a tela de planos
  /// abre nele, em vez de gravar e nunca ler.
  final String? planoInteresse;

  bool get admin => ehEmailAdminVacatio(email);

  String get nomeExibicao =>
      nome.trim().isNotEmpty ? nome.trim() : email.split('@').first;

  String get providerRotulo => switch (provider) {
        'google' => 'Conta Google',
        'apple' => 'Conta Apple',
        _ => 'E-mail e senha',
      };
}

/// Opcoes de atuacao iguais ao AtuacaoCard.tsx real.
class AtuacaoVacatio {
  const AtuacaoVacatio(this.id, this.rotulo, this.icone);
  final String id;
  final String rotulo;
  final IconData icone;
}

const atuacoesVacatio = <AtuacaoVacatio>[
  AtuacaoVacatio('faculdade', 'Estudante de Direito', Icons.school_outlined),
  AtuacaoVacatio('oab', 'Rumo à OAB', Icons.balance_outlined),
  AtuacaoVacatio(
    'concurso',
    'Concurseiro Jurídico',
    Icons.account_balance_outlined,
  ),
  AtuacaoVacatio('advogado', 'Advogado(a)', Icons.work_outline),
];

/// Ofertas publicas unicas: Mensal, Anual e Vitalicio. Anual em
/// 1 vez e recorrente, equivalente a R$ 8,33/mes, e parcelado no
/// cartao vale 1 ano sem renovacao automatica. Vitalicio e
/// pagamento unico, sem renovacao. Anual e vitalicio parcelam de
/// 1 a 12 no checkout, igual ao servidor.
class PlanoOfertaVacatio {
  const PlanoOfertaVacatio({
    required this.id,
    required this.nome,
    required this.preco,
    required this.sufixo,
    required this.subtitulo,
    required this.testeDias,
    required this.destaques,
    this.badge,
    this.productId = '',
    this.basePlanId = '',
    this.offerId,
  });

  final String id;
  final String nome;
  final String? preco;
  final String sufixo;
  final String subtitulo;

  /// Sem teste na oferta de plano. O teste de 3 dias e o trial local
  /// do PremiumGate, reconhecido na assinatura, nao no card.
  final int testeDias;
  final List<String> destaques;
  final String? badge;
  final String productId;
  final String basePlanId;
  final String? offerId;

  bool get temTeste => testeDias > 0;
}

const _destaquesPlano = <String>[
  'Acesso total ao Vade Mecum',
  'Acesso ao desktop',
  'Uso offline',
  'Horus 24h no WhatsApp',
];

const planosOfertaVacatio = <PlanoOfertaVacatio>[
  PlanoOfertaVacatio(
    id: 'mensal',
    nome: 'Mensal',
    preco: precoMensalTextoEstudos,
    sufixo: '/mês',
    subtitulo: 'Cobrado mensalmente',
    testeDias: 0,
    destaques: _destaquesPlano,
    productId: 'vade_mecum_mensal',
    basePlanId: 'mensal',
  ),
  PlanoOfertaVacatio(
    id: 'anual',
    nome: 'Anual',
    preco: precoAnualTextoEstudos,
    sufixo: '/ano',
    subtitulo:
        'Equivalente a $precoAnualEquivalenteMesTextoEstudos/mês, em até 12x no cartão',
    testeDias: 0,
    destaques: _destaquesPlano,
    badge: '-72%',
    productId: 'vade_mecum_anual',
    basePlanId: 'anual',
  ),
  PlanoOfertaVacatio(
    id: 'vitalicio',
    nome: 'Vitalício',
    preco: precoVitalicioTextoEstudos,
    sufixo: '',
    subtitulo: 'Pagamento único, sem renovação',
    testeDias: 0,
    destaques: _destaquesPlano,
    badge: 'SEM RENOVAÇÃO',
  ),
];

/// Beneficios iguais ao PRO_FEATURES do Assinatura.tsx real.
const beneficiosPremiumVacatio = <(IconData, String)>[
  (
    Icons.balance_outlined,
    'Vade Mecum completo, todas as leis em vigor, sempre atualizadas',
  ),
  (
    Icons.chat_bubble_outline,
    'Horus 24h no WhatsApp, assistente jurídico com todas as funções',
  ),
  (
    Icons.psychology_outlined,
    'IA jurídica ilimitada, tire dúvidas, gere peças e estude sem parar',
  ),
  (
    Icons.local_library_outlined,
    'Biblioteca profissional com +200 livros e ebooks jurídicos',
  ),
  (
    Icons.headphones_outlined,
    'Narração nativa, ouça leis inteiras com voz humana',
  ),
  (
    Icons.description_outlined,
    'Resumos automáticos por IA de leis, artigos e livros',
  ),
  (
    Icons.auto_awesome_outlined,
    'Funções do artigo, explicar, mapa mental, flashcards e mais',
  ),
  (
    Icons.monitor_outlined,
    'Acesso completo no Desktop, Web e App sincronizados',
  ),
  (
    Icons.shield_outlined,
    'Radar Legislativo em tempo real, nenhuma novidade escapa',
  ),
  (
    Icons.work_outline,
    'Uso profissional liberado, advogados, servidores e concurseiros',
  ),
  (
    Icons.bolt_outlined,
    'Sem anúncios, suporte prioritário e atualizações antecipadas',
  ),
];

/// FAQ igual ao Assinatura.tsx real. As respostas de cancelar e
/// pagamento seguem o checkout atual, Asaas, porque o billing da loja
/// esta congelado no real.
const faqPlanosVacatio = <(String, String)>[
  (
    'Para quem é Estudos Jurídicos?',
    'Estudos Jurídicos é feito para estudantes de Direito, concurseiros e advogados '
        'que precisam de agilidade no dia a dia jurídico. Consulte qualquer '
        'lei atualizada em segundos, tire dúvidas com IA jurídica 24h, gere '
        'resumos automáticos, ouça leis inteiras narradas, estude com '
        'flashcards e mapas mentais, acompanhe novidades legislativas em '
        'tempo real e leve toda a biblioteca no bolso, na faculdade, no '
        'trabalho, no fórum ou revisando para a próxima prova.',
  ),
  (
    'Posso cancelar quando quiser?',
    'Nos planos mensal e anual, sim. O cancelamento é feito direto na '
        'sua conta, sem burocracia, e você mantém o acesso Premium até '
        'o fim do período pago. O vitalício é pagamento único, sem '
        'renovação para cancelar.',
  ),
  (
    'O pagamento é seguro?',
    'O pagamento é processado pelo Asaas, por PIX ou cartão, com '
        'criptografia SSL. Os dados do cartão vão só para essa cobrança '
        'e não ficam salvos no aplicativo.',
  ),
  (
    'Funciona em vários dispositivos?',
    'Sim. Sua assinatura sincroniza no App, no Desktop e na Web, estude '
        'onde e quando quiser, do mesmo jeito.',
  ),
];

/// FAQ do PlanosAtivos.tsx real, para quem ja assina.
const faqMinhaAssinaturaVacatio = <(String, String)>[
  (
    'Como cancelo minha assinatura?',
    'Em Cancelar renovação, no cartão do plano ou na aba Pagamento, '
        'você cancela a qualquer momento. Nenhuma cobrança nova é gerada '
        'e você mantém acesso Premium até o fim do período pago.',
  ),
  (
    'Vou perder minhas anotações se cancelar?',
    'Não. Anotações, grifos e histórico ficam salvos permanentemente na '
        'sua conta.',
  ),
  (
    'Quando a próxima cobrança acontece?',
    'Na data de renovação exibida acima.',
  ),
];

String formatarDataConta(DateTime? data) {
  if (data == null) return 'Não informado';
  final d = data.toLocal();
  String dois(int v) => v.toString().padLeft(2, '0');
  return '${dois(d.day)}/${dois(d.month)}/${d.year}';
}

String formatarDataHoraConta(DateTime? data) {
  if (data == null) return 'Não informado';
  final d = data.toLocal();
  String dois(int v) => v.toString().padLeft(2, '0');
  return '${formatarDataConta(d)} às ${dois(d.hour)}:${dois(d.minute)}';
}

/// Linha do historico igual ao MinhaAssinaturaView real.
class HistoricoAssinaturaVacatio {
  const HistoricoAssinaturaVacatio({
    required this.plano,
    this.status,
    this.expiraEm,
    this.criadoEm,
  });

  final String? plano;
  final String? status;
  final DateTime? expiraEm;
  final DateTime? criadoEm;

  String get titulo {
    final p = (plano ?? '').toLowerCase();
    if (p.contains('anual') || p.contains('year')) return 'Premium Anual';
    if (p.contains('mensal') || p.contains('month')) return 'Premium Mensal';
    if (p.contains('vital')) return 'Premium Vitalício';
    return plano == null ? 'Premium' : 'Premium ($plano)';
  }

  String get statusRotulo => switch (status) {
        'SUBSCRIPTION_STATE_ACTIVE' || 'active' || 'ACTIVE' => 'Ativa',
        'SUBSCRIPTION_STATE_IN_GRACE_PERIOD' || 'in_grace' => 'Em graça',
        'SUBSCRIPTION_STATE_ON_HOLD' => 'Em espera',
        'SUBSCRIPTION_STATE_PAUSED' => 'Pausada',
        'SUBSCRIPTION_STATE_CANCELED' || 'canceled' => 'Cancelada',
        'SUBSCRIPTION_STATE_EXPIRED' => 'Expirada',
        'SUBSCRIPTION_STATE_PENDING' => 'Pendente',
        _ => status ?? 'Não informado',
      };

  bool get ativa =>
      status == 'SUBSCRIPTION_STATE_ACTIVE' ||
      status == 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD' ||
      status == 'active' ||
      status == 'ACTIVE';
}

/// Contagens da jornada iguais ao CancelarAssinaturaSheet real.
class EstatisticasCancelamentoVacatio {
  const EstatisticasCancelamentoVacatio({
    this.diasAtivo = 0,
    this.artigosLidos = 0,
    this.funcoesUsadas = 0,
    this.anotacoes = 0,
    this.grifos = 0,
    this.favoritos = 0,
  });

  final int diasAtivo;
  final int artigosLidos;
  final int funcoesUsadas;
  final int anotacoes;
  final int grifos;
  final int favoritos;

}

/// Porta de dados da conta. A implementacao real e o SupabaseContaGateway.
/// Testes e a integracao podem injetar outra implementacao.
abstract class ContaGateway {
  Future<PerfilVacatio?> perfil();
  Future<AssinaturaVacatio> assinatura(PerfilVacatio? perfil);
  Future<void> salvarNome(String nome);
  Future<String> salvarFoto(List<int> bytes, String extensao) async =>
      throw StateError('Troca de foto indisponivel.');
  Future<void> salvarAtuacao(List<String> perfilTipos);
  Future<void> sair();
  Future<void> excluirConta();
  Future<void> cancelarAssinatura(AssinaturaVacatio assinatura);

  /// Historico de assinaturas de loja, igual ao MinhaAssinaturaView.
  Future<List<HistoricoAssinaturaVacatio>> historicoAssinatura() async =>
      const [];

  /// Contagens da jornada para a folha de cancelamento.
  Future<EstatisticasCancelamentoVacatio> estatisticasCancelamento(
    AssinaturaVacatio assinatura,
    PerfilVacatio? perfil,
  ) async =>
      const EstatisticasCancelamentoVacatio();
}

class SupabaseContaGateway implements ContaGateway {
  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  User? get _usuario => _db?.auth.currentUser;

  // Cache curto compartilhado entre telas. Cada tela cria um gateway
  // novo, entao cache de instancia nao evitaria reler perfil e as
  // tres fontes de assinatura. Falha de rede nao entra no cache:
  // perfil sem linha do banco e assinatura gratuita nao sao guardados.
  static const _validadeCacheConta = Duration(seconds: 45);
  static String? _cacheUsuarioId;
  static PerfilVacatio? _perfilCache;
  static DateTime? _perfilCacheEm;
  static Future<PerfilVacatio?>? _perfilEmVoo;
  static String? _perfilEmVooUsuarioId;
  static AssinaturaVacatio? _assinaturaCache;
  static DateTime? _assinaturaCacheEm;
  static Future<AssinaturaVacatio>? _assinaturaEmVoo;
  static String? _assinaturaEmVooChave;

  static void _limparCacheConta() {
    _cacheUsuarioId = null;
    _perfilCache = null;
    _perfilCacheEm = null;
    _perfilEmVoo = null;
    _perfilEmVooUsuarioId = null;
    _assinaturaCache = null;
    _assinaturaCacheEm = null;
    _assinaturaEmVoo = null;
    _assinaturaEmVooChave = null;
  }

  static void _garantirUsuarioCache(String usuarioId) {
    if (_cacheUsuarioId == usuarioId) return;
    _limparCacheConta();
    _cacheUsuarioId = usuarioId;
  }

  static bool _cacheFresco(DateTime? em) =>
      em != null && DateTime.now().difference(em) < _validadeCacheConta;

  @override
  Future<PerfilVacatio?> perfil() {
    final u = _usuario;
    if (_db == null || u == null) return Future.value(null);
    _garantirUsuarioCache(u.id);
    if (_perfilCache != null && _cacheFresco(_perfilCacheEm)) {
      return Future.value(_perfilCache);
    }
    final emVoo = _perfilEmVoo;
    if (emVoo != null && _perfilEmVooUsuarioId == u.id) return emVoo;
    final futuro = () async {
      final (perfil, confiavel) = await _perfilRede();
      if (confiavel && perfil != null && _cacheUsuarioId == u.id) {
        _perfilCache = perfil;
        _perfilCacheEm = DateTime.now();
      }
      return perfil;
    }();
    _perfilEmVoo = futuro;
    _perfilEmVooUsuarioId = u.id;
    futuro.whenComplete(() {
      if (identical(_perfilEmVoo, futuro)) {
        _perfilEmVoo = null;
        _perfilEmVooUsuarioId = null;
      }
    }).ignore();
    return futuro;
  }

  Future<(PerfilVacatio?, bool)> _perfilRede() async {
    final db = _db;
    final u = _usuario;
    if (db == null || u == null) return (null, false);
    Map<String, dynamic>? dados;
    // O casamento e pelo id da sessao. Coluna ausente no Supabase
    // Estudos nao pode derrubar perfil, Premium nem assinatura:
    // tenta do completo ao minimo e, se tudo falhar, usa a sessao.
    for (final colunas in const [
      'display_name, nome, email, categoria_perfil, is_premium, '
          'plano, perfil_tipos, perfil_contexto, avatar_url, plano_interesse',
      'display_name, nome, email, categoria_perfil, is_premium, plano',
      'email, is_premium, plano',
      'is_premium, plano',
      'is_premium',
      'plano',
      'email',
    ]) {
      try {
        dados = await db
            .from('profiles')
            .select(colunas)
            .eq('id', u.id)
            .maybeSingle();
        break;
      } catch (_) {
        dados = null;
      }
    }
    final meta = u.userMetadata ?? const {};
    String texto(Object? v) => v?.toString().trim() ?? '';
    final nome = texto(dados?['display_name']).isNotEmpty
        ? texto(dados?['display_name'])
        : texto(dados?['nome']).isNotEmpty
            ? texto(dados?['nome'])
            : texto(meta['display_name']).isNotEmpty
                ? texto(meta['display_name'])
                : texto(meta['full_name']);
    final avatar = texto(dados?['avatar_url']).isNotEmpty
        ? texto(dados?['avatar_url'])
        : texto(meta['avatar_url']).isNotEmpty
            ? texto(meta['avatar_url'])
            : texto(meta['picture']);
    final tiposBrutos = dados?['perfil_tipos'];
    return (
      PerfilVacatio(
      id: u.id,
      email: u.email ?? texto(dados?['email']),
      nome: nome,
      avatarUrl: avatar.isEmpty ? null : avatar,
      telefone: (u.phone?.isNotEmpty ?? false)
          ? u.phone
          : (texto(meta['phone']).isEmpty ? null : texto(meta['phone'])),
      provider: u.appMetadata['provider']?.toString() ?? 'email',
      emailVerificado: u.emailConfirmedAt != null,
      criadoEm: DateTime.tryParse(u.createdAt),
      ultimoAcesso:
          u.lastSignInAt == null ? null : DateTime.tryParse(u.lastSignInAt!),
      perfilTipos: tiposBrutos is List
          ? tiposBrutos.map((e) => e.toString()).toList()
          : const [],
      perfilContexto: texto(dados?['perfil_contexto']).isEmpty
          ? null
          : texto(dados?['perfil_contexto']),
      categoriaPerfil: texto(dados?['categoria_perfil']).isEmpty
          ? null
          : texto(dados?['categoria_perfil']),
      isPremiumPerfil: valorPremiumVacatio(dados?['is_premium']),
      planoPerfil:
          texto(dados?['plano']).isEmpty ? null : texto(dados?['plano']),
      planoInteresse: texto(dados?['plano_interesse']).isEmpty
          ? null
          : texto(dados?['plano_interesse']),
      ),
      dados != null,
    );
  }

  @override
  Future<AssinaturaVacatio> assinatura(PerfilVacatio? perfil) {
    final u = _usuario;
    if (_db == null || u == null) {
      return Future.value(const AssinaturaVacatio.gratuita());
    }
    _garantirUsuarioCache(u.id);
    final chave =
        '${u.id}|${perfil?.email ?? ''}|${perfil?.planoPerfil ?? ''}|${perfil?.isPremiumPerfil ?? false}';
    if (_assinaturaCache != null &&
        _assinaturaEmVooChave == chave &&
        _cacheFresco(_assinaturaCacheEm)) {
      return Future.value(_assinaturaCache);
    }
    final emVoo = _assinaturaEmVoo;
    if (emVoo != null && _assinaturaEmVooChave == chave) return emVoo;
    final futuro = () async {
      final assinatura = await _assinaturaRede(perfil);
      // Gratuita pode ser falha de rede nas fontes. Nao guardar,
      // para a proxima tela tentar de novo e nao travar em FREE.
      if (assinatura.premium && _cacheUsuarioId == u.id) {
        _assinaturaCache = assinatura;
        _assinaturaCacheEm = DateTime.now();
        _assinaturaEmVooChave = chave;
      }
      return assinatura;
    }();
    _assinaturaEmVoo = futuro;
    _assinaturaEmVooChave = chave;
    futuro.whenComplete(() {
      if (identical(_assinaturaEmVoo, futuro)) _assinaturaEmVoo = null;
    }).ignore();
    return futuro;
  }

  Future<AssinaturaVacatio> _assinaturaRede(PerfilVacatio? perfil) async {
    final db = _db;
    final u = _usuario;
    if (db == null || u == null) return const AssinaturaVacatio.gratuita();

    // Admin autenticado: mesmo atalho do useSubscription.ts real,
    // Premium Anual incondicional. Conta importada pode nao ter
    // emailConfirmedAt, e isso nao pode virar FREE para o admin.
    if (ehEmailAdminVacatio(u.email) || ehEmailAdminVacatio(perfil?.email)) {
      final agora = DateTime.now();
      return AssinaturaVacatio(
        premium: true,
        plano: 'anual',
        origem: OrigemAssinatura.admin,
        status: 'SUBSCRIPTION_STATE_ACTIVE',
        iniciadoEm: agora,
        expiraEm: DateTime(agora.year + 1, agora.month, agora.day),
      );
    }

    // Vitalicio gravado no perfil nao renova nem expira, mas nao pode
    // esconder um recorrente Asaas ativo que ainda cobra. Ele entra
    // depois dessa conferencia, antes das lojas.
    final planoPerfil = (perfil?.planoPerfil ?? '').toLowerCase();
    final vitalicioPerfil = planoPerfil.contains('vital');
    AssinaturaVacatio montarVitalicioPerfil() => AssinaturaVacatio(
          premium: true,
          plano: perfil?.planoPerfil,
          origem: OrigemAssinatura.vitalicio,
          status: 'active',
        );

    final agora = DateTime.now().toUtc().toIso8601String();
    Future<Map<String, dynamic>?> buscar(
      String tabela,
      String colunas,
      List<String> statusAtivos,
    ) async {
      try {
        final linhas = await db
            .from(tabela)
            .select(colunas)
            .eq('user_id', u.id)
            .inFilter('status', statusAtivos)
            .or('expires_at.is.null,expires_at.gt.$agora')
            .order('expires_at', ascending: false)
            .limit(1);
        return linhas.isEmpty ? null : linhas.first;
      } catch (_) {
        return null;
      }
    }

    AssinaturaVacatio montar(
      Map<String, dynamic> linha,
      String campoPlano,
      OrigemAssinatura origem,
    ) =>
        AssinaturaVacatio(
          premium: true,
          plano: linha[campoPlano]?.toString(),
          origem: origem,
          status: linha['status']?.toString(),
          expiraEm: linha['expires_at'] == null
              ? null
              : DateTime.tryParse(linha['expires_at'].toString()),
          iniciadoEm: linha['start_time'] == null
              ? null
              : DateTime.tryParse(linha['start_time'].toString()),
        );

    // Asaas primeiro, com varias linhas: um recorrente ativo que ainda
    // pode cancelar vence vitalicio de perfil e loja, para a opcao de
    // cancelar nao ficar escondida enquanto a cobranca continua.
    // Webhook grava ACTIVE, checkout antigo grava active e importacao
    // pode guardar o status do pagamento Asaas. cancel_at_period_end
    // mantem o acesso pago ate expires_at, sem novo cancelamento.
    List<Map<String, dynamic>> linhasAsaas = const [];
    try {
      linhasAsaas = await db
          .from('assinaturas')
          .select('plano, status, expires_at')
          .eq('user_id', u.id)
          .inFilter('status', const [
            'cancel_at_period_end',
            'ACTIVE',
            'active',
            'Active',
            'CONFIRMED',
            'confirmed',
            'RECEIVED',
            'received',
            'PAID',
            'paid',
            'TRIALING',
            'trialing',
          ])
          .or('expires_at.is.null,expires_at.gt.$agora')
          .order('expires_at', ascending: false)
          .limit(10);
    } catch (_) {
      linhasAsaas = const [];
    }
    bool planoRecorrente(String plano) =>
        !plano.contains('vital') &&
        (plano.contains('mensal') ||
            plano.contains('monthly') ||
            plano.contains('month') ||
            plano.contains('anual') ||
            plano.contains('annual') ||
            plano.contains('year'));
    for (final linha in linhasAsaas) {
      final plano = (linha['plano']?.toString() ?? '').toLowerCase();
      final status = (linha['status']?.toString() ?? '').toLowerCase();
      if (planoRecorrente(plano) && status != 'cancel_at_period_end') {
        return montar(linha, 'plano', OrigemAssinatura.asaas);
      }
    }
    if (vitalicioPerfil) return montarVitalicioPerfil();

    final fontes = await Future.wait([
      buscar(
        'play_subscriptions',
        'product_id, status, expires_at',
        const [
          'SUBSCRIPTION_STATE_ACTIVE',
          'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'
        ],
      ),
      buscar(
        'apple_subscriptions',
        'product_id, status, expires_at, start_time',
        const ['active', 'in_grace'],
      ),
    ]);
    final play = fontes[0];
    if (play != null) return montar(play, 'product_id', OrigemAssinatura.play);
    final apple = fontes[1];
    if (apple != null) {
      return montar(apple, 'product_id', OrigemAssinatura.apple);
    }
    // Sem recorrente cancelavel e sem loja: vitalicio Asaas continua
    // vitalicio, e qualquer outra linha Asaas valida segue valendo.
    for (final linha in linhasAsaas) {
      final plano = (linha['plano']?.toString() ?? '').toLowerCase();
      if (plano.contains('vital')) {
        return AssinaturaVacatio(
          premium: true,
          plano: linha['plano']?.toString(),
          origem: OrigemAssinatura.vitalicio,
          status: linha['status']?.toString(),
        );
      }
    }
    if (linhasAsaas.isNotEmpty) {
      return montar(linhasAsaas.first, 'plano', OrigemAssinatura.asaas);
    }

    // Premium marcado direto no perfil, por is_premium ou pelo plano
    // anual, mensal ou vitalicio, sem linha de assinatura: reconhece
    // sem inventar origem de loja.
    if ((perfil?.isPremiumPerfil ?? false) ||
        planoPerfilPremiumVacatio(perfil?.planoPerfil)) {
      return AssinaturaVacatio(
        premium: true,
        plano: perfil?.planoPerfil,
        origem: OrigemAssinatura.perfil,
        status: 'active',
      );
    }

    // Teste de 3 dias do servidor primeiro, cache local de reserva.
    final trialServidor = await _trialServidor(u.id);
    if (trialServidor != null) return trialServidor;
    final trial = await _trialLocal(u.id);
    if (trial != null) return trial;
    return const AssinaturaVacatio.gratuita();
  }

  Future<AssinaturaVacatio?> _trialServidor(String userId) async {
    final db = _db;
    if (db == null) return null;
    try {
      final linha = await db
          .from('assinatura_trials_estudos')
          .select('plano_codigo, status, iniciado_em, expira_em')
          .eq('user_id', userId)
          .maybeSingle()
          .timeout(const Duration(seconds: 3));
      if (linha == null) return null;
      final status = (linha['status']?.toString() ?? '').toLowerCase();
      final expira = DateTime.tryParse(linha['expira_em']?.toString() ?? '');
      if (status != 'ativo' || expira == null || !expira.isAfter(DateTime.now())) {
        return null;
      }
      final iniciadoEm =
          DateTime.tryParse(linha['iniciado_em']?.toString() ?? '');
      registrarEventoFunilAssinaturaSemEsperarEstudos(
        eventoIniciouTesteEstudos,
        plano: 'trial_3_dias',
        ocorridoEm: iniciadoEm,
      );
      return AssinaturaVacatio(
        premium: true,
        plano: linha['plano_codigo']?.toString() ?? 'trial_3_dias',
        origem: OrigemAssinatura.trial,
        status: 'active',
        iniciadoEm: iniciadoEm,
        expiraEm: expira,
      );
    } catch (_) {
      // Tabela ausente ou rede fora nao derruba a assinatura.
      return null;
    }
  }

  Future<AssinaturaVacatio?> _trialLocal(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // So a chave da propria conta: trial de outra conta no mesmo
      // aparelho nao vira Premium desta.
      for (final chave in ['vacatio:trial:v2:$userId']) {
        final bruto = prefs.getString(chave);
        if (bruto == null) continue;
        final dados = jsonDecode(bruto);
        if (dados is! Map) continue;
        final expira = DateTime.tryParse(dados['expiresAt']?.toString() ?? '');
        if (expira == null || !expira.isAfter(DateTime.now())) continue;
        final iniciadoEm =
            DateTime.tryParse(dados['startedAt']?.toString() ?? '');
        registrarEventoFunilAssinaturaSemEsperarEstudos(
          eventoIniciouTesteEstudos,
          plano: 'trial_3_dias',
          ocorridoEm: iniciadoEm,
        );
        return AssinaturaVacatio(
          premium: true,
          plano: 'trial_3_dias',
          origem: OrigemAssinatura.trial,
          status: 'active',
          iniciadoEm: iniciadoEm,
          expiraEm: expira,
        );
      }
    } catch (_) {
      // Trial ilegivel nao derruba a leitura da assinatura.
    }
    return null;
  }

  @override
  Future<List<HistoricoAssinaturaVacatio>> historicoAssinatura() async {
    final db = _db;
    final u = _usuario;
    if (db == null || u == null) return const [];
    Future<List<HistoricoAssinaturaVacatio>> buscar(String tabela) async {
      try {
        final linhas = await db
            .from(tabela)
            .select('product_id, status, expires_at, created_at')
            .eq('user_id', u.id)
            .order('expires_at', ascending: false);
        return linhas
            .map(
              (linha) => HistoricoAssinaturaVacatio(
                plano: linha['product_id']?.toString(),
                status: linha['status']?.toString(),
                expiraEm: linha['expires_at'] == null
                    ? null
                    : DateTime.tryParse(linha['expires_at'].toString()),
                criadoEm: linha['created_at'] == null
                    ? null
                    : DateTime.tryParse(linha['created_at'].toString()),
              ),
            )
            .toList();
      } catch (_) {
        return const [];
      }
    }

    final listas = await Future.wait([
      buscar('play_subscriptions'),
      buscar('apple_subscriptions'),
    ]);
    final todas = [...listas[0], ...listas[1]];
    todas.sort(
      (a, b) => (b.expiraEm ?? DateTime(1970)).compareTo(
        a.expiraEm ?? DateTime(1970),
      ),
    );
    return todas;
  }

  @override
  Future<EstatisticasCancelamentoVacatio> estatisticasCancelamento(
    AssinaturaVacatio assinatura,
    PerfilVacatio? perfil,
  ) async {
    final db = _db;
    final u = _usuario;
    final referencia = assinatura.iniciadoEm ?? perfil?.criadoEm;
    final dias =
        referencia == null ? 1 : DateTime.now().difference(referencia).inDays;
    if (db == null || u == null) {
      return EstatisticasCancelamentoVacatio(diasAtivo: dias < 1 ? 1 : dias);
    }
    Future<int> contar(String tabela) async {
      try {
        // user_activity_log nao tem id, chave e user_id.
        final resposta = await db
            .from(tabela)
            .select('user_id')
            .eq('user_id', u.id)
            .count(CountOption.exact);
        return resposta.count;
      } catch (_) {
        return 0;
      }
    }

    final contagens = await Future.wait([
      contar('artigos_visualizacoes'),
      contar('user_activity_log'),
      contar('artigos_anotacoes'),
      contar('artigos_grifos'),
      contar('artigos_favoritos'),
    ]);
    return EstatisticasCancelamentoVacatio(
      diasAtivo: dias < 1 ? 1 : dias,
      artigosLidos: contagens[0],
      funcoesUsadas: contagens[1],
      anotacoes: contagens[2],
      grifos: contagens[3],
      favoritos: contagens[4],
    );
  }

  @override
  Future<void> salvarNome(String nome) async {
    final db = _db;
    final u = _usuario;
    if (db == null || u == null) throw StateError('Entre na conta primeiro.');
    if (nome.trim().isEmpty) throw StateError('Informe seu nome.');
    await db.auth.updateUser(
      UserAttributes(data: {'display_name': nome.trim()}),
    );
    await db
        .from('profiles')
        .update({'display_name': nome.trim()}).eq('id', u.id);
    _limparCacheConta();
  }

  @override
  Future<String> salvarFoto(List<int> bytes, String extensao) async {
    final db = _db;
    final u = _usuario;
    if (db == null || u == null) throw StateError('Entre na conta primeiro.');
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw StateError('Escolha uma imagem de ate 5 MB.');
    }
    final ext = extensao.toLowerCase().replaceAll('.', '');
    final tipo = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final caminho = '${u.id}/foto-${DateTime.now().millisecondsSinceEpoch}.$ext';
    await db.storage.from('avatars').uploadBinary(
          caminho,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(contentType: tipo, upsert: true),
        );
    final url = db.storage.from('avatars').getPublicUrl(caminho);
    await db.from('profiles').update({'avatar_url': url}).eq('id', u.id);
    await db.auth.updateUser(UserAttributes(data: {'avatar_url': url}));
    _limparCacheConta();
    return url;
  }

  @override
  Future<void> salvarAtuacao(List<String> perfilTipos) async {
    final db = _db;
    final u = _usuario;
    if (db == null || u == null) throw StateError('Entre na conta primeiro.');
    final contexto = atuacoesVacatio
        .where((a) => perfilTipos.contains(a.id))
        .map((a) => a.rotulo)
        .join(' + ');
    await db
        .from('profiles')
        .update({'perfil_tipos': perfilTipos, 'perfil_contexto': contexto}).eq(
            'id', u.id);
    _limparCacheConta();
  }

  @override
  Future<void> sair() async {
    // Mesma saida do login: limpa Google nativo e sessao do Supabase,
    // para a proxima entrada mostrar o seletor de conta.
    _limparCacheConta();
    await sairVacatio();
    _limparCacheConta();
  }

  @override
  Future<void> excluirConta() async {
    final db = _db;
    if (db == null || _usuario == null) {
      throw StateError('Entre na conta primeiro.');
    }
    // Funcao real do Vacatio, a mesma do ExcluirContaButton.tsx, com o
    // token da sessao no cabecalho igual ao real.
    final token = db.auth.currentSession?.accessToken;
    final resposta = await db.functions.invoke(
      'excluir-conta',
      headers: token == null ? null : {'Authorization': 'Bearer $token'},
    );
    if (resposta.status >= 400) {
      throw StateError('A exclusão não foi concluída pelo servidor.');
    }
    _limparCacheConta();
    await db.auth.signOut();
    _limparCacheConta();
  }

  @override
  Future<void> cancelarAssinatura(AssinaturaVacatio assinatura) async {
    final db = _db;
    final u = _usuario;
    if (db == null || u == null) throw StateError('Entre na conta primeiro.');
    if (!assinatura.podeCancelarRenovacao ||
        assinatura.origem != OrigemAssinatura.asaas) {
      throw StateError('Este acesso não tem cobrança recorrente para cancelar.');
    }

    // Cancelar so no banco local nao encerra a recorrencia no Asaas e
    // pode gerar cobranca nova. A chave do Asaas fica no servidor: a
    // funcao autenticada localiza a assinatura da propria conta, remove
    // a recorrencia no Asaas e so entao confirma o cancelamento aqui.
    final FunctionResponse resposta;
    try {
      resposta = await db.functions.invoke(
        'cancelar-assinatura',
        body: {
          'action': 'cancelar-renovacao',
          'plano': assinatura.plano,
          'email': normalizarEmailVacatio(u.email),
        },
      );
    } on FunctionException catch (_) {
      throw StateError(
        'O cancelamento ainda não foi confirmado pelo servidor. '
        'Nenhuma alteração foi feita. Fale com o suporte.',
      );
    }
    final dados = resposta.data;
    final confirmado = resposta.status < 400 &&
        dados is Map &&
        (dados['success'] == true ||
            dados['canceled'] == true ||
            dados['cancelled'] == true ||
            dados['status'] == 'canceled' ||
            dados['status'] == 'cancelled' ||
            dados['status'] == 'cancel_at_period_end');
    if (!confirmado) {
      throw StateError(
        'O cancelamento ainda não foi confirmado pelo servidor. '
        'Nenhuma alteração foi feita. Fale com o suporte.',
      );
    }

    // Servidor confirmou e e o dono da gravacao: o cliente nao escreve
    // direto em assinatura_cancelamentos nem em assinaturas.
    _limparCacheConta();
  }
}

/// Cabecalho de area no padrao do app: painel vermelho grudado no topo,
/// icone acima e na frente do titulo, sem cabecalho acima dele.
class CabecalhoAreaVacatio extends StatelessWidget {
  const CabecalhoAreaVacatio({
    super.key,
    required this.titulo,
    required this.icone,
    this.subtitulo,
    this.cor = corPrincipalConta,
    this.aoVoltar,
  });

  final String titulo;
  final IconData icone;
  final String? subtitulo;
  final Color cor;
  final VoidCallback? aoVoltar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(cor, Colors.black, 0.35)!,
            cor,
            Color.lerp(cor, Colors.black, 0.45)!,
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(margemConta, 10, margemConta, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (aoVoltar != null || Navigator.canPop(context))
                Align(
                  alignment: Alignment.centerLeft,
                  child: BotaoVoltarEstudos(onPressed: aoVoltar ?? () => Navigator.pop(context)),
                ),
              const SizedBox(height: 6),
              Icon(icone, color: Colors.white, size: 30),
              const SizedBox(height: 8),
              Text(
                titulo,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              if (subtitulo != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitulo!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xE6FFFFFF),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class CartaoVacatio extends StatelessWidget {
  const CartaoVacatio({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: corCardConta,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: corBordaConta),
        ),
        // Material transparente por dentro do DecoratedBox: sem ele,
        // ListTile/ExpansionTile do cartao pintam fundo e splash no
        // Material de fora e somem atras do fundo do cartao.
        child: Material(type: MaterialType.transparency, child: child),
      );
}

Future<bool> confirmarVacatio(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String confirmar,
  bool destrutivo = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: corCardConta,
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Voltar'),
        ),
        FilledButton(
          style: destrutivo
              ? FilledButton.styleFrom(
                  backgroundColor: corPrincipalConta,
                  minimumSize: const Size(0, 44),
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmar),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void avisoVacatio(BuildContext context, String mensagem) {
  // Reel 20 animacoes regra 507: aviso empilhado flutuante escuro
  // arredondado, um por vez, tile Foto salva da capa conferida.
  final mensageiro = ScaffoldMessenger.of(context);
  mensageiro.hideCurrentSnackBar();
  mensageiro.showSnackBar(
    SnackBar(
      key: const Key('aviso-empilhado-estudos'),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF23242A),
      elevation: 10,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF444852)),
      ),
      content: Row(children: [
        const Icon(Icons.check_circle_outline,
            size: 19, color: Color(0xFF22C55E)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(mensagem,
              style: const TextStyle(color: Colors.white, fontSize: 14)),
        ),
      ]),
    ),
  );
}

/// Tela Meu Perfil igual ao Perfil.tsx real: hero centrado com foto,
/// coroa Premium e nome editavel, card do plano, atuacao em grade,
/// informacoes, sair e excluir.
class TelaPerfilVacatio extends StatefulWidget {
  const TelaPerfilVacatio({
    super.key,
    this.gateway,
    this.onAbrirPlanos,
    this.onEntrar,
    this.onSair,
  });

  final ContaGateway? gateway;

  /// Integracao pode trocar a navegacao. Sem callback, abre a
  /// TelaPlanosVacatio deste arquivo.
  final VoidCallback? onAbrirPlanos;
  final VoidCallback? onEntrar;
  final VoidCallback? onSair;

  @override
  State<TelaPerfilVacatio> createState() => _TelaPerfilVacatioState();
}

class _TelaPerfilVacatioState extends State<TelaPerfilVacatio> {
  late final ContaGateway _gateway = widget.gateway ?? SupabaseContaGateway();
  final _nome = TextEditingController();
  PerfilVacatio? _perfil;
  AssinaturaVacatio? _assinatura;
  List<String> _atuacao = const [];
  bool _carregando = true;
  bool _salvandoNome = false;
  bool _salvandoAtuacao = false;
  bool _editandoNome = false;
  bool _saindo = false;
  bool _excluindo = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final (perfil, assinatura) = await (() async {
        final perfil = await _gateway.perfil();
        return (perfil, await _gateway.assinatura(perfil));
      })().comPrazoHonesto();
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _assinatura = assinatura;
        _atuacao = List.of(perfil?.perfilTipos ?? const []);
        _nome.text = perfil?.nomeExibicao ?? '';
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não consegui ler o perfil agora. Confira a conexão.';
      });
    }
  }

  Future<void> _salvarNome() async {
    if (_salvandoNome) return;
    if (_nome.text.trim().isEmpty) {
      avisoVacatio(context, 'Informe seu nome.');
      return;
    }
    setState(() => _salvandoNome = true);
    try {
      await _gateway.salvarNome(_nome.text);
      if (!mounted) return;
      setState(() => _editandoNome = false);
      avisoVacatio(context, 'Nome atualizado!');
      _carregar();
    } catch (_) {
      if (mounted) avisoVacatio(context, 'Erro ao atualizar nome');
    } finally {
      if (mounted) setState(() => _salvandoNome = false);
    }
  }

  Future<void> _alternarAtuacao(String id) async {
    // Um salvamento por vez: toque rapido nao sobrescreve fora de ordem.
    if (_salvandoAtuacao) return;
    final anterior = _atuacao;
    final nova = List<String>.of(_atuacao);
    if (nova.contains(id)) {
      nova.remove(id);
    } else {
      nova.add(id);
    }
    setState(() {
      _atuacao = nova;
      _salvandoAtuacao = true;
    });
    try {
      await _gateway.salvarAtuacao(nova);
    } catch (_) {
      if (mounted) {
        setState(() => _atuacao = anterior);
        avisoVacatio(context, 'Atuação não salvou. Tente de novo.');
      }
    } finally {
      if (mounted) setState(() => _salvandoAtuacao = false);
    }
  }

  Future<void> _sair() async {
    if (_saindo) return;
    setState(() => _saindo = true);
    try {
      await _gateway.sair();
      if (!mounted) return;
      if (widget.onSair != null) {
        widget.onSair!();
      } else {
        avisoVacatio(context, 'Sessão encerrada neste aparelho.');
        _carregar();
      }
    } catch (_) {
      if (mounted) avisoVacatio(context, 'Não consegui sair. Tente de novo.');
    } finally {
      if (mounted) setState(() => _saindo = false);
    }
  }

  Future<void> _excluir() async {
    if (_excluindo) return;
    final ok = await confirmarVacatio(
      context,
      titulo: 'Excluir conta permanentemente?',
      mensagem: 'Esta ação não pode ser desfeita. Todos os seus dados, '
          'anotações e progresso serão removidos permanentemente.',
      confirmar: 'Sim, excluir minha conta',
      destrutivo: true,
    );
    if (!ok || !mounted) return;
    setState(() => _excluindo = true);
    try {
      await _gateway.excluirConta();
      if (!mounted) return;
      avisoVacatio(context, 'Conta excluída');
      if (widget.onSair != null) {
        widget.onSair!();
      } else {
        _carregar();
      }
    } catch (_) {
      if (mounted) avisoVacatio(context, 'Erro ao excluir conta');
    } finally {
      if (mounted) setState(() => _excluindo = false);
    }
  }

  void _abrirPlanos() {
    if (widget.onAbrirPlanos != null) {
      widget.onAbrirPlanos!();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TelaPlanosVacatio(gateway: _gateway)),
    ).then((_) => _carregar());
  }

  Future<void> _trocarFoto() async {
    try {
      final arquivo = await FilePicker.pickFile(type: FileType.image);
      if (arquivo == null) return;
      final bytes = await arquivo.readAsBytes();
      final ext = arquivo.name.contains('.')
          ? arquivo.name.split('.').last
          : 'jpg';
      await _gateway.salvarFoto(bytes, ext);
      if (!mounted) return;
      avisoVacatio(context, 'Foto atualizada');
      await _carregar();
    } catch (_) {
      if (mounted) avisoVacatio(context, 'Nao foi possivel trocar a foto');
    }
  }

  String get _iniciais {
    final partes = (_perfil?.nomeExibicao ?? '')
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2);
    return partes.map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final perfil = _perfil;
    final assinatura = _assinatura;
    final premium = assinatura?.premium ?? false;
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Meu Perfil',
            icone: Icons.person_outline,
          ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CircularProgressIndicator(color: corPrincipalConta),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      margemConta,
                      8,
                      margemConta,
                      32,
                    ),
                    children: [
                      if (_erro != null) ...[
                        Text(_erro!),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _carregar,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tentar de novo'),
                        ),
                      ] else if (perfil == null) ...[
                        const CartaoVacatio(
                          child: Text(
                            'Entre com a sua conta para ver perfil e '
                            'assinatura da mesma conta de Estudos Jurídicos.',
                          ),
                        ),
                        if (widget.onEntrar != null) ...[
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: widget.onEntrar,
                            child: const Text('Entrar na conta'),
                          ),
                        ],
                      ] else ...[
                        // PerfilHero real: foto centrada, coroa, nome
                        // editavel, contexto e conectado via.
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            children: [
                              GestureDetector(
                                onTap: _trocarFoto,
                                child: FotoAnelMotionEstudos(
                                  tamanho: 112,
                                  selo: premium
                                      ? const MedalhaConquistaMotionEstudos(
                                          desbloqueada: true,
                                          icone: Icons.workspace_premium,
                                          tamanho: 24,
                                          rotulo: 'Premium ativo',
                                        )
                                      : null,
                                  filho: FotoPessoaEstudos(
                                    nome: perfil.nomeExibicao,
                                    email: perfil.email,
                                    fotoUrl: perfil.avatarUrl,
                                    tamanho: 112,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_editandoNome)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 200,
                                      child: TextField(
                                        controller: _nome,
                                        textAlign: TextAlign.center,
                                        decoration: const InputDecoration(
                                          hintText: 'Seu nome',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      onPressed:
                                          _salvandoNome ? null : _salvarNome,
                                      child: _salvandoNome
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text('Salvar'),
                                    ),
                                    IconButton(
                                      tooltip: 'Cancelar edição do nome',
                                      onPressed: () =>
                                          setState(() => _editandoNome = false),
                                      icon: const Icon(Icons.close),
                                    ),
                                  ],
                                )
                              else
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        perfil.nomeExibicao,
                                        style: const TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () {
                                        _nome.text = perfil.nomeExibicao;
                                        setState(() => _editandoNome = true);
                                      },
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                        color: corMutedTextoConta,
                                      ),
                                      tooltip: 'Editar nome',
                                    ),
                                  ],
                                ),
                              if ((perfil.perfilContexto ?? '').isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    perfil.perfilContexto!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: corMutedTextoConta,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const PontoPresencaMotionEstudos(
                                    presenca: PresencaMotion.online,
                                    tamanho: 10,
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    perfil.provider == 'google'
                                        ? Icons.g_mobiledata
                                        : perfil.provider == 'apple'
                                            ? Icons.apple
                                            : Icons.mail_outline,
                                    size: 14,
                                    color: corMutedTextoConta,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Conectado via ${perfil.providerRotulo}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: corMutedTextoConta,
                                    ),
                                  ),
                                  if (perfil.emailVerificado) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.check_circle_outline,
                                      size: 14,
                                      color: Color(0xFF10B981),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        // PlanoCard real.
                        InkWell(
                          onTap: _abrirPlanos,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: premium
                                    ? const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.4)
                                    : corBordaConta,
                              ),
                              gradient: premium
                                  ? LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.15),
                                        const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.05),
                                        Colors.transparent,
                                      ],
                                    )
                                  : null,
                              color: premium ? null : corCardConta,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        color: premium
                                            ? const Color(0xFFF59E0B)
                                                .withValues(alpha: 0.2)
                                            : corPrincipalConta.withValues(
                                                alpha: 0.1,
                                              ),
                                      ),
                                      child: Icon(
                                        premium
                                            ? Icons.workspace_premium
                                            : Icons.bolt_outlined,
                                        size: 24,
                                        color: premium
                                            ? const Color(0xFFF59E0B)
                                            : corPrincipalConta,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  assinatura?.titulo ??
                                                      'Conferindo...',
                                                  style: const TextStyle(
                                                    fontFamily:
                                                        'PlusJakartaSans',
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              _SeloVacatio(
                                                texto: assinatura?.tag ?? '',
                                                cor: corMutedConta,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            assinatura?.descricao ?? '',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: corMutedTextoConta,
                                            ),
                                          ),
                                          if (assinatura?.expiraEm != null &&
                                              !(assinatura?.vitalicio ?? false))
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Text(
                                                'Renova em ${formatarDataConta(assinatura!.expiraEm)}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: corMutedTextoConta,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.auto_awesome_outlined,
                                      size: 16,
                                      color: corMutedTextoConta,
                                    ),
                                  ],
                                ),
                                if (!premium) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFFBBF24),
                                          Color(0xFFF59E0B),
                                        ],
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.workspace_premium,
                                          size: 20,
                                          color: Color(0xFF451A03),
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'ASSINAR PREMIUM',
                                          style: TextStyle(
                                            fontFamily: 'PlusJakartaSans',
                                            fontSize: 15,
                                            fontWeight: FontWeight.w400,
                                            color: Color(0xFF451A03),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        // AtuacaoCard real.
                        CartaoVacatio(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      color: corPrincipalConta.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.school_outlined,
                                      size: 24,
                                      color: corPrincipalConta,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Minha atuação',
                                          style: TextStyle(
                                            fontFamily: 'PlusJakartaSans',
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Personalize o app conforme seu momento.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: corMutedTextoConta,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_salvandoAtuacao)
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: corMutedTextoConta,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              GridView.count(
                                crossAxisCount: 2,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 3.4 /
                                    MediaQuery.textScalerOf(context)
                                        .scale(1)
                                        .clamp(1.0, 1.8),
                                children: [
                                  for (final atuacao in atuacoesVacatio)
                                    Semantics(
                                      button: true,
                                      selected: _atuacao.contains(atuacao.id),
                                      child: InkWell(
                                        onTap: () =>
                                            _alternarAtuacao(atuacao.id),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color:
                                                  _atuacao.contains(atuacao.id)
                                                      ? corPrincipalConta
                                                      : corBordaConta,
                                            ),
                                            color: _atuacao.contains(atuacao.id)
                                                ? corPrincipalConta.withValues(
                                                    alpha: 0.1,
                                                  )
                                                : corFundoConta.withValues(
                                                    alpha: 0.4,
                                                  ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                atuacao.icone,
                                                size: 16,
                                                color: _atuacao
                                                        .contains(atuacao.id)
                                                    ? corPrincipalConta
                                                    : corMutedTextoConta,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  atuacao.rotulo,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w400,
                                                    color: _atuacao.contains(
                                                      atuacao.id,
                                                    )
                                                        ? Colors.white
                                                        : corMutedTextoConta,
                                                  ),
                                                ),
                                              ),
                                              CaixaMarcacaoMotionEstudos(
                                                marcado: _atuacao
                                                    .contains(atuacao.id),
                                                aoMudar: (_) =>
                                                    _alternarAtuacao(
                                                        atuacao.id),
                                                tamanho: 20,
                                                cor: corPrincipalConta,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        _LinhaInfoConta(
                          icone: Icons.mail_outline,
                          rotulo: 'E-mail',
                          valor: perfil.email,
                          selo: perfil.emailVerificado ? 'Verificado' : null,
                        ),
                        if (perfil.telefone != null)
                          _LinhaInfoConta(
                            icone: Icons.phone_outlined,
                            rotulo: 'Telefone',
                            valor: perfil.telefone!,
                          ),
                        _LinhaInfoConta(
                          icone: Icons.calendar_month_outlined,
                          rotulo: 'Membro desde',
                          valor: formatarDataConta(perfil.criadoEm),
                        ),
                        _LinhaInfoConta(
                          icone: Icons.login_outlined,
                          rotulo: 'Último acesso',
                          valor: formatarDataHoraConta(perfil.ultimoAcesso),
                        ),
                        _LinhaInfoConta(
                          icone: Icons.shield_outlined,
                          rotulo: 'Autenticação',
                          valor: perfil.providerRotulo,
                        ),
                        if (perfil.provider == 'google' &&
                            perfil.telefone == null) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'O login do Google compartilha apenas nome, e-mail '
                            'e foto de perfil. Telefone e outras informações '
                            'precisam ser preenchidas manualmente.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: corMutedTextoConta,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _saindo ? null : _sair,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            side: const BorderSide(color: corBordaConta),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.logout,
                            size: 16,
                            color: corPrincipalConta,
                          ),
                          label: Text(_saindo ? 'Saindo...' : 'Sair da conta'),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            minimumSize: const Size.fromHeight(44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _excluir,
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('Excluir minha conta'),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _avatarReserva() => Center(
        child: _iniciais.isEmpty
            ? const Icon(Icons.person_outline,
                size: 40, color: corPrincipalConta)
            : Text(
                _iniciais,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: corPrincipalConta,
                ),
              ),
      ); }
class _SeloVacatio extends StatelessWidget {
  const _SeloVacatio({required this.texto, required this.cor});
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    if (texto.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _TituloSecaoConta extends StatelessWidget {
  const _TituloSecaoConta(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Text(
        texto,
        style: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
      );
}

class _LinhaInfoConta extends StatelessWidget {
  const _LinhaInfoConta({
    required this.icone,
    required this.rotulo,
    required this.valor,
    this.selo,
    this.segredo = false,
  });

  final IconData icone;
  final String rotulo;
  final String valor;
  final String? selo;

  /// Valor escondido atras do veu ate a pessoa tocar, so na
  /// tela de Seguranca.
  final bool segredo;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: CartaoVacatio(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icone, color: corPrincipalConta, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rotulo,
                      style: const TextStyle(
                        color: corMutedTextoConta,
                        fontSize: 12,
                      ),
                    ),
                    if (segredo)
                      VeuSegredoMotionEstudos(
                        filho: Text(
                          valor,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      )
                    else
                      Text(
                        valor,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
              ),
              if (selo != null) _SeloVacatio(texto: selo!, cor: corMutedConta),
            ],
          ),
        ),
      );
}

/// Tela de Planos: hero, cards Mensal, Anual e Vitalicio lado a lado
/// com rolagem e espiada do proximo, beneficios, FAQ.
/// Assinar abre o checkout Asaas. Quem ja e Premium, admin ou vitalicio
/// ve Minha Assinatura, igual ao redirecionamento para /planos/ativos.
class TelaPlanosVacatio extends StatefulWidget {
  const TelaPlanosVacatio({
    super.key,
    this.gateway,
    this.checkoutGateway,
    this.onAssinar,
    this.onRestaurarCompras,
  });

  final ContaGateway? gateway;
  final CheckoutGateway? checkoutGateway;

  /// Integracao pode interceptar a compra. Sem callback, abre o
  /// checkout Asaas real deste pacote.
  final Future<void> Function(PlanoOfertaVacatio plano)? onAssinar;

  /// Mantido para compatibilidade. No real, restaurar compras so aparece
  /// com billing nativo, que esta congelado, entao nao ha botao na tela.
  final Future<void> Function()? onRestaurarCompras;

  @override
  State<TelaPlanosVacatio> createState() => _TelaPlanosVacatioState();
}

class _TelaPlanosVacatioState extends State<TelaPlanosVacatio> {
  late final ContaGateway _gateway = widget.gateway ?? SupabaseContaGateway();
  String _selecionado = 'anual';
  PerfilVacatio? _perfil;
  AssinaturaVacatio? _assinatura;
  bool _carregando = true;
  bool _ocupado = false;
  bool _erroCarregar = false;

  @override
  void initState() {
    super.initState();
    registrarEventoFunilAssinaturaSemEsperarEstudos(
      eventoViuPlanosEstudos,
    );
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final (perfil, assinatura) = await (() async {
        final perfil = await _gateway.perfil();
        return (perfil, await _gateway.assinatura(perfil));
      })().comPrazoHonesto();
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _assinatura = assinatura;
        final interesse = perfil?.planoInteresse;
        if (interesse == 'mensal' ||
            interesse == 'anual' ||
            interesse == 'vitalicio') {
          _selecionado = interesse!;
        }
        _carregando = false;
        _erroCarregar = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erroCarregar = true;
        });
      }
    }
  }

  Future<void> _assinar(PlanoOfertaVacatio plano) async {
    if (_ocupado || _carregando) return;
    setState(() => _selecionado = plano.id);
    final perfil = _perfil;
    if (perfil == null) {
      avisoVacatio(
        context,
        _erroCarregar
            ? 'Não consegui ler sua conta. Confira a conexão e tente de novo.'
            : 'Faça login para assinar',
      );
      return;
    }
    setState(() => _ocupado = true);
    if (widget.onAssinar != null) {
      try {
        await widget.onAssinar!(plano);
        await _carregar();
      } catch (_) {
        if (mounted) avisoVacatio(context, 'Falha na compra');
      } finally {
        if (mounted) setState(() => _ocupado = false);
      }
      return;
    }
    final bool? concluiu;
    try {
      concluiu = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => TelaCheckoutVacatio(
            plano: plano,
            email: perfil.email,
            gateway: widget.checkoutGateway,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
    if (!mounted) return;
    await _carregar();
    if (concluiu == true && mounted) {
      await _boasVindasPremium(plano);
    }
  }

  /// WelcomePremiumOverlay real.
  Future<void> _boasVindasPremium(PlanoOfertaVacatio planoOferta) async {
    final ativo = _assinatura?.premium ?? false;
    final plano = ativo ? _assinatura!.titulo : 'Premium ${planoOferta.nome}';
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: corCardConta,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: corPrincipalConta.withValues(alpha: 0.15),
              ),
              child: const Icon(
                Icons.workspace_premium,
                size: 36,
                color: corPrincipalConta,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Você agora tem Estudos Jurídicos Premium.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ativo
                  ? 'Plano ativo: $plano'
                  : 'Pagamento recebido: $plano. A ativação pode levar '
                      'alguns instantes para aparecer na conta.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: corMutedTextoConta),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                backgroundColor: corPrincipalConta,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Começar a estudar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assinatura = _assinatura;
    if (!_carregando && (assinatura?.premium ?? false)) {
      return TelaMinhaAssinaturaVacatio(
        gateway: _gateway,
        perfil: _perfil,
        assinatura: assinatura!,
        aoCancelar: _carregar,
      );
    }
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Assinatura Premium',
            icone: Icons.workspace_premium_outlined,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 24, bottom: 48),
              children: [
                // Hero igual ao real.
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: corMutedConta.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: corBordaConta),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.work_outline,
                          size: 12,
                          color: corPrincipalConta,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'USO PROFISSIONAL',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.6,
                            color: corMutedTextoConta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: corPrincipalConta,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: corPrincipalConta.withValues(alpha: 0.5),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Text(
                      'ESTUDE SEM LIMITES',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: margemConta),
                  child: Text(
                    'Escolha o plano ideal e aprove sem barreiras.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: corMutedTextoConta, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.star, size: 16, color: corPrincipalConta),
                    Icon(Icons.star, size: 16, color: corPrincipalConta),
                    Icon(Icons.star, size: 16, color: corPrincipalConta),
                    Icon(Icons.star, size: 16, color: corPrincipalConta),
                    Icon(Icons.star, size: 16, color: corPrincipalConta),
                    SizedBox(width: 8),
                    Flexible(child: Text('4.9 · Nota máxima na Play Store', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: corMutedTextoConta, fontSize: 12))),
                  ],
                ),
                const SizedBox(height: 28),
                if (_carregando)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: margemConta),
                    child: LinearProgressIndicator(color: corPrincipalConta),
                  )
                else ...[
                  if (_erroCarregar) ...[
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: margemConta),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Não consegui ler sua conta agora. Os preços abaixo são os oficiais, mas assinar precisa da conta lida.',
                              style: TextStyle(color: corMutedTextoConta),
                            ),
                          ),
                          TextButton(
                            onPressed: _carregar,
                            child: const Text('Tentar de novo'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Cards iguais ao real, 514 com selo 660.
                  SizedBox(
                    height: 514 *
                        MediaQuery.textScalerOf(context)
                            .scale(1)
                            .clamp(1.0, 1.6),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      cacheExtent: 180,
                      padding: const EdgeInsets.symmetric(
                        horizontal: margemConta,
                      ),
                      itemCount: planosOfertaVacatio.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) {
                        final plano = planosOfertaVacatio[i];
                        return SizedBox(
                          width: MediaQuery.sizeOf(context).width * 0.85 > 420
                              ? 420
                              : MediaQuery.sizeOf(context).width * 0.85,
                          child: _CartaoPlanoVacatio(
                            plano: plano,
                            selecionado: _selecionado == plano.id,
                            ocupado: _ocupado,
                            onSelecionar: () =>
                                setState(() => _selecionado = plano.id),
                            onAssinar: () => _assinar(plano),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: margemConta),
                  child: CartaoVacatio(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_outlined,
                              color: corPrincipalConta,
                              size: 16,
                            ),
                            SizedBox(width: 8),
                            Expanded(child: Text('TUDO QUE VOCÊ DESBLOQUEIA', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.6))),
                          ],
                        ),
                        const SizedBox(height: 16),
                        for (final (icone, texto) in beneficiosPremiumVacatio)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: corMutedConta,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    icone,
                                    color: corPrincipalConta,
                                    size: 14,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    texto,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                ],
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: margemConta),
                  child: CartaoVacatio(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 12, bottom: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                color: corPrincipalConta,
                                size: 16,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'PERGUNTAS FREQUENTES',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final (pergunta, resposta) in faqPlanosVacatio)
                          LinhaExpansivelMotionEstudos(
                            titulo: pergunta,
                            cor: Colors.transparent,
                            corAberto: Colors.transparent,
                            inicio: const IconeLinhaMotionEstudos(
                              glifo: GlifoLinhaMotion.expandir,
                              tamanho: 20,
                              cor: corPrincipalConta,
                            ),
                            filhos: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  resposta,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    color: corMutedTextoConta,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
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

class _CartaoPlanoVacatio extends StatelessWidget {
  const _CartaoPlanoVacatio({
    required this.plano,
    required this.selecionado,
    required this.ocupado,
    required this.onSelecionar,
    required this.onAssinar,
  });

  final PlanoOfertaVacatio plano;
  final bool selecionado;
  final bool ocupado;
  final VoidCallback onSelecionar;
  final VoidCallback onAssinar;

  @override
  Widget build(BuildContext context) {
    final rotulo = plano.nome;
    final subtitulo = plano.subtitulo;
    final selo = plano.badge;
    return Semantics(
      button: true,
      selected: selecionado,
      label: 'Plano $rotulo, ${plano.preco ?? ''} ${plano.sufixo}',
      child: InkWell(
        onTap: onSelecionar,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: selecionado
                ? corCardConta
                : corCardConta.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selecionado ? corPrincipalConta : corBordaConta,
              width: selecionado ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rotulo.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: corPrincipalConta,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  if (selo != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: corPrincipalConta,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        selo,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              // Regra 660, efeito do padrao: anual ja vem
              // escolhido e ganha o selo de mais escolhido.
              if (plano.id == 'anual') ...[
                const SizedBox(height: 8),
                const SeloPadraoEstudos(),
              ],
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: PrecoQuedaMotionEstudos(
                      preco: plano.id == 'anual'
                          ? precoMensalEstudos * 12
                          : valoresPlanosEstudos[plano.id] ?? 0,
                      precoPromocao:
                          plano.id == 'anual' ? precoAnualEstudos : null,
                      estilo: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                      corPromocao: corPrincipalConta,
                    ),
                  ),
                  if (plano.sufixo.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        plano.sufixo,
                        style: const TextStyle(
                          color: corMutedTextoConta,
                          fontSize: 14,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitulo,
                style: const TextStyle(color: corMutedTextoConta, fontSize: 12),
              ),
              const SizedBox(height: 12),
              for (final destaque in plano.destaques)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const CaixaMarcacaoMotionEstudos(
                        marcado: true,
                        aoMudar: null,
                        tamanho: 18,
                        cor: corPrincipalConta,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          destaque,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              LayoutBuilder(
                builder: (context, limites) => BotaoEstadoMotionEstudos(
                  fase: ocupado && selecionado
                      ? FaseBotaoMotion.carregando
                      : FaseBotaoMotion.pronto,
                  rotulo: 'Assinar $rotulo',
                  aoTocar: ocupado ? null : onAssinar,
                  largura: limites.maxWidth,
                  altura: 56,
                  cor: corPrincipalConta,
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  plano.id == 'vitalicio'
                      ? 'Pagamento único, sem renovação'
                      : 'Cancele quando quiser',
                  style: const TextStyle(
                      color: corMutedTextoConta, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cabeçalho neutro só da Assinatura: voltar, título e subtítulo,
/// sem painel colorido, no padrão discreto de contas de grandes empresas.
class _CabecalhoAssinaturaMinimalista extends StatelessWidget {
  const _CabecalhoAssinaturaMinimalista();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, margemConta, 4),
        child: Row(
          children: [
            BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
            const SizedBox(width: 4),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Assinatura',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Gerencie seu plano e a renovação',
                    style: TextStyle(fontSize: 13, color: corMutedTextoConta),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Minha Assinatura do Estudos Juridicos: cartao neutro e minimalista,
/// abas Beneficios, Historico e Pagamento, FAQ e cancelamento da
/// renovacao em duas etapas para plano anual ou mensal recorrente.
class TelaMinhaAssinaturaVacatio extends StatefulWidget {
  const TelaMinhaAssinaturaVacatio({
    super.key,
    required this.gateway,
    required this.assinatura,
    this.perfil,
    this.aoCancelar,
  });

  final ContaGateway gateway;
  final AssinaturaVacatio assinatura;
  final PerfilVacatio? perfil;
  final Future<void> Function()? aoCancelar;

  @override
  State<TelaMinhaAssinaturaVacatio> createState() =>
      _TelaMinhaAssinaturaVacatioState();
}

class _TelaMinhaAssinaturaVacatioState
    extends State<TelaMinhaAssinaturaVacatio> {
  String _aba = 'beneficios';
  List<HistoricoAssinaturaVacatio>? _historico;
  bool _carregandoHistorico = false;

  AssinaturaVacatio get _assinatura => widget.assinatura;
  bool get _anual => _assinatura.anual || _assinatura.admin;

  String get _nomePlano {
    if (_assinatura.vitalicio) return 'Plano vitalício';
    if (_assinatura.admin) return 'Acesso administrativo';
    if (_assinatura.trial) return 'Teste de 3 dias';
    if (_assinatura.anual) return 'Plano anual';
    if (_assinatura.mensal) return 'Plano mensal';
    return 'Plano Premium';
  }

  /// Precos unicos dos tres planos em qualquer origem, Android,
  /// Apple, Play, Asaas e web, sempre da fonte unica regra 495.
  String get _preco {
    if (_assinatura.vitalicio) {
      return '$precoVitalicioTextoEstudos pagamento único';
    }
    return _anual
        ? '$precoAnualTextoEstudos/ano'
        : '$precoMensalTextoEstudos/mês';
  }

  int? get _diasRestantes {
    final expira = _assinatura.expiraEm;
    if (expira == null) return null;
    final dias = expira.difference(DateTime.now()).inDays;
    return dias < 0 ? 0 : dias;
  }

  String _dataLonga(DateTime? data) {
    if (data == null) return 'Não informado';
    const meses = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    final d = data.toLocal();
    return '${d.day.toString().padLeft(2, '0')} de ${meses[d.month - 1]} de ${d.year}';
  }

  Future<void> _abrirLoja() async {
    final url = _assinatura.origem == OrigemAssinatura.apple
        ? Uri.parse('https://apps.apple.com/account/subscriptions')
        : Uri.parse('https://play.google.com/store/account/subscriptions');
    var abriu = false;
    try {
      abriu = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'conta_planos'); }
    if (!abriu && mounted) {
      avisoVacatio(
        context,
        'Não consegui abrir a loja. Abra Assinaturas na ${_assinatura.origem.rotulo}.',
      );
    }
  }

  Future<void> _abrirSuporte() async {
    final assunto = Uri.encodeComponent('Suporte Estudos Jurídicos Premium');
    final corpo = Uri.encodeComponent(
      'Olá, sou assinante ${_assinatura.titulo} e preciso de ajuda.',
    );
    final url = Uri.parse(
      'mailto:suporte@direitoprime.com.br?subject=$assunto&body=$corpo',
    );
    var abriu = false;
    try {
      abriu = await launchUrl(url);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'conta_planos'); }
    if (!abriu && mounted) {
      avisoVacatio(context, 'Suporte: suporte@direitoprime.com.br');
    }
  }

  Future<void> _carregarHistorico() async {
    if (_historico != null || _carregandoHistorico) return;
    setState(() => _carregandoHistorico = true);
    try {
      final historico =
          await widget.gateway.historicoAssinatura().comPrazoHonesto();
      if (!mounted) return;
      setState(() => _historico = historico);
    } catch (_) {
      if (mounted) {
        avisoVacatio(context,
            'Não consegui ler o histórico agora. Toque na aba de novo para tentar outra vez.');
      }
    } finally {
      if (mounted) setState(() => _carregandoHistorico = false);
    }
  }

  Future<void> _cancelar() async {
    final cancelou = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corCardConta,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FolhaCancelarVacatio(
        gateway: widget.gateway,
        assinatura: _assinatura,
        perfil: widget.perfil,
      ),
    );
    if (cancelou == true && mounted) {
      avisoVacatio(
        context,
        _assinatura.expiraEm == null
            ? 'Renovação cancelada.'
            : 'Renovação cancelada. Seu Premium continua até '
                '${_dataLonga(_assinatura.expiraEm)}.',
      );
      await widget.aoCancelar?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dias = _diasRestantes;
    final totalDias = _anual ? 365 : 30;
    final progresso =
        dias == null ? 0.0 : ((totalDias - dias) / totalDias).clamp(0.0, 1.0);
    final deLoja = _assinatura.origem == OrigemAssinatura.play ||
        _assinatura.origem == OrigemAssinatura.apple;
    final concedido =
        _assinatura.admin || _assinatura.vitalicio || _assinatura.trial;
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const _CabecalhoAssinaturaMinimalista(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                margemConta,
                20,
                margemConta,
                32,
              ),
              children: [
                // Cartao neutro, sem degradê chamativo: hierarquia por
                // tipografia, respiro e acento vermelho profundo na borda.
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: corSuperficieAssinatura,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: corBordaVermelhaAssinatura),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        children: [
                          _ChipAssinatura(
                            icone: Icons.check_circle_outline,
                            texto: 'Ativa',
                          ),
                          if (_assinatura.admin)
                            const _ChipAssinatura(
                              icone: Icons.auto_awesome_outlined,
                              texto: 'Concedido',
                            ),
                          if (_assinatura.vitalicio)
                            const _ChipAssinatura(
                              icone: Icons.all_inclusive,
                              texto: 'Vitalício',
                            ),
                          if (_assinatura.trial)
                            const _ChipAssinatura(
                              icone: Icons.schedule_outlined,
                              texto: 'Teste de 3 dias',
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: corVermelhoAssinaturaSuave,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: corBordaVermelhaAssinatura,
                              ),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_outlined,
                              size: 26,
                              color: corVermelhoAssinaturaClaro,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Estudos Jurídicos Premium',
                                  style: const TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _assinatura.vitalicio
                                      ? '$_nomePlano · sem renovação'
                                      : _assinatura.admin
                                          ? '$_nomePlano · sem cobrança'
                                          : _assinatura.trial
                                              ? '$_nomePlano · teste gratuito'
                                              : '$_nomePlano · $_preco${_anual && !_assinatura.vitalicio ? ' · equivalente a $precoAnualEquivalenteMesTextoEstudos/mês' : ''}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    color: corMutedTextoConta,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: corSuperficieAssinaturaSuave,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: corBordaAssinatura),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 16,
                                  color: corVermelhoAssinaturaClaro,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _assinatura.vitalicio
                                      ? 'SEM RENOVAÇÃO'
                                      : _assinatura.admin
                                          ? 'ACESSO ADMINISTRATIVO'
                                          : _assinatura.trial
                                              ? 'FIM DO TESTE'
                                              : 'PRÓXIMA RENOVAÇÃO',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 0.8,
                                    color: corMutedTextoConta,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _assinatura.vitalicio
                                        ? 'Para sempre'
                                        : _assinatura.admin
                                            ? 'Sem cobrança'
                                            : _dataLonga(_assinatura.expiraEm),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (dias != null && !_assinatura.vitalicio && !_assinatura.admin) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  AnelProgressoMotionEstudos(
                                    valor: progresso,
                                    tamanho: 64,
                                    espessura: 7,
                                    cores: const [
                                      corVermelhoAssinaturaClaro,
                                      corPrincipalConta,
                                    ],
                                    corTrilha: Colors.white.withValues(
                                      alpha: 0.1,
                                    ),
                                    rotulo: 'Progresso do ciclo atual',
                                    conteudo: (context, valor) => Text(
                                      '${(valor * 100).round()}%',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ContadorRolanteMotionEstudos(
                                          valor: dias,
                                          estilo: const TextStyle(
                                            fontFamily: 'PlusJakartaSans',
                                            fontSize: 24,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '${dias == 1 ? 'dia restante' : 'dias restantes'} no ciclo atual',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: corMutedTextoConta,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_assinatura.status == 'in_grace') ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: corSuperficieAssinaturaSuave,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: corBordaAssinatura),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_outlined,
                                size: 20,
                                color: Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Falha na cobrança',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'A renovação da sua assinatura não foi concluída. Você continua com acesso Premium até ${_dataLonga(_assinatura.expiraEm)}. Para não perder o acesso, atualize sua forma de pagamento na App Store.',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          if (deLoja) ...[
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _abrirLoja,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  minimumSize: const Size.fromHeight(44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.open_in_new, size: 16),
                                label: Text(
                                  _assinatura.origem == OrigemAssinatura.apple
                                      ? 'App Store'
                                      : 'Google Play',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: FilledButton.icon(
                              key: const ValueKey('suporte-assinatura'),
                              onPressed: _abrirSuporte,
                              style: FilledButton.styleFrom(
                                backgroundColor: corVermelhoAssinaturaSuave,
                                foregroundColor: Colors.white,
                                side: const BorderSide(
                                  color: corBordaVermelhaAssinatura,
                                ),
                                minimumSize: const Size.fromHeight(48),
                                textStyle: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(
                                Icons.support_agent_outlined,
                                size: 18,
                                color: corVermelhoAssinaturaClaro,
                              ),
                              label: const Text('Suporte'),
                            ),
                          ),
                        ],
                      ),
                      if (_assinatura.podeCancelarRenovacao) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _cancelar,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFF87171),
                            side: BorderSide(
                              color: const Color(0xFFF87171)
                                  .withValues(alpha: 0.45),
                            ),
                            minimumSize: const Size.fromHeight(44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: Text(
                            deLoja
                                ? 'Cancelar renovação na loja'
                                : 'Cancelar renovação',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _assinatura.expiraEm == null
                              ? 'Ao cancelar, nenhuma cobrança nova será gerada.'
                              : 'Ao cancelar, nenhuma cobrança nova será gerada e o Premium continua até ${_dataLonga(_assinatura.expiraEm)}.',
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: corMutedTextoConta,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Abas iguais ao real.
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: corSuperficieAssinatura,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: corBordaVermelhaAssinatura),
                  ),
                  child: Row(
                    children: [
                      for (final (id, rotulo) in const [
                        ('beneficios', 'Benefícios'),
                        ('historico', 'Histórico'),
                        ('pagamento', 'Pagamento'),
                      ])
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: _aba == id,
                            child: InkWell(
                              onTap: () {
                                setState(() => _aba = id);
                                if (id == 'historico') _carregarHistorico();
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: AnimatedContainer(
                                key: ValueKey('aba-assinatura-$id'),
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  color: _aba == id
                                      ? corVermelhoAssinatura
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: _aba == id
                                      ? [
                                          BoxShadow(
                                            color: corVermelhoAssinatura
                                                .withValues(alpha: 0.28),
                                            blurRadius: 14,
                                            offset: const Offset(0, 5),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Text(
                                  rotulo,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: _aba == id
                                        ? Colors.white
                                        : corMutedTextoConta,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_aba == 'beneficios')
                  for (final (icone, titulo, desc)
                      in _beneficiosMinhaAssinatura)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: CartaoVacatio(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              key: ValueKey(
                                'beneficio-assinatura-icone-$titulo',
                              ),
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: corVermelhoAssinaturaSuave,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: corBordaVermelhaAssinatura,
                                ),
                              ),
                              child: Icon(
                                icone,
                                size: 20,
                                color: corVermelhoAssinaturaClaro,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    titulo,
                                    style: const TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    desc,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: corMutedTextoConta,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.check_circle,
                              size: 18,
                              color: corVermelhoAssinaturaClaro,
                            ),
                          ],
                        ),
                      ),
                    )
                else if (_aba == 'historico')
                  if (concedido)
                    CartaoVacatio(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.auto_awesome_outlined,
                            size: 32,
                            color: corPrincipalConta,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _assinatura.vitalicio
                                ? 'Premium vitalício'
                                : _assinatura.trial
                                    ? 'Teste de 3 dias'
                                    : 'Plano concedido pela equipe',
                            style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _assinatura.vitalicio
                                ? 'Sem renovação e sem histórico de cobranças.'
                                : 'Iniciado em ${_dataLonga(_assinatura.iniciadoEm)}, sem histórico de cobranças.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: corMutedTextoConta,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_carregandoHistorico)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Carregando…',
                          style: TextStyle(color: corMutedTextoConta),
                        ),
                      ),
                    )
                  else if ((_historico ?? const []).isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Nenhum registro anterior.',
                          style: TextStyle(color: corMutedTextoConta),
                        ),
                      ),
                    )
                  else
                    for (final linha in _historico!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CartaoVacatio(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      linha.titulo,
                                      style: const TextStyle(
                                        fontFamily: 'PlusJakartaSans',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: linha.ativa
                                          ? corPrincipalConta.withValues(
                                              alpha: 0.2,
                                            )
                                          : corMutedConta,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      linha.statusRotulo.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.6,
                                        color: linha.ativa
                                            ? corPrincipalConta
                                            : corMutedTextoConta,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Expira em: ${_dataLonga(linha.expiraEm)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: corMutedTextoConta,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                else ...[
                  CartaoVacatio(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _LinhaPagamentoVacatio(
                          icone: Icons.credit_card_outlined,
                          rotulo: 'Método',
                          valor: _assinatura.admin
                              ? 'Concedido pela equipe'
                              : _assinatura.vitalicio
                                  ? 'Premium vitalício'
                                  : _assinatura.trial
                                      ? 'Teste gratuito'
                                      : switch (_assinatura.origem) {
                                          OrigemAssinatura.play =>
                                            'Google Play',
                                          OrigemAssinatura.apple => 'App Store',
                                          OrigemAssinatura.asaas =>
                                            'Cartão / PIX',
                                          _ => 'Conta Estudos Jurídicos',
                                        },
                        ),
                        _LinhaPagamentoVacatio(
                          icone: Icons.account_balance_wallet_outlined,
                          rotulo: concedido ? 'Cobrança' : 'Próxima cobrança',
                          valor: concedido
                              ? 'Não se aplica'
                              : '$_preco em ${_dataLonga(_assinatura.expiraEm)}',
                        ),
                        _LinhaPagamentoVacatio(
                          icone: Icons.calendar_month_outlined,
                          rotulo: 'Início',
                          valor: _dataLonga(_assinatura.iniciadoEm),
                        ),
                        _LinhaPagamentoVacatio(
                          icone: Icons.calendar_month_outlined,
                          rotulo: 'Renovação',
                          valor: _assinatura.vitalicio
                              ? 'Sem renovação'
                              : _dataLonga(_assinatura.expiraEm),
                          ultimo: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: ReciboMotionEstudos(
                      impresso: true,
                      titulo: 'Resumo da assinatura',
                      largura: 320,
                      linhas: [
                        LinhaReciboMotion(
                          rotulo: 'Plano',
                          valor: _nomePlano,
                          destaque: true,
                        ),
                        LinhaReciboMotion(
                          rotulo: concedido ? 'Cobrança' : 'Próxima cobrança',
                          // So o preco: o valor do recibo nao
                          // encolhe nem quebra, e preco com data
                          // longa estourava a linha. A data ja
                          // esta na linha Renovacao abaixo.
                          valor: concedido ? 'Não se aplica' : _preco,
                        ),
                        LinhaReciboMotion(
                          rotulo: 'Início',
                          valor: _dataLonga(_assinatura.iniciadoEm),
                        ),
                        LinhaReciboMotion(
                          rotulo: 'Renovação',
                          valor: _assinatura.vitalicio
                              ? 'Sem renovação'
                              : _dataLonga(_assinatura.expiraEm),
                        ),
                      ],
                    ),
                  ),
                  if (deLoja) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _abrirLoja,
                      style: FilledButton.styleFrom(
                        backgroundColor: corMutedConta,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Alterar forma de pagamento'),
                    ),
                  ],
                  if (_assinatura.podeCancelarRenovacao) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _cancelar,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: BorderSide(
                          color: const Color(0xFFDC2626).withValues(alpha: 0.4),
                        ),
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(deLoja ? 'Cancelar renovação na loja' : 'Cancelar renovação'),
                    ),
                  ],
                ],
                const SizedBox(height: 32),
                const Center(
                  child: Text(
                    'Dúvidas frequentes',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (final (pergunta, resposta) in faqMinhaAssinaturaVacatio)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CartaoVacatio(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: LinhaExpansivelMotionEstudos(
                        titulo: pergunta,
                        cor: Colors.transparent,
                        corAberto: Colors.transparent,
                        inicio: const IconeLinhaMotionEstudos(
                          glifo: GlifoLinhaMotion.expandir,
                          tamanho: 20,
                          cor: corVermelhoAssinaturaClaro,
                        ),
                        filhos: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              resposta,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: corMutedTextoConta,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 16,
                      color: corMutedTextoConta,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Sua assinatura é gerenciada com segurança ${deLoja ? 'pela ${_assinatura.origem.rotulo}' : 'pelo Asaas'}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: corMutedTextoConta,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _beneficiosMinhaAssinatura = <(IconData, String, String)>[
  (
    Icons.psychology_outlined,
    'IA Jurídica Ilimitada',
    'Tire dúvidas 24/7 sem limite diário.',
  ),
  (
    Icons.monitor_outlined,
    'Desktop, Web e Mobile',
    'Tudo sincronizado + 20 recursos exclusivos.',
  ),
  (
    Icons.fact_check_outlined,
    'Questões OAB',
    'Correção detalhada por IA em segundos.',
  ),
  (
    Icons.mic_outlined,
    'Narração de Leis',
    'Voz humana para ouvir leis inteiras.',
  ),
  (
    Icons.newspaper_outlined,
    'Radar Legislativo',
    'Alertas de PLs e decisões em tempo real.',
  ),
  (
    Icons.local_library_outlined,
    'Biblioteca Premium',
    'Ebooks e materiais completos liberados.',
  ),
  (
    Icons.shield_outlined,
    'Sem anúncios',
    'Zero interrupções durante o estudo.',
  ),
  (
    Icons.auto_awesome_outlined,
    'Suporte prioritário',
    'Atendimento rápido pela equipe Estudos Jurídicos.',
  ),
];

class _ChipAssinatura extends StatelessWidget {
  const _ChipAssinatura({required this.icone, required this.texto});
  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: corVermelhoAssinaturaSuave,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: corBordaVermelhaAssinatura),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 12, color: corVermelhoAssinaturaClaro),
            const SizedBox(width: 4),
            Text(
              texto.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
}

class _LinhaPagamentoVacatio extends StatelessWidget {
  const _LinhaPagamentoVacatio({
    required this.icone,
    required this.rotulo,
    required this.valor,
    this.ultimo = false,
  });

  final IconData icone;
  final String rotulo;
  final String valor;
  final bool ultimo;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: ultimo ? 0 : 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: corVermelhoAssinaturaSuave,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: corBordaVermelhaAssinatura),
              ),
              child: Icon(
                icone,
                size: 16,
                color: corVermelhoAssinaturaClaro,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rotulo.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 0.6,
                      color: corMutedTextoConta,
                    ),
                  ),
                  Text(
                    valor,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Folha de cancelamento em duas etapas, igual ao
/// CancelarAssinaturaSheet.tsx real.
class _FolhaCancelarVacatio extends StatefulWidget {
  const _FolhaCancelarVacatio({
    required this.gateway,
    required this.assinatura,
    this.perfil,
  });

  final ContaGateway gateway;
  final AssinaturaVacatio assinatura;
  final PerfilVacatio? perfil;

  @override
  State<_FolhaCancelarVacatio> createState() => _FolhaCancelarVacatioState();
}

class _FolhaCancelarVacatioState extends State<_FolhaCancelarVacatio> {
  bool _confirmandoEtapa = false;
  bool _cancelando = false;
  EstatisticasCancelamentoVacatio? _stats;

  static const _perde = [
    'IA Jurídica ilimitada 24/7',
    'Questões OAB com correção por IA',
    'Narração humana de leis inteiras',
    'Radar Legislativo em tempo real',
    'Biblioteca completa de ebooks',
    '+20 recursos Premium exclusivos',
  ];

  @override
  void initState() {
    super.initState();
    widget.gateway
        .estatisticasCancelamento(widget.assinatura, widget.perfil)
        .then((stats) {
      if (mounted) setState(() => _stats = stats);
    }).catchError((Object _) {});
  }

  Future<void> _cancelar() async {
    if (_cancelando) return;
    final deLoja = widget.assinatura.origem == OrigemAssinatura.play ||
        widget.assinatura.origem == OrigemAssinatura.apple;
    if (deLoja) {
      setState(() => _cancelando = true);
      final url = widget.assinatura.origem == OrigemAssinatura.apple
          ? Uri.parse('https://apps.apple.com/account/subscriptions')
          : Uri.parse('https://play.google.com/store/account/subscriptions');
      var abriu = false;
      try {
        abriu = await launchUrl(url, mode: LaunchMode.externalApplication);
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'conta_planos'); }
      if (!mounted) return;
      if (abriu) {
        Navigator.pop(context, false);
      } else {
        setState(() => _cancelando = false);
        avisoVacatio(context, 'Não consegui abrir a loja para cancelar.');
      }
      return;
    }
    setState(() => _cancelando = true);
    try {
      await widget.gateway.cancelarAssinatura(widget.assinatura);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _cancelando = false);
        avisoVacatio(
          context,
          e.toString().replaceFirst('Bad state: ', ''),
        );
      }
    }
  }

  Widget _metrica(IconData icone, int valor, String rotulo) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: corMutedConta.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icone, size: 20, color: Colors.white),
              const SizedBox(height: 6),
              ContadorRolanteMotionEstudos(
                valor: valor,
                estilo: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                rotulo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: corMutedTextoConta),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: !_confirmandoEtapa
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 6,
                        decoration: BoxDecoration(
                          color: corMutedTextoConta.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: corSuperficieAssinatura,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: corBordaAssinatura),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Sua jornada no Estudos Jurídicos',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: corMutedTextoConta,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (stats == null)
                            const Text(
                              '…',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 40,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            )
                          else
                            ContadorRolanteMotionEstudos(
                              valor: stats.diasAtivo,
                              estilo: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 40,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          const Text(
                            'dias evoluindo com Premium',
                            style: TextStyle(fontSize: 13, color: corMutedTextoConta),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _metrica(
                          Icons.menu_book_outlined,
                          stats?.artigosLidos ?? 0,
                          'Artigos consultados',
                        ),
                        const SizedBox(width: 8),
                        _metrica(
                          Icons.psychology_outlined,
                          stats?.funcoesUsadas ?? 0,
                          'Recursos acessados',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _metrica(
                          Icons.auto_awesome_outlined,
                          stats?.anotacoes ?? 0,
                          'Anotações criadas',
                        ),
                        const SizedBox(width: 8),
                        _metrica(
                          Icons.favorite_border,
                          stats?.favoritos ?? 0,
                          'Favoritos salvos',
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Ao cancelar a renovação, nenhuma cobrança nova será '
                      'gerada. Seu Premium continua até o fim do período '
                      'já pago e depois volta ao plano gratuito.',
                      style: TextStyle(fontSize: 14, height: 1.45),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Continuar com Premium'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() => _confirmandoEtapa = true),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text('Ainda quero cancelar a renovação'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 6,
                        decoration: BoxDecoration(
                          color: corMutedTextoConta.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Cancelar a renovação?',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Nenhuma cobrança nova será gerada. Você mantém '
                      'o Premium até o fim do período já pago e depois '
                      'volta ao plano gratuito.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: corMutedTextoConta,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Depois do período pago, você perde:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in _perde)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.close,
                              size: 16,
                              color: corMutedTextoConta,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(item)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Suas anotações, grifos, favoritos e histórico ficam '
                      'salvos permanentemente na sua conta, mesmo após o '
                      'cancelamento.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: corMutedTextoConta,
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: _cancelando ? null : _cancelar,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFF87171),
                        side: BorderSide(
                          color: const Color(0xFFF87171)
                              .withValues(alpha: 0.5),
                        ),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _cancelando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFF87171),
                              ),
                            )
                          : const Text('Sim, cancelar renovação'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _cancelando
                          ? null
                          : () => setState(() => _confirmandoEtapa = false),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text('Voltar'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Tela Configuracoes separada, igual ao Configuracoes.tsx real, com as
/// sub areas Horus, Seguranca, Lembretes, Sobre e Excluir conta. Cada item
/// aceita callback injetavel; sem callback abre a sub tela deste arquivo.
class TelaConfiguracoesVacatio extends StatelessWidget {
  const TelaConfiguracoesVacatio({
    super.key,
    this.gateway,
    this.onHorus,
    this.onSeguranca,
    this.onLembretes,
    this.onSobre,
    this.onOffline,
    this.versaoApp = versaoComBuildVacatio,
  });

  final ContaGateway? gateway;
  final VoidCallback? onHorus;
  final VoidCallback? onSeguranca;
  final VoidCallback? onLembretes;
  final VoidCallback? onSobre;

  /// Item extra da central offline, ligado na integracao.
  final VoidCallback? onOffline;
  final String versaoApp;

  @override
  Widget build(BuildContext context) {
    final gateway = this.gateway ?? SupabaseContaGateway();
    void abrir(VoidCallback? callback, Widget tela) {
      if (callback != null) {
        callback();
      } else {
        Navigator.push(context, MaterialPageRoute(builder: (_) => tela));
      }
    }

    final itens = <(IconData, String, String, VoidCallback, bool)>[
      (
        Icons.chat_bubble_outline,
        'Horus no WhatsApp',
        'Receber alertas e tirar dúvidas',
        () => abrir(onHorus, const TelaHorus(abaInicial: AbaHorus.ajustes)),
        false,
      ),
      (
        Icons.shield_outlined,
        'Segurança',
        'Sessões ativas',
        () => abrir(onSeguranca, _TelaSegurancaVacatio(gateway: gateway)),
        false,
      ),
      (
        Icons.notifications_outlined,
        'Lembretes e boletins',
        'Notificações, push dos boletins e horários',
        () => abrir(onLembretes, const _TelaLembretesVacatio()),
        false,
      ),
      if (onOffline != null)
        (
          Icons.cloud_off_outlined,
          'Modo Offline',
          'Leis no aparelho, downloads e espaço',
          onOffline!,
          false,
        ),
      (
        Icons.info_outline,
        'Sobre Estudos Jurídicos',
        'Versão, contato e feedback',
        () => abrir(onSobre, _TelaSobreVacatio(versaoApp: versaoApp)),
        false,
      ),
      (
        Icons.delete_outline,
        'Excluir minha conta',
        'Ação permanente',
        () => abrir(null, _TelaExcluirContaVacatio(gateway: gateway)),
        true,
      ),
    ];

    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Configurações',
            subtitulo: 'Conta, segurança e lembretes do seu jeito.',
            icone: Icons.settings_outlined,
            cor: Color(0xFF334155),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                margemConta,
                18,
                margemConta,
                32,
              ),
              children: [
                const _TituloSecaoConta('Conta e app'),
                const SizedBox(height: 12),
                for (final (icone, rotulo, desc, acao, perigo) in itens)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ToqueMolaMotionEstudos(
                      aoTocar: acao,
                      rotulo: rotulo,
                      filho: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color:
                              perigo ? const Color(0xFF2A1215) : corCardConta,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: perigo
                                ? const Color(0xFF7F1D1D)
                                : corBordaConta,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: perigo
                                    ? const Color(0xFF7F1D1D)
                                    : const Color(0xFF3A1420),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                icone,
                                size: 18,
                                color: perigo
                                    ? const Color(0xFFFCA5A5)
                                    : corPrincipalConta,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rotulo,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                      color: perigo
                                          ? const Color(0xFFFCA5A5)
                                          : null,
                                    ),
                                  ),
                                  Text(
                                    desc,
                                    style: const TextStyle(
                                      color: corMutedTextoConta,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              color: corMutedTextoConta,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                const _TituloSecaoConta('Leitura'),
                const SizedBox(height: 12),
                const _AjusteFonteVacatio(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Fonte de leitura na mesma chave que o conta.dart ja usa.
class _AjusteFonteVacatio extends StatefulWidget {
  const _AjusteFonteVacatio();

  @override
  State<_AjusteFonteVacatio> createState() => _AjusteFonteVacatioState();
}

class _AjusteFonteVacatioState extends State<_AjusteFonteVacatio> {
  double _fonte = 17;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(() => _fonte = prefs.getDouble('fonte_leitura') ?? 17);
      }
    });
  }

  @override
  Widget build(BuildContext context) => CartaoVacatio(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tamanho da fonte de leitura: ${_fonte.round()}'),
            ControleBalaoMotionEstudos(
              valor: _fonte,
              minimo: 14,
              maximo: 24,
              cor: corPrincipalConta,
              rotulo: 'Tamanho da fonte de leitura',
              rotuloValor: (v) => '${v.round()}',
              aoMudar: (v) async {
                final inteiro = v.roundToDouble();
                setState(() => _fonte = inteiro);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setDouble('fonte_leitura', inteiro);
              },
            ),
            Text(
              'Art. 5º Todos são iguais perante a lei.',
              style: TextStyle(fontSize: _fonte),
            ),
          ],
        ),
      );
}

class _TelaSegurancaVacatio extends StatefulWidget {
  const _TelaSegurancaVacatio({required this.gateway});
  final ContaGateway gateway;

  @override
  State<_TelaSegurancaVacatio> createState() => _TelaSegurancaVacatioState();
}

class _TelaSegurancaVacatioState extends State<_TelaSegurancaVacatio> {
  PerfilVacatio? _perfil;
  bool _carregando = true;
  bool _erro = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final perfil = await widget.gateway.perfil().comPrazoHonesto();
      if (mounted) {
        setState(() {
          _perfil = perfil;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final perfil = _perfil;
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Segurança',
            subtitulo: 'Sessões ativas',
            icone: Icons.shield_outlined,
            cor: Color(0xFF334155),
          ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CircularProgressIndicator(color: corPrincipalConta),
                  )
                : _erro
                    ? ErroCarregamentoHonestoEstudos(
                        mensagem:
                            'Não consegui ler a sessão agora. Confira a conexão.',
                        aoTentarDeNovo: _carregar,
                      )
                    : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      margemConta,
                      16,
                      margemConta,
                      32,
                    ),
                    children: [
                      if (perfil == null)
                        const CartaoVacatio(
                          child: Text(
                            'Entre na conta para ver a sessão deste aparelho.',
                          ),
                        )
                      else ...[
                        const Center(
                          child: CadeadoMotionEstudos(
                            trancado: false,
                            tamanho: 76,
                            rotulo: 'Sessão ativa neste aparelho',
                          ),
                        ),
                        const SizedBox(height: 16),
                        _LinhaInfoConta(
                          icone: Icons.phone_iphone_outlined,
                          rotulo: 'Este aparelho',
                          valor: perfil.email,
                          selo: 'Atual',
                          segredo: true,
                        ),
                        _LinhaInfoConta(
                          icone: Icons.shield_outlined,
                          rotulo: 'Autenticação',
                          valor: perfil.providerRotulo,
                        ),
                        _LinhaInfoConta(
                          icone: Icons.login_outlined,
                          rotulo: 'Último acesso',
                          valor: formatarDataHoraConta(perfil.ultimoAcesso),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await confirmarVacatio(
                              context,
                              titulo: 'Encerrar sessão neste aparelho?',
                              mensagem:
                                  'Você entra de novo com o mesmo e-mail.',
                              confirmar: 'Encerrar sessão',
                            );
                            if (!ok) return;
                            await widget.gateway.sair();
                            if (context.mounted) {
                              avisoVacatio(
                                context,
                                'Sessão encerrada neste aparelho.',
                              );
                              Navigator.pop(context);
                            }
                          },
                          icon: const Icon(
                            Icons.logout,
                            color: corPrincipalConta,
                          ),
                          label: const Text('Encerrar sessão neste aparelho'),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Lembretes nas mesmas chaves do conta.dart (lembrete_ativo, hora e
/// minuto). O agendamento da notificacao continua no LembreteService
/// existente, ligado na integracao pelo onAlternar injetavel do pai.
class _TelaLembretesVacatio extends StatefulWidget {
  const _TelaLembretesVacatio();

  @override
  State<_TelaLembretesVacatio> createState() => _TelaLembretesVacatioState();
}

class _TelaLembretesVacatioState extends State<_TelaLembretesVacatio> {
  bool _ativo = false;
  TimeOfDay _hora = const TimeOfDay(hour: 19, minute: 0);

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _ativo = prefs.getBool('lembrete_ativo') ?? false;
        _hora = TimeOfDay(
          hour: prefs.getInt('lembrete_hora') ?? 19,
          minute: prefs.getInt('lembrete_minuto') ?? 0,
        );
      });
    });
  }

  Future<void> _gravar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('lembrete_ativo', _ativo);
    await prefs.setInt('lembrete_hora', _hora.hour);
    await prefs.setInt('lembrete_minuto', _hora.minute);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: corFundoConta,
        body: Column(
          children: [
            const CabecalhoAreaVacatio(
              titulo: 'Lembretes e boletins',
              subtitulo: 'Notificações e push dos boletins',
              icone: Icons.notifications_outlined,
              cor: Color(0xFF334155),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  margemConta,
                  16,
                  margemConta,
                  32,
                ),
                children: [
                  CartaoVacatio(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Ativar lembretes'),
                                  Text(
                                    'Notificação recorrente pra te lembrar de estudar.',
                                    style: TextStyle(
                                      color: corMutedTextoConta,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InterruptorMotionEstudos(
                              ligado: _ativo,
                              corLigado: corPrincipalConta,
                              rotulo: 'Ativar lembretes',
                              aoMudar: (v) {
                                setState(() => _ativo = v);
                                _gravar();
                              },
                            ),
                          ],
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.schedule_outlined,
                            color: corPrincipalConta,
                          ),
                          title: const Text('Horário'),
                          subtitle: Text(
                            'Todos os dias às ${_hora.format(context)}',
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: corMutedTextoConta,
                          ),
                          onTap: () async {
                            final escolhida = await showTimePicker(
                              context: context,
                              initialTime: _hora,
                            );
                            if (escolhida == null) return;
                            setState(() => _hora = escolhida);
                            _gravar();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const CartaoVacatio(
                    child: CategoriaPushBoletins(),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _TelaSobreVacatio extends StatelessWidget {
  const _TelaSobreVacatio({required this.versaoApp});
  final String versaoApp;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: corFundoConta,
        body: Column(
          children: [
            const CabecalhoAreaVacatio(
              titulo: 'Sobre Estudos Jurídicos',
              subtitulo: 'Versão, contato e feedback',
              icone: Icons.info_outline,
              cor: Color(0xFF334155),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  margemConta,
                  16,
                  margemConta,
                  32,
                ),
                children: [
                  _LinhaInfoConta(
                    icone: Icons.info_outline,
                    rotulo: 'Versão',
                    valor: versaoApp,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Desenvolvido com carinho para a comunidade jurídica '
                    'brasileira. Estudos Jurídicos, todos os direitos reservados.',
                    style: TextStyle(color: corMutedTextoConta, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _TelaExcluirContaVacatio extends StatelessWidget {
  const _TelaExcluirContaVacatio({required this.gateway});
  final ContaGateway gateway;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: corFundoConta,
        body: Column(
          children: [
            const CabecalhoAreaVacatio(
              titulo: 'Excluir minha conta',
              subtitulo: 'Ação permanente',
              icone: Icons.delete_outline,
              cor: Color(0xFF7F1D1D),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  margemConta,
                  16,
                  margemConta,
                  32,
                ),
                children: [
                  const CartaoVacatio(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Esta ação é permanente',
                          style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'O que será excluído: sua conta, anotações, grifos, '
                          'favoritos e progresso. Não dá para desfazer.',
                          style: TextStyle(
                              color: corMutedTextoConta, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, limites) =>
                        SegurarConfirmarMotionEstudos(
                      rotulo: 'Excluir minha conta',
                      rotuloConfirmado: 'Confirmado',
                      cor: const Color(0xFFDC2626),
                      largura: limites.maxWidth,
                      aoConfirmar: () async {
                      final ok = await confirmarVacatio(
                        context,
                        titulo: 'Excluir conta permanentemente?',
                        mensagem: 'Esta ação não pode ser desfeita. Todos os '
                            'seus dados, anotações e progresso serão removidos '
                            'permanentemente.',
                        confirmar: 'Sim, excluir minha conta',
                        destrutivo: true,
                      );
                      if (!ok) return;
                      try {
                        await gateway.excluirConta();
                        if (context.mounted) {
                          avisoVacatio(context, 'Conta excluída.');
                          Navigator.pop(context);
                        }
                      } catch (_) {
                        if (context.mounted) {
                          avisoVacatio(context, 'Erro ao excluir conta.');
                        }
                      }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
