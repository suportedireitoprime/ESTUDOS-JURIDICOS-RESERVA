// Horus no WhatsApp, separado do Chat Jurídico.
//
// Conversão 100% da página AssistenteHorus do APP.PRIME, rota
// /assistente-horus: onboarding animado com pergunta de nome, hero com a
// coruja oficial, Falar com Horus, Ligar para o Horus em chamada ao vivo,
// selo de verificação, capacidades Texto, Áudio, PDF e Imagem com trava
// Premium, abas Início, Funções, Alertas e Ajustes, verificação com DDI e
// código de 6 dígitos na função horus com fn verify, preferências de
// alerta, realtime do vínculo e status lido de horus_whatsapp_users,
// profiles e horus_user_stats. O verde WhatsApp vive só nesta tela.
import 'registro_erros.dart';
import 'tema_estudos.dart'
    show
        AssinaturaRelogioEstudos,
        BotaoVoltarEstudos,
        RelogioCompartilhadoEstudos;

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'captura_audio.dart';
import 'design_vacatio.dart' show PesoNormalSemNegritoForcadoEstudos;
import 'horus_modelos.dart';
import 'motion_cenas_estudos.dart';
export 'horus_modelos.dart';
import 'conta_planos.dart' show TelaPlanosVacatio;
import 'professor.dart'
    show
        CriarSessaoProfessor,
        FalaProfessor,
        SessaoProfessor,
        StatusProfessorLive,
        TokenProfessor,
        criarSessaoProfessorLive,
        prepararVozProfessorNoToque;

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _secundario = Color(0xFF242424);
const _muted = Color(0xFF9E9E9E);
const _borda = Color(0xFF444852);
const _margem = 16.0;

// Verde WhatsApp, só do Horus.
const verdeWhatsAppHorus = Color(0xFF25D366);
const _verdeEscuro = Color(0xFF128C7E);
const _verdeTexto = Color(0xFF6EE7B7);

/// Número e mensagem reais da página AssistenteHorus.
const numeroWhatsAppHorus = '5511914910906';
const mensagemWhatsAppHorus =
    'Olá Horus! Preciso da sua ajuda com uma dúvida jurídica.';

/// Mesma chave de cache do real, para não piscar o selo Verificado.
const chaveCacheStatusHorus = 'horus:status-cache:v2';
const chaveOnboardingHorus = 'horus_onboarding_done_v1';
const chaveCapacidadesHorus = 'horus_capabilities_v1';
const _amareloPrime = Color(0xFFF5C518);

/// Limites do PDF no Horus, regra 544. Um PDF por vez, ate 20 MB e
/// 100 paginas. Plano ativo: 10 PDFs por dia. Teste curto: 1 PDF.
/// Quem barra e o servidor do Horus no WhatsApp, o aplicativo so
/// espelha os numeros aqui e em teste, sem inventar trava local
/// que contaria diferente do servidor.
/// O servidor converte para Markdown limpo, fatia por titulo e busca
/// so o trecho relevante, nunca manda o PDF bruto ao modelo.
const limitePdfHorusBytes = 20 * 1024 * 1024;
const limitePdfHorusPaginas = 100;
const limitePdfHorusDiaPlano = 10;
const limitePdfHorusTeste = 1;
const duracaoTesteHorus = Duration(days: 3);

enum DecisaoHorus { planoAtivo, testeValido, testeAcabou, semPlano }

DecisaoHorus decisaoAcessoHorus({
  required bool planoAtivo,
  required DateTime? primeiroContato,
  required DateTime agora,
}) {
  if (planoAtivo) return DecisaoHorus.planoAtivo;
  if (primeiroContato == null) return DecisaoHorus.semPlano;
  return agora.isBefore(primeiroContato.add(duracaoTesteHorus))
      ? DecisaoHorus.testeValido
      : DecisaoHorus.testeAcabou;
}

const mensagemTesteAcabouHorus =
    'Seu tempo de teste com o Horus acabou. Para continuar tirando '
    'duvidas por texto, audio, PDF e imagem, faca seu cadastro e '
    'ative um plano no Estudos Juridicos. Se precisar de ajuda com '
    'a conta, fale com o suporte pelo aplicativo.';

bool pdfDentroLimiteHorus({required int bytes, required int paginas}) =>
    bytes > 0 &&
    bytes <= limitePdfHorusBytes &&
    paginas > 0 &&
    paginas <= limitePdfHorusPaginas;

class HorusException implements Exception {
  const HorusException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Preferências de alerta reais, coluna notif_prefs.
const chavesAlertasHorus = <String>[
  'radar_leis',
  'boletim_juridico',
  'boletim_leis',
  'blog_novos_posts',
  'app_atualizacoes',
  'artigo_favorito',
];

class InfoHorus {
  const InfoHorus(this.titulo, this.descricao, this.icone, this.cor);
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color cor;
}

/// Funções reais da aba Funções.
const funcoesHorus = <InfoHorus>[
  InfoHorus(
    'Enviar mensagem',
    'Mande qualquer dúvida por texto no WhatsApp e receba resposta na hora.',
    Icons.send,
    Color(0xFF34D399),
  ),
  InfoHorus(
    'Áudio por voz',
    'Grave um áudio explicando sua dúvida. O Horus entende e responde em áudio também.',
    Icons.mic,
    Color(0xFF38BDF8),
  ),
  InfoHorus(
    'Ler PDF',
    'Envie 1 PDF por vez, ate 20 MB e 100 paginas, e peca resumo, correcao ou explicacao.',
    Icons.description_outlined,
    Color(0xFFFB7185),
  ),
  InfoHorus(
    'Ler imagem',
    'Envie foto do caderno, prova ou documento, ele lê e comenta.',
    Icons.image_outlined,
    Color(0xFFA78BFA),
  ),
  InfoHorus(
    'Dúvidas jurídicas',
    'Explica artigos, súmulas, jurisprudência e conceitos de forma simples.',
    Icons.gavel,
    Color(0xFFFBBF24),
  ),
  InfoHorus(
    'Explicar lição',
    'Peça explicação passo a passo de qualquer conteúdo que estiver estudando.',
    Icons.menu_book_outlined,
    Color(0xFF22D3EE),
  ),
];

/// Alertas reais da aba Alertas, com a chave de notif_prefs no título
/// interno da lista paralela chavesAlertasHorus, mesma ordem.
const alertasHorus = <InfoHorus>[
  InfoHorus(
    'Radar de Leis',
    'Novas leis e decretos publicados no DOU.',
    Icons.radio,
    Color(0xFFA78BFA),
  ),
  InfoHorus(
    'Boletim jurídico diário',
    'Resumo diário das principais notícias do Direito.',
    Icons.newspaper_outlined,
    Color(0xFF38BDF8),
  ),
  InfoHorus(
    'Boletim de leis diárias',
    'Boletim em vídeo das leis publicadas no dia.',
    Icons.gavel,
    Color(0xFFFBBF24),
  ),
  InfoHorus(
    'Novos artigos do blog',
    'Aviso sempre que um novo post for publicado.',
    Icons.menu_book_outlined,
    Color(0xFF22D3EE),
  ),
  InfoHorus(
    'Atualizações do aplicativo',
    'Novidades, novas versões e melhorias.',
    Icons.rocket_launch_outlined,
    Color(0xFF34D399),
  ),
  InfoHorus(
    'Mudança em artigo favorito',
    'Quando um artigo que você favoritou for alterado.',
    Icons.star_outline,
    Color(0xFFFB7185),
  ),
];

/// Capacidades do Início do APP.PRIME, com trava Premium igual ao real.
class CapacidadeHorus {
  const CapacidadeHorus(
    this.chave,
    this.rotulo,
    this.descricao,
    this.icone,
    this.cor,
    this.premium,
  );
  final String chave;
  final String rotulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final bool premium;
}

const capacidadesHorus = <CapacidadeHorus>[
  CapacidadeHorus(
    'texto',
    'Texto',
    'Receber e responder mensagens de texto no WhatsApp.',
    Icons.text_fields,
    Color(0xFF0EA5E9),
    false,
  ),
  CapacidadeHorus(
    'audio',
    'Áudio',
    'Transcrever e entender áudios enviados no WhatsApp.',
    Icons.mic,
    Color(0xFF22C55E),
    true,
  ),
  CapacidadeHorus(
    'pdf',
    'PDF',
    'Ler e analisar arquivos PDF enviados no chat.',
    Icons.description_outlined,
    Color(0xFFEC4899),
    true,
  ),
  CapacidadeHorus(
    'imagem',
    'Imagem',
    'Interpretar fotos, prints e documentos por imagem.',
    Icons.image_outlined,
    Color(0xFF8B5CF6),
    true,
  ),
];

const capacidadesPadraoHorus = <String, bool>{
  'texto': true,
  'audio': false,
  'pdf': false,
  'imagem': false,
};

class PaisHorus {
  const PaisHorus(
    this.nome,
    this.codigo,
    this.ddi,
    this.bandeira,
    this.exemplo,
  );
  final String nome;
  final String codigo;
  final String ddi;
  final String bandeira;
  final String exemplo;
}

/// Mesmos 17 países da folha de verificação do APP.PRIME.
const paisesHorus = <PaisHorus>[
  PaisHorus('Brasil', 'BR', '+55', '🇧🇷', '(11) 99999-9999'),
  PaisHorus('Portugal', 'PT', '+351', '🇵🇹', '912 345 678'),
  PaisHorus('Estados Unidos', 'US', '+1', '🇺🇸', '(555) 123-4567'),
  PaisHorus('Angola', 'AO', '+244', '🇦🇴', '923 000 000'),
  PaisHorus('Moçambique', 'MZ', '+258', '🇲🇿', '84 000 0000'),
  PaisHorus('Cabo Verde', 'CV', '+238', '🇨🇻', '990 0000'),
  PaisHorus('Espanha', 'ES', '+34', '🇪🇸', '600 00 00 00'),
  PaisHorus('Itália', 'IT', '+39', '🇮🇹', '300 000 0000'),
  PaisHorus('França', 'FR', '+33', '🇫🇷', '06 00 00 00 00'),
  PaisHorus('Reino Unido', 'GB', '+44', '🇬🇧', '7911 000000'),
  PaisHorus('Alemanha', 'DE', '+49', '🇩🇪', '151 0000000'),
  PaisHorus('Argentina', 'AR', '+54', '🇦🇷', '11 0000-0000'),
  PaisHorus('Paraguai', 'PY', '+595', '🇵🇾', '981 000000'),
  PaisHorus('Uruguai', 'UY', '+598', '🇺🇾', '99 000 000'),
  PaisHorus('Chile', 'CL', '+56', '🇨🇱', '9 0000 0000'),
  PaisHorus('Colômbia', 'CO', '+57', '🇨🇴', '300 000 0000'),
  PaisHorus('Japão', 'JP', '+81', '🇯🇵', '90-0000-0000'),
];

String normalizarTelefoneBr(String valor) =>
    valor.replaceAll(RegExp(r'\D'), '');

/// Máscara brasileira igual à folha de verificação do real.
String mascaraTelefoneBr(String valor) {
  final d = normalizarTelefoneBr(valor);
  final cortado = d.length > 11 ? d.substring(0, 11) : d;
  if (cortado.length <= 2) return cortado;
  if (cortado.length <= 7) {
    return '(${cortado.substring(0, 2)}) ${cortado.substring(2)}';
  }
  return '(${cortado.substring(0, 2)}) ${cortado.substring(2, 7)}-${cortado.substring(7)}';
}

class StatusHorus {
  const StatusHorus({
    required this.logado,
    this.nomePerfil = '',
    this.telefone,
    this.verificadoEm,
    this.nomePreferido,
    this.apelido,
    this.apelidoAtivo = false,
    this.alertas = const {},
    this.optInLeis = true,
    this.optInBlog = true,
    this.optInLembretes = true,
    this.premium,
    this.planoAtual,
    this.totalQuestoes,
    this.diasStreak,
    this.materiaMaisEstudada,
    this.erro,
    this.usuarioId,
    this.email,
    this.onboardingConcluido = true,
  });

