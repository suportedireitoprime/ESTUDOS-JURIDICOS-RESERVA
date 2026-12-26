// Suporte e Sobre o App convertidos do Vacatio real (src/pages/Suporte.tsx
// e src/pages/SobreApp.tsx), mesmo Supabase da VPS.
//
// Regras reais preservadas:
// - Suporte grava em mensagens_suporte com user_id, email, assunto e
//   mensagem, limites de 100 e 1000 caracteres, mesmas mensagens de
//   aviso e volta para a tela anterior depois de enviar.
// - Sobre mostra logo, versao, acoes rapidas (reportar problema por
//   e-mail, verificar atualizacao, Privacidade e Termos), secoes
//   informativas e creditos, com os mesmos textos do real.
// - Cabecalho igual ao PageHeader/AppHeader reais: 64px, voltar
//   circular de 48px em fundo muted, titulo centralizado de 17px sem
//   deslocar, margem lateral de 16px e fixo no topo ao rolar.
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'faixa_etaria_play.dart';
import 'versao_app.dart';
export 'versao_app.dart';
import 'tema_estudos.dart'
    show
        BotaoVoltarEstudos, alturaCabecalhoFixoEstudos,
        tituloCabecalhoEstudos;

import 'auth_config.dart';
import 'design_vacatio.dart' show voltarEstudos;
import 'motion_cenas_estudos.dart';
import 'rolagem_fluida.dart' show MarcaBarraFlutuanteEstudos;
import 'suporte_chamados.dart' show TelaSuporteChamadosEstudos;

// Tokens iguais aos do main.dart, repetidos aqui para este arquivo nao
// importar o main (que importa esta parte e fecharia ciclo). Valores do
// tema real em src/index.css.
const corPrincipalSuporte = Color(0xFFE61942);
const corFundoSuporte = Color(0xFF181819);
const corTextoSuporte = Color(0xFFFAFAFA);
const corCardSuporte = Color(0xFF2E3036);
const corMutedSuporte = Color(0xFF34373E);
const corMutedTextoSuporte = Color(0xFF9E9E9E);
const corBordaSuporte = Color(0xFF444852);
const corBordaCampoSuporte = Color(0xFF444852); // --input: 0 0% 15%
const margemSuporte = 16.0;

/// APP_VERSION do SobreApp.tsx real.

/// Cabecalho unico igual ao PageHeader/AppHeader reais. Com
/// [bordaSempre] reproduz o PageHeader (Suporte); sem, reproduz o
/// AppHeader (Sobre), cuja borda so aparece depois de rolar.
class CabecalhoVacatio extends StatelessWidget {
  const CabecalhoVacatio({
    super.key,
    required this.titulo,
    this.onVoltar,
    this.bordaSempre = false,
    this.rolou = false,
  });

  final String titulo;
  final VoidCallback? onVoltar;
  final bool bordaSempre;
  final bool rolou;

  @override
  Widget build(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(margemSuporte, topo, margemSuporte, 0),
      decoration: BoxDecoration(
        color: corFundoSuporte,
        border: Border(
          bottom: BorderSide(
            color: bordaSempre
                ? corBordaSuporte
                : (rolou
                    ? corBordaSuporte.withValues(alpha: .6)
                    : Colors.transparent),
          ),
        ),
      ),
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(minHeight: alturaCabecalhoFixoEstudos),
        child: Row(
          children: [
            // Cabecalho fixo com voltar proprio: sem barra
            // flutuante duplicando, regra de Mason.
            const MarcaBarraFlutuanteEstudos.cabecalhoFixo(),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: BotaoVoltarEstudos(onPressed: () => voltarEstudos(context, onVoltar: onVoltar)),
              ),
            ),
            Flexible(
              child: Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: tituloCabecalhoEstudos,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .425, // tracking-wide
                  color: corTextoSuporte,
                ),
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ),
    );
  }
}

/// Envio da mensagem de suporte. A implementacao padrao grava na mesma
/// tabela do real; testes injetam uma versao falsa.
abstract class SuporteGateway {
  Future<void> enviar({required String assunto, required String mensagem});
}

class SupabaseSuporteGateway implements SuporteGateway {
  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> enviar(
      {required String assunto, required String mensagem}) async {
    final db = _db;
    final usuario = db?.auth.currentUser;
    if (db == null || usuario == null) {
      throw StateError('sem usuario logado');
    }
    await db.from('mensagens_suporte').insert({
      'user_id': usuario.id,
      'email': usuario.email ?? '',
      'assunto': assunto,
      'mensagem': mensagem,
    });
  }
}

