// Newsletter convertida do Vacatio real: pages/Newsletter.tsx, rota
// /newsletter. Mesmo Supabase da VPS, tabela newsletter_subscriptions,
// mesmas preferencias, topicos, leis monitoradas do LEIS_CATALOG e
// mesmos textos, cores e medidas do real.
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'cabecalho_pagina_vacatio.dart';
import 'motion_cenas_estudos.dart';
import 'main.dart'
    show
        Lei,
        catalogoCompleto,
        corBorda,
        corCard,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto;

/// Preferencias do real, com os mesmos padroes: tudo ligado e nenhuma
/// lei monitorada. Mapa salvo sem uma chave conta como desligado,
/// igual ao undefined do real.
class PreferenciasNewsletter {
  const PreferenciasNewsletter({
    this.noticias = true,
    this.leisDoDia = true,
    this.radarLegislativo = true,
    this.leisMonitoradas = const [],
  });

  final bool noticias;
  final bool leisDoDia;
  final bool radarLegislativo;
  final List<String> leisMonitoradas;

  factory PreferenciasNewsletter.fromJson(Object? bruto) {
    if (bruto is! Map) return const PreferenciasNewsletter();
    final j = bruto.cast<String, dynamic>();
    return PreferenciasNewsletter(
      noticias: j['noticias'] == true,
      leisDoDia: j['leis_do_dia'] == true,
      radarLegislativo: j['radar_legislativo'] == true,
      leisMonitoradas: ((j['leis_monitoradas'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'noticias': noticias,
    'leis_do_dia': leisDoDia,
    'radar_legislativo': radarLegislativo,
    'leis_monitoradas': leisMonitoradas,
  };

  PreferenciasNewsletter copyWith({
    bool? noticias,
    bool? leisDoDia,
    bool? radarLegislativo,
    List<String>? leisMonitoradas,
  }) => PreferenciasNewsletter(
    noticias: noticias ?? this.noticias,
    leisDoDia: leisDoDia ?? this.leisDoDia,
    radarLegislativo: radarLegislativo ?? this.radarLegislativo,
    leisMonitoradas: leisMonitoradas ?? this.leisMonitoradas,
  );

  /// toggleLei do real: tabela_nome entra ou sai da lista.
  PreferenciasNewsletter alternarLei(String tabela) => copyWith(
    leisMonitoradas: leisMonitoradas.contains(tabela)
        ? leisMonitoradas.where((l) => l != tabela).toList()
        : [...leisMonitoradas, tabela],
  );
}

/// Linha de newsletter_subscriptions do usuario logado.
class AssinaturaNewsletter {
  const AssinaturaNewsletter({
    required this.id,
    required this.ativo,
    required this.email,
    required this.preferencias,
  });

  final String id;
  final bool ativo;
  final String email;
  final PreferenciasNewsletter preferencias;

  factory AssinaturaNewsletter.fromJson(Map<String, dynamic> j) =>
      AssinaturaNewsletter(
        id: j['id']?.toString() ?? '',
        ativo: j['ativo'] == true,
        email: j['email']?.toString() ?? '',
        preferencias: PreferenciasNewsletter.fromJson(j['preferencias']),
      );
}

typedef CarregarNewsletterVacatio = Future<AssinaturaNewsletter?> Function();
typedef SalvarNewsletterVacatio = Future<void> Function({
  String? id,
  required String email,
  required bool ativo,
  required PreferenciasNewsletter preferencias,
});

User? _usuarioAtual() => supabaseAnonKeyVacatio.isEmpty
    ? null
    : Supabase.instance.client.auth.currentUser;

Future<AssinaturaNewsletter?> _carregarSupabase() async {
  final usuario = _usuarioAtual();
  if (usuario == null) return null;
  final data = await Supabase.instance.client
      .from('newsletter_subscriptions')
      .select('id, email, ativo, preferencias')
      .eq('user_id', usuario.id)
      .maybeSingle();
  if (data == null) return null;
  return AssinaturaNewsletter.fromJson(data);
}

Future<void> _salvarSupabase({
  String? id,
  required String email,
  required bool ativo,
  required PreferenciasNewsletter preferencias,
}) async {
  final usuario = _usuarioAtual();
  if (usuario == null) throw StateError('sem usuario logado');
  final payload = {
    'user_id': usuario.id,
    'email': email,
    'ativo': ativo,
    'preferencias': preferencias.toJson(),
  };
  final db = Supabase.instance.client.from('newsletter_subscriptions');
  if (id != null) {
    await db.update(payload).eq('id', id);
  } else {
    await db.insert(payload);
  }
}

/// Leis da grade principal do real: constituicoes e codigos do catalogo.
List<Lei> get leisPrincipaisNewsletter => catalogoCompleto
    .where((l) => l.tipo == 'constituicao' || l.tipo == 'codigo')
    .toList();

/// Leis do details do real: estatutos e leis especiais.
List<Lei> get leisEspeciaisNewsletter => catalogoCompleto
    .where((l) => l.tipo != 'constituicao' && l.tipo != 'codigo')
    .toList();

class TelaNewsletterVacatio extends StatefulWidget {
  const TelaNewsletterVacatio({
    super.key,
    this.onVoltar,
    this.carregar,
    this.salvar,
    this.emailInicial,
  });

  final VoidCallback? onVoltar;

  /// Injetaveis para teste. Sem eles, usa o mesmo Supabase do real.
  final CarregarNewsletterVacatio? carregar;
  final SalvarNewsletterVacatio? salvar;
  final String? emailInicial;

  @override
  State<TelaNewsletterVacatio> createState() => _TelaNewsletterVacatioState();
}

class _TelaNewsletterVacatioState extends State<TelaNewsletterVacatio> {
  bool _carregando = true;
  bool _salvando = false;
  bool _ativo = false;
  bool _especiaisAbertas = false;
  String? _subId;
  PreferenciasNewsletter _prefs = const PreferenciasNewsletter();
  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();
    // Igual ao real: o e-mail comeca sendo o do usuario logado.
    _email = TextEditingController(
      text: widget.emailInicial ?? _usuarioAtual()?.email ?? '',
    );
    _carregar();
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final assinatura = await (widget.carregar ?? _carregarSupabase)();
      if (!mounted) return;
      if (assinatura != null) {
        setState(() {
          _subId = assinatura.id;
          _ativo = assinatura.ativo;
          _email.text = assinatura.email;
          _prefs = assinatura.preferencias;
        });
      }
    } catch (_) {
      // Sem assinatura legivel, o formulario abre nos padroes do real.
    }
    if (mounted) setState(() => _carregando = false);
  }

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    try {
      await (widget.salvar ?? _salvarSupabase)(
        id: _subId,
        email: _email.text,
        ativo: _ativo,
        preferencias: _prefs,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _ativo ? 'Newsletter ativado!' : 'Newsletter desativado',
          ),
        ),
      );
      // Igual ao real: assinatura nova recarrega para pegar o id.
      if (_subId == null) await _carregar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao salvar preferências')),
        );
      }
    }
    if (mounted) setState(() => _salvando = false);
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: corFundo,
      body: Column(
        children: [
          CabecalhoPaginaVacatio(
            titulo: 'Newsletter Diário',
            subtitulo: 'Receba um resumo jurídico no seu e-mail todo dia',
            onVoltar: widget.onVoltar ?? () => Navigator.maybePop(context),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: corPrincipal.withValues(alpha: .15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.mail_outline,
                size: 20,
                color: corPrincipal,
              ),
            ),
          ),
          Expanded(
            child: _carregando
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 80),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: corPrincipal,
                        ),
                      ),
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      largura >= 1024 ? 32 : (largura >= 640 ? 24 : 16),
                      24,
                      largura >= 1024 ? 32 : (largura >= 640 ? 24 : 16),
                      112,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: largura >= 1024 ? 768 : 576,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _cartaoAtivo(),
                              const SizedBox(height: 24),
                              _campoEmail(),
                              const SizedBox(height: 24),
                              _topicos(),
                              const SizedBox(height: 24),
                              _leisMonitoradas(),
                              const SizedBox(height: 24),
                              _botaoSalvar(),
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

  Widget _cartaoAtivo() {
    // Fatia decorativa motion: feixe de borda enquanto a
    // assinatura esta ativa, pausando fora de vista.
    return CenaPausavelMotion(
      filho: FeixeBordaMotion(
        ativo: _ativo,
        raio: 12,
        filho: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: corBorda),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [corPrincipal, corPrincipal.withValues(alpha: .8)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_none,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Newsletter Ativo',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: corTexto,
                  ),
                ),
                Text(
                  'Receber e-mail diário às 7h',
                  style: TextStyle(fontSize: 11, color: corMutedTexto),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Newsletter Ativo',
            toggled: _ativo,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => setState(() => _ativo = !_ativo),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 28,
                decoration: BoxDecoration(
                  color: _ativo ? corPrincipal : corMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 200),
                  alignment: _ativo
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: _ativo ? 0 : 4,
                      right: _ativo ? 4 : 0,
                    ),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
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

  Widget _campoEmail() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'E-mail de envio',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 14,
            color: corTexto,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14, color: corTexto),
          decoration: InputDecoration(
            hintText: 'seu@email.com',
            hintStyle: const TextStyle(fontSize: 14, color: corMutedTexto),
            filled: true,
            fillColor: corCard,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: corBorda),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: corBorda),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: corPrincipal),
            ),
          ),
        ),
      ],
    );
  }

  Widget _topicos() {
    final topicos =
        <(String, String, IconData, List<Color>, bool, VoidCallback)>[
          (
            'Notícias Jurídicas',
            'Principais notícias da Câmara e portais jurídicos',
            Icons.newspaper_outlined,
            const [Color(0xFF3B82F6), Color(0xFF0891B2)],
            _prefs.noticias,
            () => setState(
              () => _prefs = _prefs.copyWith(noticias: !_prefs.noticias),
            ),
          ),
          (
            'Leis do Dia',
            'Resenha diária do DOU — atos e normas publicados',
            Icons.menu_book_outlined,
            const [Color(0xFF10B981), Color(0xFF16A34A)],
            _prefs.leisDoDia,
            () => setState(
              () => _prefs = _prefs.copyWith(leisDoDia: !_prefs.leisDoDia),
            ),
          ),
          (
            'Radar Legislativo',
            'PLs em tramitação, votação e sanção',
            Icons.radar_outlined,
            const [Color(0xFF8B5CF6), Color(0xFF9333EA)],
            _prefs.radarLegislativo,
            () => setState(
              () => _prefs = _prefs.copyWith(
                radarLegislativo: !_prefs.radarLegislativo,
              ),
            ),
          ),
        ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tópicos do Newsletter',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: corTexto,
          ),
        ),
        for (var i = 0; i < topicos.length; i++) ...[
          const SizedBox(height: 12),
          _cartaoTopico(topicos[i], i),
        ],
      ],
    );
  }

  Widget _cartaoTopico(
    (String, String, IconData, List<Color>, bool, VoidCallback) topico,
    int indice,
  ) {
    final (rotulo, desc, icone, cores, ativo, aoTocar) = topico;
    // Entrada igual ao motion do real: sobe 10 e aparece, atraso por item.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + indice * 50),
      curve: Curves.easeOut,
      builder: (context, valor, filho) => FadeTransition(
        opacity: AlwaysStoppedAnimation<double>(valor),
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - valor)),
          child: filho,
        ),
      ),
      child: Material(
        color: ativo ? corPrincipal.withValues(alpha: .10) : corCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: ativo ? corPrincipal.withValues(alpha: .40) : corBorda,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: cores,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icone, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rotulo,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corTexto,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        style: const TextStyle(
                          fontSize: 11,
                          color: corMutedTexto,
                        ),
                      ),
                    ],
                  ),
                ),
                if (ativo)
                  const Icon(Icons.check, size: 16, color: corPrincipal),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _leisMonitoradas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Leis Monitoradas',
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: corTexto,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Selecione quais leis deseja receber alertas de alteração',
          style: TextStyle(fontSize: 11, color: corMutedTexto),
        ),
        const SizedBox(height: 12),
        _gradeLeis(leisPrincipaisNewsletter),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => setState(() => _especiaisAbertas = !_especiaisAbertas),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Ver Estatutos e Leis Especiais ▸',
              style: TextStyle(fontSize: 12, color: corMutedTexto),
            ),
          ),
        ),
        if (_especiaisAbertas) ...[
          const SizedBox(height: 8),
          _gradeLeis(leisEspeciaisNewsletter),
        ],
      ],
    );
  }

  Widget _gradeLeis(List<Lei> leis) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: leis.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        mainAxisExtent: 52,
      ),
      itemBuilder: (context, i) {
        final lei = leis[i];
        final selecionada = _prefs.leisMonitoradas.contains(lei.tabela);
        return Material(
          color: selecionada ? corPrincipal.withValues(alpha: .10) : corCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: selecionada
                  ? corPrincipal.withValues(alpha: .40)
                  : corBorda,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () =>
                setState(() => _prefs = _prefs.alternarLei(lei.tabela)),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      if (selecionada) ...[
                        const Icon(Icons.check, size: 12, color: corPrincipal),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          lei.sigla,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w400,
                            color: selecionada ? corTexto : corMutedTexto,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lei.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 14 / 10,
                      color: (selecionada ? corTexto : corMutedTexto)
                          .withValues(alpha: .7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _botaoSalvar() {
    final habilitado = !_salvando && _email.text.isNotEmpty;
    return AnimatedOpacity(
      opacity: habilitado ? 1 : .5,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: Material(
        color: corPrincipal,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: habilitado ? _salvar : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: _salvando
                      ? const SizedBox(
                          key: ValueKey('salvando'),
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.send_outlined,
                          key: ValueKey('enviar'),
                          size: 16,
                          color: Colors.white,
                        ),
                ),
                const SizedBox(width: 8),
                Text(
                  _salvando ? 'Salvando...' : 'Salvar Preferências',
                  style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