  final bool logado;
  final String nomePerfil;
  final String? telefone;
  final String? verificadoEm;
  final String? nomePreferido;
  final String? apelido;
  final bool apelidoAtivo;
  final Map<String, bool> alertas;
  final bool optInLeis;
  final bool optInBlog;
  final bool optInLembretes;
  final bool? premium;
  final String? planoAtual;
  final int? totalQuestoes;
  final int? diasStreak;
  final String? materiaMaisEstudada;

  /// Erro honesto ao ler a base, sem derrubar a tela.
  final String? erro;
  final String? usuarioId;
  final String? email;
  final bool onboardingConcluido;

  bool get verificado => verificadoEm != null && verificadoEm!.isNotEmpty;
  bool get vinculado => telefone != null && telefone!.isNotEmpty;

  String get ultimosDigitos {
    final t = telefone ?? '';
    return t.length >= 4 ? t.substring(t.length - 4) : t;
  }

  String get nomeExibicao {
    if (apelidoAtivo && (apelido ?? '').trim().isNotEmpty) {
      return apelido!.trim();
    }
    if ((nomePreferido ?? '').trim().isNotEmpty) {
      return nomePreferido!.trim();
    }
    return nomePerfil.trim();
  }

  bool alertaAtivo(String chave) => alertas[chave] ?? true;

  StatusHorus copiarCom({
    Map<String, bool>? alertas,
    bool? optInLeis,
    bool? optInBlog,
    bool? optInLembretes,
    bool? onboardingConcluido,
  }) {
    return StatusHorus(
      logado: logado,
      nomePerfil: nomePerfil,
      telefone: telefone,
      verificadoEm: verificadoEm,
      nomePreferido: nomePreferido,
      apelido: apelido,
      apelidoAtivo: apelidoAtivo,
      alertas: alertas ?? this.alertas,
      optInLeis: optInLeis ?? this.optInLeis,
      optInBlog: optInBlog ?? this.optInBlog,
      optInLembretes: optInLembretes ?? this.optInLembretes,
      premium: premium,
      planoAtual: planoAtual,
      totalQuestoes: totalQuestoes,
      diasStreak: diasStreak,
      materiaMaisEstudada: materiaMaisEstudada,
      erro: erro,
      usuarioId: usuarioId,
      email: email,
      onboardingConcluido: onboardingConcluido ?? this.onboardingConcluido,
    );
  }

  Map<String, dynamic> toJson() => {
    'logado': logado,
    'nomePerfil': nomePerfil,
    'telefone': telefone,
    'verificadoEm': verificadoEm,
    'nomePreferido': nomePreferido,
    'apelido': apelido,
    'apelidoAtivo': apelidoAtivo,
    'alertas': alertas,
    'optInLeis': optInLeis,
    'optInBlog': optInBlog,
    'optInLembretes': optInLembretes,
    'premium': premium,
    'planoAtual': planoAtual,
    'totalQuestoes': totalQuestoes,
    'diasStreak': diasStreak,
    'materiaMaisEstudada': materiaMaisEstudada,
    'usuarioId': usuarioId,
    'email': email,
    'onboardingConcluido': onboardingConcluido,
  };

  static StatusHorus? deJson(Object? v) {
    if (v is! Map) return null;
    final alertas = <String, bool>{};
    final bruto = v['alertas'];
    if (bruto is Map) {
      bruto.forEach((k, valor) {
        if (valor is bool) alertas['$k'] = valor;
      });
    }
    return StatusHorus(
      logado: v['logado'] == true,
      nomePerfil: '${v['nomePerfil'] ?? ''}',
      telefone: v['telefone']?.toString(),
      verificadoEm: v['verificadoEm']?.toString(),
      nomePreferido: v['nomePreferido']?.toString(),
      apelido: v['apelido']?.toString(),
      apelidoAtivo: v['apelidoAtivo'] == true,
      alertas: alertas,
      optInLeis: v['optInLeis'] != false,
      optInBlog: v['optInBlog'] != false,
      optInLembretes: v['optInLembretes'] != false,
      premium: v['premium'] is bool ? v['premium'] as bool : null,
      planoAtual: v['planoAtual']?.toString(),
      totalQuestoes: (v['totalQuestoes'] as num?)?.toInt(),
      diasStreak: (v['diasStreak'] as num?)?.toInt(),
      materiaMaisEstudada: v['materiaMaisEstudada']?.toString(),
      usuarioId: v['usuarioId']?.toString(),
      email: v['email']?.toString(),
      onboardingConcluido: v['onboardingConcluido'] != false,
    );
  }
}

/// Contrato do Horus, injetável para teste. A implementação padrão fala
/// com o Supabase da VPS e tolera erro sem derrubar a tela.
abstract class ServicoHorus {
  Future<StatusHorus> carregar();
  Future<void> enviarCodigo(String telefoneDigitos);

  /// True quando o número foi transferido de outra conta, igual ao
  /// retorno transferred da função horus do APP.PRIME.
  Future<bool> confirmarCodigo(String telefoneDigitos, String codigo);
  Future<void> desvincular();
  Future<void> salvarAlertas(Map<String, bool> alertas);
  Future<void> salvarOptIn(String chave, bool valor);
  Future<void> salvarNome(String nome, String? telefoneE164);

  /// Nome do sucesso da verificação: só espelhos do Horus, sem tocar
  /// no display_name do perfil, igual ao APP.PRIME.
  Future<void> salvarNomeVerificacao(String nome, String telefoneE164);
  Future<void> salvarApelido(String apelido, bool ativo);
  Future<void> concluirOnboarding(String? nome);
}


/// Escolhe o vinculo certo entre linha propria e linha ligada da conta
/// antiga, regra 690: verificada primeiro, verified_at mais recente.
Map<String, dynamic>? escolherVinculoHorus(List<dynamic> linhas) {
  final mapas = linhas.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  if (mapas.isEmpty) return null;
  mapas.sort((a, b) {
    final av = '${a['verified_at'] ?? ''}';
    final bv = '${b['verified_at'] ?? ''}';
    if ((av.isEmpty) != (bv.isEmpty)) return av.isEmpty ? 1 : -1;
    return bv.compareTo(av);
  });
  return mapas.first;
}

bool cacheHorusDaConta(StatusHorus? cache, String? usuarioId) =>
    cache != null && usuarioId != null && cache.usuarioId == usuarioId;

class ServicoHorusSupabase implements ServicoHorus {
  SupabaseClient get _db => Supabase.instance.client;
  User? get _usuario =>
      supabaseAnonKeyVacatio.isEmpty ? null : _db.auth.currentUser;

  void _exigeSessao() {
    if (supabaseAnonKeyVacatio.isEmpty) {
      throw const HorusException(
        'A chave pública do Supabase não entrou nesta build.',
      );
    }
    if (_usuario == null) {
      throw const HorusException('Entre na sua conta primeiro.');
    }
  }

  Future<Map<String, dynamic>> _invocarVerificacao(
    Map<String, dynamic> corpo,
    String erroPadrao,
  ) async {
    _exigeSessao();
    try {
      // Contrato real do APP.PRIME: uma função horus, roteada por fn.
      // Chamar horus-verify mantém 404 no Supabase Estudos.
      final res = await _db.functions
          .invoke('horus', body: {'fn': 'verify', ...corpo})
          .timeout(const Duration(seconds: 30));
      final dados = res.data;
      if (dados is Map && dados['error'] != null) {
        throw HorusException('${dados['error']}');
      }
      return dados is Map
          ? Map<String, dynamic>.from(dados)
          : <String, dynamic>{};
    } on HorusException {
      rethrow;
    } on FunctionException catch (e) {
      if (e.status == 404) {
        throw const HorusException(
          'A função do Horus ainda não está publicada no servidor. Tente de novo mais tarde.',
        );
      }
      throw HorusException(erroPadrao);
    } catch (_) {
      throw HorusException(erroPadrao);
    }
  }

  bool _premiumPerfil(Map<String, dynamic>? perfil, String? email) {
    final e = (email ?? '').trim().toLowerCase();
    if (const {
      'wn7corporation@gmail.com',
      'wn7juridico@gmail.com',
    }.contains(e)) {
      return true;
    }
    final bruto = perfil?['is_premium'];
    if (bruto == true ||
        bruto == 1 ||
        const {
          'true',
          't',
          '1',
          'sim',
          'yes',
        }.contains(bruto?.toString().trim().toLowerCase())) {
      return true;
    }
    final plano = '${perfil?['plano'] ?? ''}'.trim().toLowerCase();
    if (plano.isEmpty ||
        plano.contains('gratu') ||
        plano.contains('free') ||
        plano.contains('basic') ||
        plano.contains('básic') ||
        plano.contains('cancel') ||
        plano.contains('expir') ||
        plano.contains('vencid')) {
      return false;
    }
    return plano.contains('vital') ||
        plano.contains('lifetime') ||
        plano.contains('anual') ||
        plano.contains('annual') ||
        plano.contains('mensal') ||
        plano.contains('monthly') ||
        plano.contains('premium') ||
        plano == 'pro';
  }