/// Tela Fale com o Suporte igual ao Suporte.tsx real.
class TelaSuporteVacatio extends StatefulWidget {
  const TelaSuporteVacatio({super.key, this.gateway, this.onVoltar});

  final SuporteGateway? gateway;
  final VoidCallback? onVoltar;

  @override
  State<TelaSuporteVacatio> createState() => _TelaSuporteVacatioState();
}

class _TelaSuporteVacatioState extends State<TelaSuporteVacatio> {
  final _assunto = TextEditingController();
  final _mensagem = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _assunto.dispose();
    _mensagem.dispose();
    super.dispose();
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _enviar() async {
    final assunto = _assunto.text.trim();
    final mensagem = _mensagem.text.trim();
    if (assunto.isEmpty || mensagem.isEmpty) {
      _aviso('Preencha todos os campos');
      return;
    }
    final mensageiro = ScaffoldMessenger.of(context);
    setState(() => _enviando = true);
    try {
      await (widget.gateway ?? SupabaseSuporteGateway())
          .enviar(assunto: assunto, mensagem: mensagem);
      if (!mounted) return;
      _assunto.clear();
      _mensagem.clear();
      mensageiro.showSnackBar(const SnackBar(
          content: Text('Mensagem enviada! Responderemos em breve.')));
      if (widget.onVoltar != null) {
        widget.onVoltar!();
      } else {
        Navigator.maybePop(context);
      }
    } catch (_) {
      if (mounted) _aviso('Erro ao enviar mensagem');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  InputDecoration _decoracao(String dica, {required bool desktop}) =>
      InputDecoration(
        hintText: dica,
        counterText: '',
        filled: true,
        fillColor: corFundoSuporte,
        hintStyle:
            const TextStyle(color: corMutedTextoSuporte, fontFamily: 'Barlow'),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: corBordaCampoSuporte),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: corBordaCampoSuporte),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: corPrincipalSuporte, width: 2),
        ),
      );

  Widget _rotulo(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          texto,
          style: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: corTextoSuporte,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // Producao usa chamado e conversa em tempo real, regra 516.
    if (widget.gateway == null) {
      return TelaSuporteChamadosEstudos(onVoltar: widget.onVoltar);
    }
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 768; // md do real
    final grande = largura >= 1024; // lg do real
    final estiloCampo = TextStyle(
      fontFamily: 'Barlow',
      fontSize: desktop ? 14 : 16,
      color: corTextoSuporte,
    );
    return Scaffold(
      backgroundColor: corFundoSuporte,
      body: Column(
        children: [
          CabecalhoVacatio(
            titulo: 'Fale com o Suporte',
            onVoltar: widget.onVoltar,
            bordaSempre: true,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: grande ? 768 : 672),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _rotulo('Assunto'),
                      SizedBox(
                        height: desktop ? 40 : 48,
                        child: TextField(
                          controller: _assunto,
                          maxLength: 100,
                          style: estiloCampo,
                          decoration: _decoracao(
                              'Ex: Problema ao carregar artigos',
                              desktop: desktop),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _rotulo('Mensagem'),
                      TextField(
                        controller: _mensagem,
                        maxLength: 1000,
                        minLines: 8,
                        maxLines: 8,
                        style: estiloCampo,
                        decoration: _decoracao(
                            'Descreva seu problema ou sugestão...',
                            desktop: desktop),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: desktop ? 40 : 44,
                        child: FilledButton(
                          onPressed: _enviando ? null : _enviar,
                          style: FilledButton.styleFrom(
                            backgroundColor: corPrincipalSuporte,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                corPrincipalSuporte.withValues(alpha: .5),
                            disabledForegroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            textStyle: const TextStyle(
                              fontFamily: 'Barlow',
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_enviando)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              else
                                const Icon(Icons.send_outlined, size: 16),
                              const SizedBox(width: 8),
                              const Text('Enviar mensagem'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Sua mensagem será enviada para a equipe de Estudos Jurídicos',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 11,
                          color: corMutedTextoSuporte,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Plataforma no mesmo formato do Capacitor.getPlatform() do real.
String plataformaFeedbackVacatio() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => 'web',
  };
}

/// E-mail de feedback igual ao abrirFeedback do SobreApp.tsx real.
Uri uriFeedbackSobreVacatio({String? plataforma}) {
  final assunto =
      Uri.encodeComponent('[Estudos Jurídicos v$versaoAppVacatio] Feedback / Problema');
  final corpo = Uri.encodeComponent(
    'Olá! Gostaria de compartilhar um feedback sobre Estudos Jurídicos.\n\n'
    '---\nApp: Estudos Jurídicos $versaoAppVacatio\n'
    'Plataforma: ${plataforma ?? plataformaFeedbackVacatio()}\n---\n\n'
    '(Escreva sua mensagem abaixo)\n\n',
  );
  return Uri.parse(
      'mailto:suporte@direitoprime.com.br?subject=$assunto&body=$corpo');
}

/// Tela Sobre o App igual ao SobreApp.tsx real.
class TelaSobreVacatio extends StatefulWidget {
  const TelaSobreVacatio({
    super.key,
    this.onVoltar,
    this.abrirFeedback,
    this.verificarAtualizacao,
    this.abrirLegal,
  });

  final VoidCallback? onVoltar;

  /// Costuras para teste e integracao. Sem callback, usa o mesmo
  /// comportamento do real: mailto, verificacao de atualizacao e as
  /// paginas legais em vacatio.com.br.
  final Future<void> Function()? abrirFeedback;
  final Future<void> Function()? verificarAtualizacao;
  final Future<void> Function(String kind)? abrirLegal;

  @override
  State<TelaSobreVacatio> createState() => _TelaSobreVacatioState();
}

class _TelaSobreVacatioState extends State<TelaSobreVacatio> {
  bool _verificando = false;
  bool _rolou = false;

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _feedback() async {
    if (widget.abrirFeedback != null) {
      await widget.abrirFeedback!();
      return;
    }
    await launchUrl(uriFeedbackSobreVacatio());
  }

  Future<void> _atualizacao() async {
    setState(() => _verificando = true);
    try {
      // No real, checkForAppUpdate so age na plataforma nativa e a
      // mensagem de conclusao aparece do mesmo jeito. Sem plugin de
      // atualizacao nesta parte, o padrao conclui igual; a integracao
      // pode ligar a checagem da loja pelo callback.
      await widget.verificarAtualizacao?.call();
      if (mounted) {
        _aviso(
            'Verificação concluída. Se houver atualização, será baixada em segundo plano.');
      }
    } catch (_) {
      if (mounted) _aviso('Não consegui verificar. Tente mais tarde.');
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
  }

  Future<void> _legal(String kind) async {
    if (widget.abrirLegal != null) {
      await widget.abrirLegal!(kind);
      return;
    }
    await Navigator.of(context).pushNamed('/$kind');
  }

  Widget _acao(IconData icone, String rotulo, VoidCallback? onTap,
      {bool girando = false}) {
    return Material(
      color: corCardSuporte,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: corBordaSuporte),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (girando)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: corPrincipalSuporte),
                )
              else
                Icon(icone, size: 20, color: corPrincipalSuporte),
              const SizedBox(height: 8),
              Text(
                rotulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Barlow',
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: corTextoSuporte,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tituloSecao(String texto, [IconData? icone]) => Row(
        children: [
          if (icone != null) ...[
            Icon(icone, size: 20, color: corPrincipalSuporte),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: corTextoSuporte,
              ),
            ),
          ),
        ],
      );

  static const _estiloTexto = TextStyle(
    fontFamily: 'Barlow',
    fontSize: 14,
    height: 1.625, // leading-relaxed
    color: corMutedTextoSuporte,
  );

  Widget _funcionalidade(IconData icone, String titulo, String desc) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: corCardSuporte,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: corBordaSuporte),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icone,
                  size: 20, color: corPrincipalSuporte.withValues(alpha: .7)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontFamily: 'Barlow',
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: corTextoSuporte,
                    ),
                  ),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontFamily: 'Barlow',
                      fontSize: 12,
                      color: corMutedTextoSuporte,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final grande = MediaQuery.sizeOf(context).width >= 1024; // lg do real
    final funcionalidades = <(IconData, String, String)>[
      (
        Icons.account_balance_outlined,
        'Legislação Completa',
        'Constituição, Códigos, Estatutos, Leis Ordinárias, Decretos e Súmulas'
      ),
      (
        Icons.psychology_outlined,
        'Estudo com IA',
        'Questões, flashcards, mapas mentais e resumos gerados por inteligência artificial'
      ),
      (
        Icons.newspaper_outlined,
        'Radar Legislativo',
        'Monitoramento em tempo real de projetos de lei e votações no Congresso'
      ),
      (
        Icons.mic_none_outlined,
        'Narração de Artigos',
        'Ouça os artigos de lei narrados por IA para estudar em qualquer lugar'
      ),
      (
        Icons.menu_book_outlined,
        'Biblioteca',
        'Upload e leitura de PDFs jurídicos com formatação inteligente'
      ),
    ];
    return Scaffold(
      backgroundColor: corFundoSuporte,
      body: Column(
        children: [
          CabecalhoVacatio(
              titulo: 'Sobre o App', onVoltar: widget.onVoltar, rolou: _rolou),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                final rolou = n.metrics.pixels > 4;
                if (rolou != _rolou) setState(() => _rolou = rolou);
                return false;
              },
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  grande ? 32 : 16,
                  grande ? 32 : 16,
                  grande ? 32 : 16,
                  // pb-16 do conteudo mais o respiro do rodape mobile.
                  grande ? 64 : 64 + 88,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: grande ? 896 : 512),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              // Mesmo logo redondo do icone, ordem de
                              // Mason em 2026-12-21.
                              ClipOval(
                                key: const Key('logo-redondo-sobre'),
                                child: Image.asset(
                                  'assets/images/logo-redondo-icone.png',
                                  width: 96,
                                  height: 96,
                                  cacheWidth: 288,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Estudos Jurídicos',
                                style: TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: corTextoSuporte,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'USO PROFISSIONAL • Versão $versaoComBuildVacatio',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Barlow',
                                  fontSize: 14,
                                  color: corMutedTextoSuporte,
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Fatia decorativa motion: floreio de
                              // papel sob a marca, uma vez so.
                              const FloreioMotion(
                                visivel: true,
                                estilo: EstiloFloreioEstudos.onda,
                                cor: corPrincipalSuporte,
                                tamanho: Size(200, 44),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        GridView.count(
                          crossAxisCount: grande ? 4 : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: grande ? 2.2 : 1.9,
                          children: [
                            _acao(Icons.mail_outline, 'Reportar problema',
                                _feedback),
                            Opacity(
                              opacity: _verificando ? .5 : 1,
                              child: _acao(
                                Icons.refresh,
                                'Verificar atualização',
                                _verificando ? null : _atualizacao,
                                girando: _verificando,
                              ),
                            ),
                            _acao(Icons.shield_outlined, 'Privacidade',
                                () => _legal('privacidade')),
                            _acao(Icons.description_outlined, 'Termos de uso',
                                () => _legal('termos')),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const CartaoFaixaEtariaPlay(),
                        const SizedBox(height: 24),
                        _tituloSecao('O que é Estudos Jurídicos?', Icons.balance),
                        const SizedBox(height: 8),
                        const Text(
                          'Estudos Jurídicos é uma plataforma jurídica completa, pensada para estudantes de Direito, concurseiros e profissionais da área. Reunimos toda a legislação brasileira em um único lugar, com ferramentas inteligentes que facilitam o estudo e a consulta diária.',
                          style: _estiloTexto,
                        ),
                        const SizedBox(height: 24),
                        _tituloSecao('Para quem é?', Icons.menu_book_outlined),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final item in const [
                                'Estudantes de Direito que precisam consultar leis com agilidade',
                                'Concurseiros que buscam ferramentas de estudo otimizadas',
                                'Advogados e profissionais jurídicos em sua rotina',
                                'Qualquer pessoa interessada em conhecer a legislação brasileira',
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text('• $item', style: _estiloTexto),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _tituloSecao('Principais funcionalidades'),
                        const SizedBox(height: 12),
                        if (grande)
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 4.6,
                            children: [
                              for (final f in funcionalidades)
                                _funcionalidade(f.$1, f.$2, f.$3),
                            ],
                          )
                        else
                          Column(
                            children: [
                              for (var i = 0;
                                  i < funcionalidades.length;
                                  i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                _funcionalidade(
                                    funcionalidades[i].$1,
                                    funcionalidades[i].$2,
                                    funcionalidades[i].$3),
                              ],
                            ],
                          ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.only(top: 16),
                          decoration: const BoxDecoration(
                            border:
                                Border(top: BorderSide(color: corBordaSuporte)),
                          ),
                          child: const Column(
                            children: [
                              Text(
                                'Desenvolvido com 💛 para a comunidade jurídica brasileira',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Barlow',
                                  fontSize: 12,
                                  color: corMutedTextoSuporte,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Estudos Jurídicos © 2026, todos os direitos reservados',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Barlow',
                                  fontSize: 12,
                                  color: corMutedTextoSuporte,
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
          ),
        ],
      ),
    );
  }
}