  Future<bool> _premiumAssinatura(String usuarioId) async {
    final agora = DateTime.now().toUtc().toIso8601String();
    Future<bool> ativa(String tabela, List<String> status) async {
      try {
        final linhas = await _db
            .from(tabela)
            .select('status, expires_at')
            .eq('user_id', usuarioId)
            .inFilter('status', status)
            .or('expires_at.is.null,expires_at.gt.$agora')
            .limit(1)
            .timeout(const Duration(seconds: 12));
        return linhas.isNotEmpty;
      } catch (_) {
        return false;
      }
    }

    final fontes = await Future.wait([
      ativa('assinaturas', const [
        'ACTIVE',
        'active',
        'CONFIRMED',
        'confirmed',
        'RECEIVED',
        'received',
        'PAID',
        'paid',
        'TRIALING',
        'trialing',
      ]),
      ativa('play_subscriptions', const [
        'SUBSCRIPTION_STATE_ACTIVE',
        'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
      ]),
      ativa('apple_subscriptions', const ['active', 'in_grace']),
    ]);
    return fontes.any((f) => f);
  }

  @override
  Future<StatusHorus> carregar() async {
    final usuario = _usuario;
    if (usuario == null) return const StatusHorus(logado: false);
    try {
      // Vinculo, perfil e estatisticas em paralelo: em fila
      // somavam tres idas a rede na abertura, com a previa do
      // cache esperando atras.
      Future<Map<String, dynamic>?> buscarVinculo() async {
        try {
          final linhas = await _db
              .from('horus_whatsapp_users')
              .select(
                'id, user_id, linked_user_id, phone_e164, verified_at, display_name, nome_preferido, apelido, apelido_ativo, notif_prefs, opt_in_leis, opt_in_blog, opt_in_lembretes',
              )
              .or('user_id.eq.${usuario.id},linked_user_id.eq.${usuario.id}')
              .limit(5)
              .timeout(const Duration(seconds: 12));
          return escolherVinculoHorus(linhas);
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'horus');
          return null;
        }
      }
      Future<Map<String, dynamic>?> buscarPerfil() async {
        try {
          return await _db
              .from('profiles')
              .select('display_name, is_premium, plano, horus_onboarded_at')
              .eq('id', usuario.id)
              .maybeSingle()
              .timeout(const Duration(seconds: 12));
        } catch (_) {
          try {
            return await _db
                .from('profiles')
                .select('display_name, is_premium, plano')
                .eq('id', usuario.id)
                .maybeSingle()
                .timeout(const Duration(seconds: 12));
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'horus');
            return null;
          }
        }
      }

      Future<Map<String, dynamic>?> buscarStats() async {
        try {
          return await _db
              .from('horus_user_stats')
              .select(
                'nome_preferido, plano_atual, total_questoes_respondidas, dias_streak_estudo, materia_mais_estudada_7d',
              )
              .eq('user_id', usuario.id)
              .maybeSingle()
              .timeout(const Duration(seconds: 12));
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'horus');
          return null;
        }
      }

      final resultados = await Future.wait([
        buscarVinculo(),
        buscarPerfil(),
        buscarStats(),
      ]);
      final vinculo = resultados[0];
      final perfil = resultados[1];
      final stats = resultados[2];
      final alertas = <String, bool>{};
      final prefs = vinculo?['notif_prefs'];
      if (prefs is Map) {
        for (final chave in chavesAlertasHorus) {
          if (prefs[chave] is bool) alertas[chave] = prefs[chave] as bool;
        }
      }
      return StatusHorus(
        logado: true,
        nomePerfil: '${perfil?['display_name'] ?? ''}'.trim(),
        telefone: vinculo?['phone_e164']?.toString(),
        verificadoEm: vinculo?['verified_at']?.toString(),
        nomePreferido:
            vinculo?['nome_preferido']?.toString() ??
            vinculo?['display_name']?.toString() ??
            stats?['nome_preferido']?.toString(),
        apelido: vinculo?['apelido']?.toString(),
        apelidoAtivo: vinculo?['apelido_ativo'] == true,
        alertas: alertas,
        optInLeis: vinculo?['opt_in_leis'] != false,
        optInBlog: vinculo?['opt_in_blog'] != false,
        optInLembretes: vinculo?['opt_in_lembretes'] != false,
        premium:
            _premiumPerfil(perfil, usuario.email) ||
            await _premiumAssinatura(usuario.id),
        planoAtual: stats?['plano_atual']?.toString(),
        totalQuestoes: (stats?['total_questoes_respondidas'] as num?)?.toInt(),
        diasStreak: (stats?['dias_streak_estudo'] as num?)?.toInt(),
        materiaMaisEstudada: stats?['materia_mais_estudada_7d']?.toString(),
        usuarioId: usuario.id,
        email: usuario.email,
        onboardingConcluido: perfil?['horus_onboarded_at'] != null,
      );
    } catch (_) {
      return StatusHorus(
        logado: true,
        usuarioId: usuario.id,
        email: usuario.email,
        erro: 'Não consegui conferir seu vínculo agora. Toque em atualizar para tentar de novo.',
      );
    }
  }

  Future<String?> _idVinculoHorus() async {
    final usuario = _usuario;
    if (usuario == null) return null;
    final linhas = await _db
        .from('horus_whatsapp_users')
        .select('id, verified_at')
        .or('user_id.eq.${usuario.id},linked_user_id.eq.${usuario.id}')
        .limit(5)
        .timeout(const Duration(seconds: 12));
    return escolherVinculoHorus(linhas)?['id']?.toString();
  }

  @override
  Future<void> enviarCodigo(String telefoneDigitos) async {
    await _invocarVerificacao({
      'action': 'start',
      'phone': telefoneDigitos,
    }, 'Não foi possível enviar o código. Confira o número e tente de novo.');
  }

  @override
  Future<bool> confirmarCodigo(String telefoneDigitos, String codigo) async {
    final dados = await _invocarVerificacao({
      'action': 'confirm',
      'phone': telefoneDigitos,
      'code': codigo,
    }, 'Código incorreto ou expirado. Confira e tente de novo.');
    return dados['transferred'] == true;
  }

  @override
  Future<void> desvincular() async {
    await _invocarVerificacao({
      'action': 'unlink',
    }, 'Não consegui desvincular agora.');
  }

  @override
  Future<void> salvarOptIn(String chave, bool valor) async {
    await _invocarVerificacao({
      'action': 'update_prefs',
      chave: valor,
    }, 'Não deu para salvar essa preferência agora.');
  }

  @override
  Future<void> salvarAlertas(Map<String, bool> alertas) async {
    _exigeSessao();
    try {
      final vinculoId = await _idVinculoHorus();
      if (vinculoId == null) throw const HorusException('sem vinculo');
      await _db
          .from('horus_whatsapp_users')
          .update({'notif_prefs': alertas})
          .eq('id', vinculoId)
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      throw const HorusException('Não deu para salvar os alertas agora.');
    }
  }

  @override
  Future<void> salvarNome(String nome, String? telefoneE164) async {
    _exigeSessao();
    final usuario = _usuario!;
    var salvouPerfil = false;
    try {
      await _db
          .from('profiles')
          .update({'display_name': nome})
          .eq('id', usuario.id)
          .timeout(const Duration(seconds: 12));
      salvouPerfil = true;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
    // Espelhos do Horus, tolerantes como no real.
    try {
      final vinculoId = await _idVinculoHorus();
      if (vinculoId != null) {
        await _db
            .from('horus_whatsapp_users')
            .update({'nome_preferido': nome})
            .eq('id', vinculoId)
            .timeout(const Duration(seconds: 12));
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
    if (telefoneE164 != null && telefoneE164.isNotEmpty) {
      try {
        await _db
            .from('horus_user_stats')
            .update({'nome_preferido': nome})
            .eq('telefone', telefoneE164)
            .timeout(const Duration(seconds: 12));
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'horus');
      }
    }
    if (!salvouPerfil) {
      throw const HorusException('Não deu para salvar seu nome agora.');
    }
  }

  @override
  Future<void> salvarApelido(String apelido, bool ativo) async {
    _exigeSessao();
    try {
      final vinculoId = await _idVinculoHorus();
      if (vinculoId == null) throw const HorusException('sem vinculo');
      await _db
          .from('horus_whatsapp_users')
          .update({
            'apelido': apelido.isEmpty ? null : apelido,
            'apelido_ativo': ativo && apelido.isNotEmpty,
          })
          .eq('id', vinculoId)
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      throw const HorusException('Não deu para salvar o apelido agora.');
    }
  }

  @override
  Future<void> salvarNomeVerificacao(String nome, String telefoneE164) async {
    _exigeSessao();
    try {
      final vinculoId = await _idVinculoHorus();
      if (vinculoId != null) {
        await _db
            .from('horus_whatsapp_users')
            .update({'nome_preferido': nome})
            .eq('id', vinculoId)
            .timeout(const Duration(seconds: 12));
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
    try {
      await _db
          .from('horus_user_stats')
          .update({'nome_preferido': nome})
          .eq('telefone', telefoneE164)
          .timeout(const Duration(seconds: 12));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
  }

  @override
  Future<void> concluirOnboarding(String? nome) async {
    _exigeSessao();
    final limpo = (nome ?? '').trim();
    try {
      await _db
          .from('profiles')
          .update({
            'horus_onboarded_at': DateTime.now().toUtc().toIso8601String(),
            if (limpo.isNotEmpty) 'display_name': limpo,
          })
          .eq('id', _usuario!.id)
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      // Coluna ainda sem migration não prende a pessoa no onboarding.
      // A prova local em horus_onboarding_done_v1 continua valendo.
    }
    if (limpo.isNotEmpty) {
      try {
        final vinculoId = await _idVinculoHorus();
        if (vinculoId != null) {
          await _db
              .from('horus_whatsapp_users')
              .update({'nome_preferido': limpo})
              .eq('id', vinculoId)
              .timeout(const Duration(seconds: 12));
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'horus');
      }
    }
  }
}

/// Token efêmero da ligação do Horus, função horus-live-token do
/// APP.PRIME. Nenhuma chave entra no aplicativo e nenhum teste chama
/// esta função, para não gastar cota de voz.
Future<TokenProfessor> obterTokenLigacaoHorus(String primeiroNome) async {
  if (supabaseAnonKeyVacatio.isEmpty) {
    throw const HorusException(
      'A chave pública do Supabase não entrou nesta build.',
    );
  }
  final cliente = Supabase.instance.client;
  final sessao = cliente.auth.currentSession;
  if (sessao == null) {
    throw const HorusException('Entre na sua conta para ligar para o Horus.');
  }
  try {
    final res = await cliente.functions
        .invoke(
          'horus-live-token',
          body: {'userName': primeiroNome},
          headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
        )
        .timeout(const Duration(seconds: 12));
    return TokenProfessor.deJson(res.data);
  } on FunctionException catch (e) {
    if (e.status == 404) {
      throw const HorusException(
        'A função de ligação do Horus ainda não está publicada no servidor.',
      );
    }
    if (e.status == 403) {
      throw const HorusException(
        'A ligação com o Horus é um recurso Premium. Verifique seu WhatsApp e seu plano.',
      );
    }
    if (e.status == 429) {
      throw const HorusException(
        'Você atingiu o limite de ligações de hoje. Tente de novo amanhã.',
      );
    }
    throw const HorusException(
      'Não foi possível autorizar a ligação com o Horus.',
    );
  } catch (e) {
    if (e is HorusException) rethrow;
    throw const HorusException(
      'A conexão demorou muito. Verifique a internet.',
    );
  }
}

/// Tela própria do Horus no WhatsApp. Verde WhatsApp só aqui, separada
/// do Chat Jurídico, que é conversa dentro do aplicativo.
class TelaHorus extends StatefulWidget {
  const TelaHorus({
    super.key,
    this.abaInicial = AbaHorus.inicio,
    this.onVoltar,
    this.servico,
    this.onAbrirPremium,
    this.obterTokenLigacao,
    this.criarSessaoLigacao,
  });

  final AbaHorus abaInicial;
  final VoidCallback? onVoltar;

  /// Injetável para teste. Sem ele, usa Supabase de verdade.
  final ServicoHorus? servico;
  final VoidCallback? onAbrirPremium;

  /// Injetáveis para teste da ligação, sem gastar cota de voz.
  final Future<TokenProfessor> Function(String primeiroNome)? obterTokenLigacao;
  final CriarSessaoProfessor? criarSessaoLigacao;

  @override
  State<TelaHorus> createState() => _TelaHorusState();
}

class _TelaHorusState extends State<TelaHorus> {
  late AbaHorus _aba = widget.abaInicial;
  StatusHorus? _status;
  bool _carregando = true;
  bool _querWhatsApp = false;
  String? _salvandoChave;
  Map<String, bool> _capacidades = {...capacidadesPadraoHorus};
  bool _onboardingLocalConcluido = true;
  bool _mostrarOnboarding = false;
  RealtimeChannel? _canalVinculo;
  String? _canalUsuarioId;

  ServicoHorus get _servico => widget.servico ?? ServicoHorusSupabase();
  bool get _verificado => _status?.verificado ?? false;

  static const _titulos = {
    AbaHorus.inicio: 'Assistente Horus',
    AbaHorus.funcoes: 'Funções',
    AbaHorus.alertas: 'Notificações',
    AbaHorus.ajustes: 'Ajustes',
  };

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  @override
  void dispose() {
    final canal = _canalVinculo;
    if (canal != null) {
      try {
        Supabase.instance.client.removeChannel(canal);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'horus');
      }
    }
    super.dispose();
  }

  void _ligarRealtime(StatusHorus status) {
    if (widget.servico != null || supabaseAnonKeyVacatio.isEmpty) return;
    final usuarioId = status.usuarioId;
    if (usuarioId == null || usuarioId.isEmpty) return;
    if (_canalUsuarioId == usuarioId && _canalVinculo != null) return;
    final antigo = _canalVinculo;
    if (antigo != null) {
      try {
        Supabase.instance.client.removeChannel(antigo);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'horus');
      }
    }
    _canalUsuarioId = usuarioId;
    _canalVinculo = Supabase.instance.client
        .channel('horus-whatsapp-user-$usuarioId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'horus_whatsapp_users',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: usuarioId,
          ),
          callback: (_) async {
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove(chaveCacheStatusHorus);
            } catch (erro, stack) {
              registrarErroEstudos(erro, stack, 'horus');
            }
            if (mounted) await _recarregar();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'horus_whatsapp_users',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'linked_user_id',
            value: usuarioId,
          ),
          callback: (_) async {
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove(chaveCacheStatusHorus);
            } catch (erro, stack) {
              registrarErroEstudos(erro, stack, 'horus');
            }
            if (mounted) await _recarregar();
          },
        )
        .subscribe();
  }

  Future<void> _iniciar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _onboardingLocalConcluido = prefs.getString(chaveOnboardingHorus) == '1';
      final capsBruto = prefs.getString(chaveCapacidadesHorus);
      if (capsBruto != null && capsBruto.isNotEmpty) {
        final caps = jsonDecode(capsBruto);
        if (caps is Map) {
          _capacidades = {
            for (final c in capacidadesHorus)
              c.chave: caps[c.chave] is bool
                  ? caps[c.chave] as bool
                  : capacidadesPadraoHorus[c.chave]!,
          };
        }
      }
      final bruto = prefs.getString(chaveCacheStatusHorus);
      if (bruto != null && bruto.isNotEmpty) {
        final cache = StatusHorus.deJson(jsonDecode(bruto));
        String? contaAtual;
        try {
          contaAtual = Supabase.instance.client.auth.currentUser?.id;
        } catch (_) {}
        if (cacheHorusDaConta(cache, contaAtual) && mounted) {
          setState(() {
            _status = cache;
            _carregando = false;
          });
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
    await _recarregar();
  }

  Future<void> _recarregar() async {
    if (_status == null && mounted) setState(() => _carregando = true);
    try {
      final status = await _servico.carregar();
      if (!mounted) return;
      setState(() {
        _status = status;
        _carregando = false;
        _mostrarOnboarding =
            status.logado &&
            !status.onboardingConcluido &&
            !_onboardingLocalConcluido;
      });
      _ligarRealtime(status);
      try {
        final prefs = await SharedPreferences.getInstance();
        if (status.erro == null) {
          await prefs.setString(
            chaveCacheStatusHorus,
            jsonEncode(status.toJson()),
          );
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'horus');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _status ??= const StatusHorus(
          logado: false,
          erro: 'Não consegui conferir seu vínculo agora.',
        );
      });
    }
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _abrirWhatsApp() async {
    final uri = Uri.parse(
      'https://wa.me/$numeroWhatsAppHorus?text=${Uri.encodeComponent(mensagemWhatsAppHorus)}',
    );
    try {
      final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!abriu && mounted) {
        _aviso('Não consegui abrir o WhatsApp neste aparelho.');
      }
    } catch (_) {
      if (mounted) _aviso('Não consegui abrir o WhatsApp neste aparelho.');
    }
  }

  void _falarComHorus() {
    if (!_verificado) {
      _querWhatsApp = true;
      _aviso('Vamos verificar seu número primeiro');
      _abrirVerificacao();
      return;
    }
    _abrirWhatsApp();
  }

  Future<void> _ligarParaHorus() async {
    if (!_verificado) {
      _abrirVerificacao();
      return;
    }
    // Desbloqueia a voz no toque da ligacao, igual ao Professor.
    prepararVozProfessorNoToque();
    final nome = _status?.nomeExibicao ?? '';
    final primeiroNome = nome.trim().isEmpty
        ? 'você'
        : nome.trim().split(' ').first;
    await Navigator.of(context).push(
      // Página comum, não diálogo de tela cheia: entra sólida da
      // direita para a esquerda no padrão global, ordem de Mason
      // em 2026-12-19.
      MaterialPageRoute<void>(
        builder: (_) => _TelaLigacaoHorus(
          primeiroNome: primeiroNome,
          obterToken: widget.obterTokenLigacao ?? obterTokenLigacaoHorus,
          criarSessao: widget.criarSessaoLigacao ?? criarSessaoProfessorLive,
          onAbrirPremium: _abrirPremium,
        ),
      ),
    );
  }

  void _abrirPremium() {
    if (widget.onAbrirPremium != null) {
      widget.onAbrirPremium!();
      return;
    }
    // Push direto na tela de Planos. Rota nomeada com o
    // aplicativo aberto montava uma segunda casca inteira.
    Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/assinatura'),
        builder: (_) => const TelaPlanosVacatio(),
      ),
    );
  }

  Future<void> _alternarCapacidade(CapacidadeHorus capacidade) async {
    if (!_verificado) {
      _aviso('Verifique seu WhatsApp primeiro');
      _abrirVerificacao();
      return;
    }
    if (capacidade.premium && _status?.premium != true) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _FolhaPremiumHorus(
          capacidade: capacidade,
          onVerPlanos: () {
            Navigator.of(context).pop();
            _abrirPremium();
          },
        ),
      );
      return;
    }
    setState(() {
      _capacidades = {
        ..._capacidades,
        capacidade.chave: !(_capacidades[capacidade.chave] ?? false),
      };
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chaveCapacidadesHorus, jsonEncode(_capacidades));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
  }

  Future<void> _concluirOnboarding(String? nome) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chaveOnboardingHorus, '1');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
    _onboardingLocalConcluido = true;
    if (mounted) setState(() => _mostrarOnboarding = false);
    try {
      await _servico.concluirOnboarding(nome);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'horus');
    }
    await _recarregar();
  }

  Future<void> _abrirAjustesFolha() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (contextoFolha) => SizedBox(
        height: MediaQuery.sizeOf(contextoFolha).height * .9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  const Icon(Icons.settings_outlined, color: _principal),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Ajustes do Horus',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(contextoFolha).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            const Divider(color: _borda, height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _abas(
                    ativa: AbaHorus.ajustes,
                    onMudar: (aba) {
                      Navigator.of(contextoFolha).pop();
                      setState(() => _aba = aba);
                    },
                  ),
                  const SizedBox(height: 16),
                  _ajustes(naFolha: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _abrirVerificacao() async {
    if (_status != null && !_status!.logado) {
      _aviso('Entre na sua conta para vincular seu WhatsApp ao Horus.');
      _querWhatsApp = false;
      return;
    }
    final status = _status;
    final sugerido = status == null
        ? ''
        : (status.nomePreferido?.trim().isNotEmpty == true
              ? status.nomePreferido!.trim()
              : status.nomePerfil);
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .85),
      builder: (_) => _FolhaVerificacaoHorus(
        servico: _servico,
        nomeSugerido: sugerido,
        onConcluido: () async {
          await _recarregar();
          if (_querWhatsApp && _verificado) {
            _querWhatsApp = false;
            await _abrirWhatsApp();
          }
        },
      ),
    );
  }

  Future<void> _alternarAlerta(String chave, bool valor) async {
    final status = _status;
    if (status == null) return;
    if (!status.vinculado) {
      _aviso('Verifique seu WhatsApp primeiro');
      _abrirVerificacao();
      return;
    }
    final novos = {...status.alertas, chave: valor};
    setState(() {
      _status = status.copiarCom(alertas: novos);
      _salvandoChave = chave;
    });
    try {
      await _servico.salvarAlertas({
        for (final c in chavesAlertasHorus) c: novos[c] ?? true,
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = status);
      _aviso(e is HorusException ? e.mensagem : 'Não deu para salvar');
    } finally {
      if (mounted) setState(() => _salvandoChave = null);
    }
  }

  void _voltar() {
    if (_aba != AbaHorus.inicio) {
      setState(() => _aba = AbaHorus.inicio);
    } else if (widget.onVoltar != null) {
      widget.onVoltar!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      body: Stack(
        children: [
          Column(
            children: [
              _cabecalho(context),
              Expanded(
                child: RefreshIndicator(
                  color: verdeWhatsAppHorus,
                  onRefresh: _recarregar,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: 136 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 512),
                          child: Column(
                            children: [
                              if (_aba != AbaHorus.inicio) ...[
                                _abas(),
                                const SizedBox(height: 16),
                              ],
                              AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 280),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (filho, animacao) =>
                                    FadeTransition(
                                      opacity: animacao,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(.04, 0),
                                          end: Offset.zero,
                                        ).animate(animacao),
                                        child: filho,
                                      ),
                                    ),
                                child: KeyedSubtree(
                                  key: ValueKey(_aba),
                                  child: switch (_aba) {
                                    AbaHorus.inicio => _inicio(),
                                    AbaHorus.funcoes => _funcoes(),
                                    AbaHorus.alertas => _alertas(),
                                    AbaHorus.ajustes => _ajustes(),
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_mostrarOnboarding)
            Positioned.fill(
              child: _OnboardingHorus(
                nomeInicial: _status?.nomePerfil ?? '',
                onConcluir: _concluirOnboarding,
              ),
            ),
        ],
      ),
    );
  }

  Widget _cabecalho(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        8,
        MediaQuery.paddingOf(context).top + 6,
        12,
        6,
      ),
      color: _fundo.withValues(alpha: .92),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512),
          child: Row(
            children: [
              BotaoVoltarEstudos(onPressed: _voltar),
              Expanded(
                child: Text(
                  _titulos[_aba]!,
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Material(
                color: _secundario.withValues(alpha: .8),
                shape: const CircleBorder(side: BorderSide(color: _borda)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _abrirAjustesFolha,
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.settings_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _abas({AbaHorus? ativa, ValueChanged<AbaHorus>? onMudar}) {
    const itens = [
      (AbaHorus.inicio, 'Início', Icons.home_outlined),
      (AbaHorus.funcoes, 'Funções', Icons.gavel),
      (AbaHorus.alertas, 'Alertas', Icons.notifications_outlined),
      (AbaHorus.ajustes, 'Ajustes', Icons.settings_outlined),
    ];
    final atual = ativa ?? _aba;
    final indice = itens.indexWhere((item) => item.$1 == atual);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _margem),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _secundario.withValues(alpha: .75),
          border: Border.all(color: _borda),
          borderRadius: BorderRadius.circular(16),
        ),
        child: LayoutBuilder(
          builder: (context, caixa) {
            final larguraItem = caixa.maxWidth / itens.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: larguraItem * indice,
                  top: 0,
                  bottom: 0,
                  width: larguraItem,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _principal,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final (aba, rotulo, icone) in itens)
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            if (onMudar != null) {
                              onMudar(aba);
                            } else {
                              setState(() => _aba = aba);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  icone,
                                  size: 16,
                                  color: atual == aba ? Colors.white : _muted,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    rotulo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: atual == aba
                                          ? Colors.white
                                          : _muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _inicio() {
    final status = _status;
    final nome = status?.nomeExibicao ?? '';
    final primeiroNome = nome.isEmpty ? '' : nome.split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Altura minima, nao fixa: nome longo, fonte maior ou tela
        // estreita fazem o texto crescer e a pagina rolar, sem
        // estourar a coluna do heroi.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 232),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -40,
                top: 24,
                child: Container(
                  width: 320,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: .20),
                        Colors.white.withValues(alpha: .07),
                        Colors.transparent,
                      ],
                      stops: const [0, .38, .72],
                    ),
                  ),
                ),
              ),
              for (final (esquerda, topo) in const [
                (16.0, 12.0),
                (32.0, 184.0),
                (190.0, 32.0),
              ])
                Positioned(
                  left: esquerda,
                  top: topo,
                  child: Icon(
                    Icons.gavel,
                    size: 20,
                    color: Colors.white.withValues(alpha: .10),
                  ),
                ),
              Positioned(
                right: -12,
                bottom: -40,
                child: Image.asset(
                  'assets/images/horus-owl.webp',
                  width: 160,
                  height: 160,
                  fit: BoxFit.contain,
                  cacheWidth: 480,
                  semanticLabel: 'Horus',
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 140, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ASSISTENTE JURÍDICO',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      primeiroNome.isNotEmpty
                          ? 'Olá, $primeiroNome!'
                          : 'Olá! Eu sou o Horus',
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 34,
                        height: .98,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Seu assistente jurídico 24h no WhatsApp. Tire dúvidas de Direito para seus estudos a qualquer momento, sem fila e sem complicação.',
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.3,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 384),
                child: Column(
                  children: [
                    Material(
                      borderRadius: BorderRadius.circular(999),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [verdeWhatsAppHorus, _verdeEscuro],
                          ),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: verdeWhatsAppHorus.withValues(alpha: .5),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: InkWell(
                          key: const Key('horus-falar'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: _falarComHorus,
                          child: const SizedBox(
                            height: 56,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.chat_bubble,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Falar com Horus',
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const Key('horus-ligar'),
                      onPressed: _ligarParaHorus,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: .05),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: .12),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: const Text(
                        'LIGAR PARA O HORUS',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_carregando && status == null)
                      Container(
                        width: 150,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .06),
                          border: Border.all(color: Colors.white12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      )
                    else if (_verificado)
                      ActionChip(
                        avatar: const Icon(
                          Icons.verified_user,
                          size: 16,
                          color: Color(0xFF34D399),
                        ),
                        label: Text(
                          'Verificado •••• ${status!.ultimosDigitos}',
                        ),
                        labelStyle: const TextStyle(
                          color: _verdeTexto,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                        backgroundColor: const Color(0xFF10B981)
                            .withValues(alpha: .12),
                        side: BorderSide(
                          color: const Color(0xFF10B981).withValues(alpha: .4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        onPressed: _abrirVerificacao,
                      )
                    else
                      ActionChip(
                        avatar: const Icon(
                          Icons.gpp_maybe_outlined,
                          size: 16,
                          color: Color(0xFFFBBF24),
                        ),
                        label: const Text('Vincular WhatsApp'),
                        labelStyle: const TextStyle(
                          color: Color(0xFFFCD34D),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                        backgroundColor: const Color(0xFFF59E0B)
                            .withValues(alpha: .12),
                        side: BorderSide(
                          color: const Color(0xFFF59E0B).withValues(alpha: .45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        onPressed: _abrirVerificacao,
                      ),
                    const SizedBox(height: 24),
                    const Text(
                      'O HORUS PODE RECEBER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.6,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final capacidade in capacidadesHorus) ...[
                      _capacidade(capacidade),
                      const SizedBox(height: 8),
                    ],
                    if (status?.erro != null) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _recarregar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Atualizar vínculo'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _capacidade(CapacidadeHorus capacidade) {
    final premiumLiberado = !capacidade.premium || _status?.premium == true;
    final ativa =
        _verificado &&
        premiumLiberado &&
        (_capacidades[capacidade.chave] ?? false);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .04),
        border: Border.all(color: Colors.white.withValues(alpha: .10)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Icon(capacidade.icone, color: capacidade.cor, size: 28),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  capacidade.rotulo,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: capacidade.cor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  capacidade.descricao,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11.5,
                    height: 1.25,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            key: Key('horus-capacidade-${capacidade.chave}'),
            value: ativa,
            activeThumbColor: Colors.white,
            activeTrackColor: const Color(0xFF34D399),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFFB7185),
            onChanged: (_) => _alternarCapacidade(capacidade),
          ),
        ],
      ),
    );
  }

  Widget _cabecalhoSecao(
    String eyebrow,
    String titulo,
    String descricao,
    IconData icone,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(_margem, 4, _margem, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_amareloPrime, Color(0xFFD9A90D)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _amareloPrime.withValues(alpha: .35),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          for (final (esquerda, topo, iconeFundo) in const [
            (8.0, 0.0, Icons.gavel),
            (250.0, 4.0, Icons.balance),
            (290.0, 74.0, Icons.menu_book_outlined),
            (20.0, 82.0, Icons.gavel),
          ])
            Positioned(
              left: esquerda,
              top: topo,
              child: Icon(
                iconeFundo,
                size: 24,
                color: Colors.black.withValues(alpha: .15),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .15),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: .10),
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icone, color: Colors.black),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.8,
                        color: Colors.black.withValues(alpha: .70),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      descricao,
                      style: TextStyle(
                        color: Colors.black.withValues(alpha: .80),
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _itemInfo(InfoHorus info) {
    return Container(
      margin: const EdgeInsets.fromLTRB(_margem, 0, _margem, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _secundario.withValues(alpha: .55),
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: info.cor.withValues(alpha: .16),
              border: Border.all(color: info.cor.withValues(alpha: .4)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(info.icone, color: info.cor, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  info.descricao,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13.5,
                    height: 1.35,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _funcoes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoSecao(
          'O que o Horus faz',
          'Funções do assistente',
          'Tudo o que você pode pedir ao Horus no WhatsApp, texto, áudio, PDF, imagem e dúvidas jurídicas.',
          Icons.gavel,
        ),
        for (final funcao in funcoesHorus) _itemInfo(funcao),
        Padding(
          padding: const EdgeInsets.fromLTRB(_margem, 8, _margem, 0),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _secundario.withValues(alpha: .55),
              border: Border.all(color: _borda),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 20,
                      color: Color(0xFFFBBF24),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Sobre',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'O Horus é o assistente jurídico do Estudos Jurídicos. Ele nasceu para tirar o peso da burocracia do Direito e deixar o estudo mais leve, direto e produtivo.\n\n'
                  'Para que serve?\n\n'
                  'Imagine ter um colega de Direito disponível 24 horas por dia, que não se cansa, não julga e explica qualquer tema jurídico como se você estivesse conversando com um amigo. É isso que o Horus faz:\n\n'
                  '• Tira dúvidas sobre artigos, súmulas, jurisprudência e conceitos jurídicos.\n'
                  '• Lê PDFs de provas, artigos, trabalhos e petições para resumir ou explicar pontos importantes.\n'
                  '• Entende imagens de documentos, cadernos, provas e fotos de tela.\n'
                  '• Responde áudio para você poder estudar enquanto dirige, caminha ou descansa.\n'
                  '• Envia alertas sobre novas leis, boletins jurídicos e mudanças em artigos favoritados.\n\n'
                  'Como ele funciona?\n\n'
                  'O Horus usa inteligência artificial para interpretar sua pergunta, consultar bases jurídicas e montar uma resposta didática. Ele não substitui um advogado, mas é um acelerador de estudo e um primeiro socorro para dúvidas do dia a dia.\n\n'
                  'Quem pode usar?\n\n'
                  'Qualquer pessoa que tenha uma conta no Estudos Jurídicos. Algumas funções são gratuitas e outras fazem parte do Premium, desbloqueando acesso ilimitado a PDFs, imagens e áudios.\n\n'
                  'Dica: quanto mais específica for a sua pergunta, melhor será a resposta. Tente incluir o artigo, a lei ou o contexto que você está estudando.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _interruptor({
    required InfoHorus info,
    required bool valor,
    required String chave,
    required ValueChanged<bool>? onMudar,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(_margem, 0, _margem, 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: _secundario.withValues(alpha: .55),
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: info.cor.withValues(alpha: .16),
              border: Border.all(color: info.cor.withValues(alpha: .4)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(info.icone, color: info.cor, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.titulo,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  info.descricao,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          if (_salvandoChave == chave)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: verdeWhatsAppHorus,
                ),
              ),
            )
          else
            Switch(
              value: valor,
              activeThumbColor: Colors.white,
              activeTrackColor: verdeWhatsAppHorus,
              onChanged: onMudar,
            ),
        ],
      ),
    );
  }

  Widget _alertas() {
    final status = _status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoSecao(
          'Central de avisos',
          'Notificações no WhatsApp',
          'Escolha o que o Horus vai te avisar: leis novas, boletins, blog e atualizações. Ative ou desative quando quiser.',
          Icons.notifications_outlined,
        ),
        if (!_verificado && !_carregando)
          Padding(
            padding: const EdgeInsets.fromLTRB(_margem, 0, _margem, 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: .1),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: .45),
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.gpp_maybe_outlined, color: Color(0xFFFBBF24)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Verifique seu WhatsApp para começar a receber estas notificações.',
                      style: TextStyle(color: Color(0xFFFCD34D), fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        for (var i = 0; i < alertasHorus.length; i++)
          _interruptor(
            info: alertasHorus[i],
            chave: chavesAlertasHorus[i],
            valor: status?.alertaAtivo(chavesAlertasHorus[i]) ?? true,
            onMudar: _verificado
                ? (v) => _alternarAlerta(chavesAlertasHorus[i], v)
                : null,
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(_margem, 6, _margem, 0),
          child: Text(
            'As notificações são enviadas pelo WhatsApp do Horus. Você pode desativar a qualquer momento.',
            style: TextStyle(
              color: _muted,
              fontSize: 12.5,
              height: 1.3,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  Widget _ajustes({bool naFolha = false}) {
    final status = _status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoSecao(
          'Personalização',
          'Ajustes do Horus',
          'Gerencie seu número de WhatsApp verificado.',
          Icons.settings_outlined,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _margem),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _secundario.withValues(alpha: .55),
              border: Border.all(color: _borda),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.verified_user,
                      size: 18,
                      color: Color(0xFFFB923C),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Número no WhatsApp',
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_verificado && status?.telefone != null)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              status!.telefone!,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                            const Text(
                              'Verificado',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFFFB923C),
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _abrirVerificacao,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Trocar'),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton(
                      onPressed: _abrirVerificacao,
                      style: FilledButton.styleFrom(
                        backgroundColor: verdeWhatsAppHorus,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Verificar agora'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Verificação igual à HorusVerifyPhoneSheet do APP.PRIME: modal no
/// topo, DDI com 17 países, número começando vazio, código em 6 caixas,
/// colar, apagar voltando, reenvio em 60 segundos, transferência e
/// nome sugerido no sucesso.
class _FolhaVerificacaoHorus extends StatefulWidget {
  const _FolhaVerificacaoHorus({
    required this.servico,
    required this.nomeSugerido,
    required this.onConcluido,
  });
  final ServicoHorus servico;
  final String nomeSugerido;
  final Future<void> Function() onConcluido;

  @override
  State<_FolhaVerificacaoHorus> createState() => _FolhaVerificacaoHorusState();
}

enum _PassoVerificacao { telefone, codigo, sucesso }

class _FolhaVerificacaoHorusState extends State<_FolhaVerificacaoHorus> {
  _PassoVerificacao _passo = _PassoVerificacao.telefone;
  PaisHorus _pais = paisesHorus.first;
  final _telefoneCtrl = TextEditingController();
  final _nomeCtrl = TextEditingController();
  final _codigoCtrls = List.generate(6, (_) => TextEditingController());
  final _codigoFocos = List.generate(6, (_) => FocusNode());
  bool _enviando = false;
  bool _confirmando = false;
  bool _transferido = false;
  String? _erro;
  int _reenviarEm = 0;
  AssinaturaRelogioEstudos? _timerReenvio;

  @override
  void initState() {
    super.initState();
    _nomeCtrl.text = widget.nomeSugerido;
  }

  @override
  void dispose() {
    _timerReenvio?.cancel();
    _telefoneCtrl.dispose();
    _nomeCtrl.dispose();
    for (final c in _codigoCtrls) {
      c.dispose();
    }
    for (final f in _codigoFocos) {
      f.dispose();
    }
    super.dispose();
  }

  String get _digitosLocais => _telefoneCtrl.text.replaceAll(RegExp(r'\D'), '');
  String get _telefoneCompleto =>
      '${_pais.ddi.replaceAll('+', '')}$_digitosLocais';
  bool get _telefoneValido => _pais.codigo == 'BR'
      ? _digitosLocais.length >= 10
      : _digitosLocais.length >= 6;
  String get _codigo => _codigoCtrls.map((c) => c.text).join();

  void _iniciarReenvio() {
    _timerReenvio?.cancel();
    setState(() => _reenviarEm = 60);
    _timerReenvio = RelogioCompartilhadoEstudos.aCada(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() => _reenviarEm--);
        if (_reenviarEm <= 0) timer.cancel();
      },
    );
  }

  Future<void> _enviarCodigo({bool reenvio = false}) async {
    if (!_telefoneValido || _enviando) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await widget.servico.enviarCodigo(_telefoneCompleto);
      if (!mounted) return;
      setState(() {
        _passo = _PassoVerificacao.codigo;
        for (final c in _codigoCtrls) {
          c.clear();
        }
      });
      _iniciarReenvio();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _codigoFocos.first.requestFocus();
      });
      if (reenvio) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Novo código enviado para seu WhatsApp!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _erro = e is HorusException ? e.mensagem : 'Não foi possível enviar o código. Confira o número e tente de novo.',
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _confirmarCodigo() async {
    if (_codigo.length != 6 || _confirmando) return;
    setState(() {
      _confirmando = true;
      _erro = null;
    });
    try {
      final transferido = await widget.servico.confirmarCodigo(
        _telefoneCompleto,
        _codigo,
      );
      if (!mounted) return;
      setState(() {
        _transferido = transferido;
        _passo = _PassoVerificacao.sucesso;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _erro = e is HorusException
              ? e.mensagem
              : 'Código incorreto ou expirado. Confira e tente de novo.',
        );
      }
    } finally {
      if (mounted) setState(() => _confirmando = false);
    }
  }

  Future<void> _comecarAEstudar() async {
    final nome = _nomeCtrl.text.trim();
    if (nome.isNotEmpty) {
      try {
        await widget.servico.salvarNomeVerificacao(nome, '+$_telefoneCompleto');
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'horus');
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    await widget.onConcluido();
  }

  void _colarCodigo(String texto) {
    final digitos = texto.replaceAll(RegExp(r'\D'), '');
    if (digitos.length < 2) return;
    for (var i = 0; i < 6; i++) {
      _codigoCtrls[i].text = i < digitos.length ? digitos[i] : '';
    }
    setState(() {});
    final proximo = digitos.length >= 6 ? 5 : digitos.length;
    _codigoFocos[proximo].requestFocus();
  }

  InputDecoration _decoracao(String rotulo, {String? dica}) {
    return InputDecoration(
      labelText: rotulo,
      hintText: dica,
      labelStyle: const TextStyle(color: Colors.white70),
      hintStyle: const TextStyle(color: Colors.white38),
      filled: true,
      fillColor: Colors.white.withValues(alpha: .05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _borda),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _borda),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: verdeWhatsAppHorus),
      ),
    );
  }

  Widget _mascote(String titulo, String texto) {
    return Row(
      children: [
        Image.asset(
          'assets/images/horus-owl.webp',
          width: 64,
          height: 64,
          fit: BoxFit.contain,
          cacheWidth: 192,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                texto,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sucesso = _passo == _PassoVerificacao.sucesso;
    return Dialog(
      insetPadding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
      backgroundColor: const Color(0xFF2E3036),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: _borda),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: verdeWhatsAppHorus.withValues(alpha: .15),
                      border: Border.all(
                        color: verdeWhatsAppHorus.withValues(alpha: .4),
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      sucesso
                          ? Icons.celebration_outlined
                          : Icons.verified_user,
                      color: verdeWhatsAppHorus,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sucesso
                              ? 'WhatsApp Verificado!'
                              : _passo == _PassoVerificacao.codigo
                              ? 'Digite o código'
                              : 'Verificar WhatsApp',
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          sucesso
                              ? '🎉 Parabéns!'
                              : _passo == _PassoVerificacao.codigo
                              ? 'Enviamos um código de 6 dígitos para ${_pais.ddi} $_digitosLocais no WhatsApp.'
                              : 'Enviaremos um código de 6 dígitos para confirmar que este número é seu.',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              if (_erro != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: .12),
                    border: Border.all(
                      color: const Color(0xFFDC2626).withValues(alpha: .5),
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _erro!,
                    style: const TextStyle(color: Color(0xFFFCA5A5)),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (_passo == _PassoVerificacao.telefone) ...[
                const Text(
                  'Seu número de WhatsApp',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PopupMenuButton<PaisHorus>(
                      tooltip: 'Escolher país',
                      color: const Color(0xFF2E3036),
                      onSelected: (pais) => setState(() => _pais = pais),
                      itemBuilder: (_) => [
                        for (final pais in paisesHorus)
                          PopupMenuItem(
                            value: pais,
                            child: Text(
                              '${pais.bandeira} ${pais.nome} ${pais.ddi}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                      ],
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .05),
                          border: Border.all(color: _borda),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _pais.bandeira,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _pais.ddi,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Icon(
                              Icons.arrow_drop_down,
                              color: Colors.white70,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const Key('horus-telefone'),
                        controller: _telefoneCtrl,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9()\-\s]'),
                          ),
                        ],
                        style: const TextStyle(color: Colors.white),
                        decoration: _decoracao('Número', dica: _pais.exemplo),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _enviarCodigo(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    key: const Key('horus-enviar-codigo'),
                    onPressed: _telefoneValido && !_enviando
                        ? _enviarCodigo
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: verdeWhatsAppHorus,
                      foregroundColor: Colors.white,
                    ),
                    child: _enviando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Enviar código no WhatsApp',
                            style: TextStyle(fontWeight: FontWeight.w400),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                _mascote(
                  'Horus Inteligência Jurídica',
                  'Número seguro e criptografado. Suas dúvidas de Direito respondidas em segundos pelo WhatsApp.',
                ),
              ] else if (_passo == _PassoVerificacao.codigo) ...[
                Row(
                  children: [
                    for (var i = 0; i < 6; i++) ...[
                      Expanded(
                        child: TextField(
                          key: Key('horus-codigo-$i'),
                          controller: _codigoCtrls[i],
                          focusNode: _codigoFocos[i],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 6,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: _decoracao('').copyWith(
                            counterText: '',
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 14,
                            ),
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (valor) {
                            if (valor.length > 1) {
                              _colarCodigo(valor);
                              return;
                            }
                            setState(() {});
                            if (valor.isNotEmpty && i < 5) {
                              _codigoFocos[i + 1].requestFocus();
                            }
                          },
                          onSubmitted: (_) => _confirmarCodigo(),
                        ),
                      ),
                      if (i < 5) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    key: const Key('horus-confirmar-codigo'),
                    onPressed: _codigo.length == 6 && !_confirmando
                        ? _confirmarCodigo
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: verdeWhatsAppHorus,
                      foregroundColor: Colors.white,
                    ),
                    child: _confirmando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Confirmar e verificar',
                            style: TextStyle(fontWeight: FontWeight.w400),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                // Wrap, nao Row: em tela estreita ou fonte maior os
                // dois botoes descem de linha em vez de estourar.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => setState(() {
                        _passo = _PassoVerificacao.telefone;
                        _erro = null;
                      }),
                      child: const Text('Trocar número'),
                    ),
                    TextButton(
                      onPressed: _reenviarEm > 0 || _enviando
                          ? null
                          : () => _enviarCodigo(reenvio: true),
                      child: Text(
                        _reenviarEm > 0
                            ? 'Reenviar em ${_reenviarEm}s'
                            : 'Reenviar código',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _mascote(
                  'Quase pronto!',
                  'Digite o código que chegou no seu WhatsApp para liberar o Horus.',
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: verdeWhatsAppHorus.withValues(alpha: .10),
                    border: Border.all(
                      color: verdeWhatsAppHorus.withValues(alpha: .4),
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${_pais.ddi} $_digitosLocais',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Número verificado com sucesso.',
                        style: TextStyle(color: Colors.white70),
                      ),
                      if (_transferido) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Este número estava em outra conta e foi transferido para você.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFFFCD34D)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  key: const Key('horus-nome-verificacao'),
                  controller: _nomeCtrl,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Colors.white),
                  decoration: _decoracao('Como o Horus deve te chamar?')
                      .copyWith(counterText: ''),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    key: const Key('horus-comecar-estudar'),
                    onPressed: _comecarAEstudar,
                    style: FilledButton.styleFrom(
                      backgroundColor: verdeWhatsAppHorus,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text(
                      'Começar a Estudar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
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

/// Folha Premium das capacidades, igual à HorusPremiumFeatureSheet do
/// APP.PRIME.
class _FolhaPremiumHorus extends StatelessWidget {
  const _FolhaPremiumHorus({
    required this.capacidade,
    required this.onVerPlanos,
  });
  final CapacidadeHorus capacidade;
  final VoidCallback onVerPlanos;

  @override
  Widget build(BuildContext context) {
    final nome = capacidade.rotulo;
    // Material de verdade, nao Container colorido: o ExpansionTile
    // pinta fundo e toque no Material mais proximo e um DecoratedBox
    // por cima esconderia esse efeito.
    return Material(
      color: const Color(0xFF2E3036),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 20),
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Image.asset(
                    'assets/images/horus-owl.webp',
                    width: 128,
                    height: 128,
                    fit: BoxFit.contain,
                    cacheWidth: 384,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Premium',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '$nome é do Premium',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              // Fatia decorativa motion: floreio dourado na capa
              // do Premium, uma vez so, sem loop.
              const FloreioMotion(
                visivel: true,
                cor: Color(0xFFF5C518),
                tamanho: Size(210, 44),
              ),
              const SizedBox(height: 4),
              Text(
                'Assine o Premium para liberar $nome sem limites e usar o Horus no máximo, quando quiser.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
              const SizedBox(height: 20),
              for (final beneficio in const [
                'Áudio, PDF e imagem no WhatsApp',
                'Sem limites de uso no Horus',
                'Alertas de leis e boletins diários',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF34D399),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          beneficio,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              ExpansionTile(
                title: const Text(
                  'Ver mais',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                iconColor: Colors.white,
                collapsedIconColor: Colors.white70,
                children: const [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text(
                      'No gratuito, o Horus recebe texto no WhatsApp. Áudio, PDF e imagem fazem parte do Premium.',
                      style: TextStyle(color: Colors.white60, height: 1.4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  key: const Key('horus-ver-planos'),
                  onPressed: onVerPlanos,
                  style: FilledButton.styleFrom(
                    backgroundColor: _principal,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Ver planos',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Agora não'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenaOnboardingHorus {
  const _CenaOnboardingHorus(
    this.titulo,
    this.descricao,
    this.itens,
    this.icone,
    this.cor,
  );
  final String titulo;
  final String descricao;
  final List<String> itens;
  final IconData icone;
  final Color cor;
}

const _cenasOnboardingHorus = <_CenaOnboardingHorus>[
  _CenaOnboardingHorus(
    'Olá! Eu sou o Horus',
    'Seu assistente jurídico 24h no WhatsApp.',
    ['Direito explicado sem complicação'],
    Icons.auto_awesome,
    Color(0xFFF5C518),
  ),
  _CenaOnboardingHorus(
    'Converse comigo no WhatsApp',
    'Pergunte qualquer dúvida de Direito direto no seu WhatsApp.',
    [
      'Respostas em segundos',
      'Disponível 24h por dia',
      'Histórico da conversa guardado',
    ],
    Icons.chat_bubble_outline,
    Color(0xFF25D366),
  ),
  _CenaOnboardingHorus(
    'Resumo PDFs e documentos',
    'Mande contratos, editais, sentenças e provas em PDF.',
    [
      'Até 200 páginas por documento',
      'Cláusulas críticas destacadas',
      'Resumo claro e direto',
    ],
    Icons.description_outlined,
    Color(0xFFEC4899),
  ),
  _CenaOnboardingHorus(
    'Leio imagens do seu caderno',
    'Foto de letra impressa ou manuscrita vira explicação.',
    ['Artigos e súmulas', 'Jurisprudência', 'Linguagem simples'],
    Icons.image_outlined,
    Color(0xFF8B5CF6),
  ),
  _CenaOnboardingHorus(
    'Entendo áudios e respondo falando',
    'Estude dirigindo, andando ou descansando.',
    ['Transcrição do seu áudio', 'Resposta em português natural'],
    Icons.mic_outlined,
    Color(0xFF22C55E),
  ),
  _CenaOnboardingHorus(
    'Aviso quando mudar uma lei',
    'Diário Oficial, STF e STJ acompanhados para você.',
    [
      'Leis e súmulas novas',
      'Portarias importantes',
      'Resumo direto no WhatsApp',
    ],
    Icons.notifications_outlined,
    Color(0xFFF59E0B),
  ),
  _CenaOnboardingHorus(
    'Tudo pronto para começar',
    'Texto no gratuito. Áudio, PDF e imagem no Premium.',
    ['Verifique seu WhatsApp', 'Pergunte quando quiser'],
    Icons.check_circle_outline,
    Color(0xFF34D399),
  ),
];

/// Onboarding animado de primeira vez do APP.PRIME, refeito nativo com
/// as mesmas cenas e textos, pausa para perguntar o nome e pular.
class _OnboardingHorus extends StatefulWidget {
  const _OnboardingHorus({required this.nomeInicial, required this.onConcluir});
  final String nomeInicial;
  final Future<void> Function(String? nome) onConcluir;

  @override
  State<_OnboardingHorus> createState() => _OnboardingHorusState();
}

class _OnboardingHorusState extends State<_OnboardingHorus> {
  int _cena = 0;
  bool _perguntandoNome = false;
  bool _saudando = false;
  final _nomeCtrl = TextEditingController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _nomeCtrl.text = widget.nomeInicial;
    WidgetsBinding.instance.addPostFrameCallback((_) => _agendar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nomeCtrl.dispose();
    super.dispose();
  }

  void _agendar() {
    _timer?.cancel();
    if (!mounted ||
        (context
                .getInheritedWidgetOfExactType<MediaQuery>()
                ?.data
                .disableAnimations ??
            false)) {
      return;
    }
    _timer = Timer(const Duration(milliseconds: 2600), _avancar);
  }

  void _avancar() {
    if (!mounted || _perguntandoNome || _saudando) return;
    if (_cena < _cenasOnboardingHorus.length - 1) {
      setState(() => _cena++);
      _agendar();
    } else {
      setState(() => _perguntandoNome = true);
    }
  }

  Future<void> _continuar() async {
    final nome = _nomeCtrl.text.trim();
    setState(() {
      _perguntandoNome = false;
      _saudando = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) await widget.onConcluir(nome.isEmpty ? null : nome);
  }

  @override
  Widget build(BuildContext context) {
    final cena = _cenasOnboardingHorus[_cena];
    return Material(
      color: Colors.black,
      child: SafeArea(
        // Fatia decorativa motion: aurora de fundo do
        // onboarding, unico shader desta tela.
        child: AuroraMotion(
          intensidade: 0.7,
          filho: Stack(
          children: [
            Positioned(
              right: -80,
              top: 80,
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      cena.cor.withValues(alpha: .28),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      IconButton(
                        key: const Key('horus-onboarding-pular'),
                        tooltip: 'Pular apresentação',
                        onPressed: () => widget.onConcluir(null),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 448),
                        child: _saudando
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/images/horus-owl.webp',
                                    width: 180,
                                    height: 180,
                                    fit: BoxFit.contain,
                                    cacheWidth: 540,
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    _nomeCtrl.text.trim().isEmpty
                                        ? 'Vamos começar!'
                                        : 'Prazer, ${_nomeCtrl.text.trim().split(' ').first}!',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 30,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              )
                            : _perguntandoNome
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Image.asset(
                                    'assets/images/horus-owl.webp',
                                    width: 150,
                                    height: 150,
                                    fit: BoxFit.contain,
                                    cacheWidth: 450,
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    'Como posso te chamar?',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  TextField(
                                    key: const Key('horus-onboarding-nome'),
                                    controller: _nomeCtrl,
                                    maxLength: 40,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      labelText: 'Seu nome',
                                      labelStyle: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                      counterText: '',
                                      filled: true,
                                      fillColor: Colors.white.withValues(
                                        alpha: .06,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: const BorderSide(
                                          color: _borda,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: const BorderSide(
                                          color: _borda,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: const BorderSide(
                                          color: _amareloPrime,
                                        ),
                                      ),
                                    ),
                                    onSubmitted: (_) => _continuar(),
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    height: 52,
                                    child: FilledButton(
                                      key: const Key(
                                        'horus-onboarding-continuar',
                                      ),
                                      onPressed: _continuar,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _amareloPrime,
                                        foregroundColor: Colors.black,
                                      ),
                                      child: const Text(
                                        'Continuar',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => widget.onConcluir(null),
                                    child: const Text('Pular apresentação'),
                                  ),
                                ],
                              )
                            : AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 450),
                                child: Column(
                                  key: ValueKey(_cena),
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Container(
                                          width: 220,
                                          height: 220,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: cena.cor.withValues(
                                              alpha: .14,
                                            ),
                                            border: Border.all(
                                              color: cena.cor.withValues(
                                                alpha: .35,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Image.asset(
                                          'assets/images/horus-owl.webp',
                                          width: 180,
                                          height: 180,
                                          fit: BoxFit.contain,
                                          cacheWidth: 540,
                                        ),
                                        Positioned(
                                          right: 12,
                                          bottom: 18,
                                          child: Container(
                                            width: 52,
                                            height: 52,
                                            decoration: BoxDecoration(
                                              color: cena.cor,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              cena.icone,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 28),
                                    Text(
                                      cena.titulo,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'PlusJakartaSans',
                                        fontSize: 30,
                                        height: 1.05,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      cena.descricao,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 16,
                                        height: 1.4,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    for (final item in cena.itens)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.check_circle,
                                              size: 18,
                                              color: cena.cor,
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                item,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (!_perguntandoNome && !_saudando) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _cenasOnboardingHorus.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: i == _cena ? 24 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i == _cena
                                  ? _amareloPrime
                                  : Colors.white24,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        key: const Key('horus-onboarding-avancar'),
                        onPressed: _avancar,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        child: const Text('Continuar'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligação ao vivo com o Horus, igual à HorusCallView do APP.PRIME,
/// reaproveitando a sessão Live já provada do Professor.
class _TelaLigacaoHorus extends StatefulWidget {
  const _TelaLigacaoHorus({
    required this.primeiroNome,
    required this.obterToken,
    required this.criarSessao,
    required this.onAbrirPremium,
  });
  final String primeiroNome;
  final Future<TokenProfessor> Function(String primeiroNome) obterToken;
  final CriarSessaoProfessor criarSessao;
  final VoidCallback onAbrirPremium;

  @override
  State<_TelaLigacaoHorus> createState() => _TelaLigacaoHorusState();
}

class _TelaLigacaoHorusState extends State<_TelaLigacaoHorus> {
  static const _limiteSegundos = 300;
  SessaoProfessor? _sessao;
  final List<FalaProfessor> _falas = [];
  StatusProfessorLive _status = StatusProfessorLive.conectando;
  String? _erro;
  bool _microfone = true;
  bool _encerrando = false;
  // Relogio da ligacao fora do setState da tela toda.
  final _segundos = ValueNotifier<int>(0);
  Timer? _relogio;

  @override
  void initState() {
    super.initState();
    _ligar();
  }

  @override
  void dispose() {
    _relogio?.cancel();
    _sessao?.encerrar();
    _segundos.dispose();
    super.dispose();
  }

  void _registrar(FalaProfessor fala) {
    if (!mounted || fala.texto.trim().isEmpty) return;
    setState(() {
      if (_falas.isNotEmpty && _falas.last.quem == fala.quem) {
        final anterior = _falas.last;
        _falas[_falas.length - 1] = FalaProfessor(
          quem: fala.quem,
          texto: '${anterior.texto} ${fala.texto}'.trim(),
          em: fala.em,
        );
      } else {
        _falas.add(fala);
      }
    });
  }

  Future<void> _ligar() async {
    try {
      final token = await widget.obterToken(widget.primeiroNome);
      if (!mounted) return;
      final sessao = widget.criarSessao(
        token: token,
        somenteAudio: true,
        instrucaoInicial:
            'Você é o Horus, assistente jurídico do Estudos Jurídicos, em uma ligação de voz. Fale em português do Brasil, de forma natural e didática. Comece agora dizendo exatamente: Alô, ${widget.primeiroNome}, tô te escutando! E aí, vamos tirar aquela dúvida jurídica hoje? O que manda?',
        onStatus: (status) {
          if (mounted) setState(() => _status = status);
        },
        onTranscricao: _registrar,
        onErro: (mensagem) {
          if (mounted) {
            setState(() {
              _status = StatusProfessorLive.erro;
              _erro = mensagem;
            });
          }
        },
      );
      _sessao = sessao;
      await sessao.iniciar();
      if (!mounted) {
        await sessao.encerrar();
        return;
      }
      setState(() => _microfone = sessao.microfoneAtivo);
      _relogio = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _encerrando) return;
        _segundos.value++;
        if (_segundos.value >= _limiteSegundos) _encerrarPorLimite();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = StatusProfessorLive.erro;
        _erro = e is HorusException
            ? e.mensagem
            : 'Não foi possível completar a ligação com o Horus.';
      });
    }
  }

  Future<void> _desligar() async {
    if (_encerrando) return;
    _encerrando = true;
    _relogio?.cancel();
    await _sessao?.encerrar();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _encerrarPorLimite() async {
    if (_encerrando) return;
    _encerrando = true;
    _relogio?.cancel();
    await _sessao?.encerrar();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (contextoDialogo) => AlertDialog(
        backgroundColor: const Color(0xFF2E3036),
        title: const Text(
          'Chamada com Horus Concluída',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Você usou o tempo desta ligação. Assine o Premium para falar com o Horus sem limites.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDialogo).pop(),
            child: const Text('Agora não'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(contextoDialogo).pop();
              widget.onAbrirPremium();
            },
            child: const Text('Ver planos'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  String _tempo(int segundos) {
    final minutos = (segundos ~/ 60).toString().padLeft(2, '0');
    final resto = (segundos % 60).toString().padLeft(2, '0');
    return '$minutos:$resto';
  }

  @override
  Widget build(BuildContext context) {
    final falando = _status == StatusProfessorLive.falando;
    final ouvindo = _status == StatusProfessorLive.ouvindo;
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/horus-owl.webp',
              fit: BoxFit.cover,
              cacheWidth: 720,
              opacity: const AlwaysStoppedAnimation(.22),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),
                const Text(
                  'HORUS',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                ValueListenableBuilder<int>(
                  valueListenable: _segundos,
                  builder: (_, segundos, _) => Text(
                    _erro != null
                        ? 'Falha na chamada'
                        : _status == StatusProfessorLive.conectando
                        ? 'Ligando...'
                        : '${_tempo(segundos)} de conversa • ${_tempo((_limiteSegundos - segundos).clamp(0, _limiteSegundos))} restantes',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
                if (ouvindo) ...[
                  const SizedBox(height: 10),
                  const MedidorNivelVoz(rotulo: 'Ouvindo você no Horus'),
                ],
                const SizedBox(height: 24),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 176,
                  height: 176,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: falando
                          ? verdeWhatsAppHorus
                          : ouvindo
                          ? _amareloPrime
                          : Colors.white24,
                      width: falando || ouvindo ? 4 : 1,
                    ),
                    boxShadow: falando
                        ? [
                            BoxShadow(
                              color: verdeWhatsAppHorus.withValues(alpha: .45),
                              blurRadius: 36,
                              spreadRadius: 6,
                            ),
                          ]
                        : const [],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/horus-owl.webp',
                      fit: BoxFit.cover,
                      cacheWidth: 528,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 5; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 5,
                        height: falando ? 14.0 + (i % 3) * 10 : 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: falando ? verdeWhatsAppHorus : Colors.white24,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _erro != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _erro!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFFCA5A5),
                                height: 1.4,
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          itemCount: _falas.length,
                          itemBuilder: (_, indice) {
                            final fala = _falas[indice];
                            final pessoa = fala.quem == 'aluno';
                            return Align(
                              alignment: pessoa
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 420,
                                ),
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: pessoa
                                      ? _verdeEscuro.withValues(alpha: .85)
                                      : Colors.white.withValues(alpha: .10),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pessoa ? 'Você' : 'Horus',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    PesoNormalSemNegritoForcadoEstudos(
                                      child: Text(
                                        fala.texto,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          height: 1.35,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _botaoChamada(
                        icone: _microfone ? Icons.mic : Icons.mic_off,
                        rotulo: _microfone ? 'Silenciar' : 'Ativar microfone',
                        cor: _microfone
                            ? Colors.white.withValues(alpha: .12)
                            : const Color(0xFFDC2626),
                        onPressed: () {
                          final ativo = _sessao?.alternarMicrofone();
                          if (ativo != null) {
                            setState(() => _microfone = ativo);
                          }
                        },
                      ),
                      _botaoChamada(
                        icone: Icons.call_end,
                        rotulo: 'Desligar',
                        cor: const Color(0xFFDC2626),
                        onPressed: _desligar,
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

  Widget _botaoChamada({
    required IconData icone,
    required String rotulo,
    required Color cor,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: cor,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 64,
              height: 64,
              child: Icon(icone, color: Colors.white, size: 28),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          rotulo,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
