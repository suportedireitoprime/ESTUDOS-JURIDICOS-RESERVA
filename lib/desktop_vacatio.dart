import 'package:material_ui/material_ui.dart';
import 'foto_pessoa_estudos.dart';

import 'design_vacatio.dart' show BrilhoDiscretoVacatio;

/// Regra permanente de Mason (2026-12-17): o Vacatio Flutter em tela de
/// computador e igual ao site do Vacatio. A partir de 1024px, mesmo ponto
/// de corte do site (use-desktop), entra o menu lateral esquerdo de 248px
/// recolhivel para 76px. O dock de cinco abas e so do celular e o
/// desktop ganhou menu flutuante proprio no rodape em 2026-12-21,
/// ordem de Mason igual ao Vacatio, ver MenuFlutuanteDesktopVacatio. Secoes da home seguem o tamanho
/// do site: Dia a Dia do Vade Mecum em 8 colunas, cartao de no maximo
/// 74px, Explorar
/// Catalogo em grade completa e Areas do Direito em grade.
const breakpointDesktopVacatio = 1024.0;

bool ehDesktopVacatio(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= breakpointDesktopVacatio;

const _vermelho = Color(0xFFFF2E55);
const _fundoMenu = Color(0xFF2A2C31);

class ItemMenuDesktopVacatio {
  const ItemMenuDesktopVacatio(this.id, this.rotulo, this.icone, {this.atalho});
  final String id;
  final String rotulo;
  final IconData icone;
  final String? atalho;
}

/// Mesmos grupos, ordem e rotulos de rotasMenuDesktop do Vacatio real.
/// Funcoes Admin fica fora: no site so aparece para admin logado.
const gruposMenuDesktopVacatio = <(String, List<ItemMenuDesktopVacatio>)>[
  (
    'Navegação',
    [
      ItemMenuDesktopVacatio('inicio', 'Início', Icons.home_outlined),
      ItemMenuDesktopVacatio(
          'vade-mecum', 'Vade Mecum', Icons.balance_outlined),
      ItemMenuDesktopVacatio(
          'biblioteca', 'Biblioteca', Icons.menu_book_outlined),
      ItemMenuDesktopVacatio('pilulas', 'Pílulas', Icons.medication_outlined),
      ItemMenuDesktopVacatio(
          'tutoriais', 'Tutoriais', Icons.play_circle_outline),
      ItemMenuDesktopVacatio(
          'blog', 'Blog Jurídico', Icons.description_outlined),
      ItemMenuDesktopVacatio('feed', 'Feed', Icons.newspaper_outlined),
      ItemMenuDesktopVacatio('radar', 'Radar', Icons.radar_outlined),
      ItemMenuDesktopVacatio('boletins', 'Boletins', Icons.movie_outlined),
      ItemMenuDesktopVacatio(
          'novidades', 'Novidades', Icons.notifications_none),
      // Regra 665: item Ferramentas fora do menu desktop.
    ]
  ),
  (
    'Estudar',
    [
      ItemMenuDesktopVacatio('praticar', 'Praticar', Icons.my_location),
      ItemMenuDesktopVacatio(
          'professor', 'Professor', Icons.school_outlined),
      ItemMenuDesktopVacatio(
          'jurisprudencia', 'Jurisprudência', Icons.gavel_outlined),
      ItemMenuDesktopVacatio(
          'audioaulas', 'Audioaulas', Icons.headphones_outlined),
      ItemMenuDesktopVacatio(
          'resumos', 'Resumos Jurídicos', Icons.note_alt_outlined),
      ItemMenuDesktopVacatio(
          'mapas-mentais', 'Mapas Mentais', Icons.hub_outlined),
    ]
  ),
  (
    'Meu Espaço',
    [
      ItemMenuDesktopVacatio('busca', 'Pesquisar', Icons.search,
          atalho: 'Ctrl+K'),
      ItemMenuDesktopVacatio('meu-espaco', 'Meu Espaço', Icons.person_outline),
      ItemMenuDesktopVacatio('favoritos', 'Favoritos', Icons.favorite_border),
      ItemMenuDesktopVacatio('grifos', 'Grifos', Icons.highlight_outlined),
      ItemMenuDesktopVacatio('recentes', 'Recentes', Icons.schedule),
      ItemMenuDesktopVacatio(
          'anotacoes', 'Anotações', Icons.edit_note_outlined),
      ItemMenuDesktopVacatio(
          'pessoal-leis', 'Minhas leis', Icons.balance_outlined),
      ItemMenuDesktopVacatio(
          'pessoal-artigos', 'Meus artigos', Icons.favorite_border),
      ItemMenuDesktopVacatio(
          'pessoal-livros', 'Meus livros', Icons.menu_book_outlined),
      ItemMenuDesktopVacatio(
          'pessoal-filmes', 'Meus filmes', Icons.movie_outlined),
      ItemMenuDesktopVacatio(
          'pessoal-avisos', 'Meus avisos', Icons.notifications_active_outlined),
      ItemMenuDesktopVacatio('pessoal-jurisprudencias',
          'Minhas jurisprudências', Icons.gavel_outlined),
      ItemMenuDesktopVacatio(
          'pessoal-tematicas', 'Filmes favoritos', Icons.local_movies_outlined),
    ]
  ),
  (
    'Sistema',
    [
      ItemMenuDesktopVacatio(
          'lembretes', 'Meus Lembretes', Icons.alarm_outlined),
      ItemMenuDesktopVacatio('lembretes-estudo', 'Lembretes de estudo',
          Icons.notifications_outlined),
      ItemMenuDesktopVacatio('lembretes-preferencias',
          'Preferências de lembretes', Icons.tune_outlined),
      ItemMenuDesktopVacatio(
          'offline', 'Offline', Icons.cloud_download_outlined),
      ItemMenuDesktopVacatio(
          'configuracoes', 'Configurações', Icons.settings_outlined),
    ]
  ),
];

/// DesktopSidebar do Vacatio real convertido: 248px aberto, 76px recolhido,
/// fundo #0D0D10, marca no topo, grupos com titulo, item ativo com fundo
/// branco translucido e barra vermelha a esquerda, Inicio com placa
/// vermelha permanente no icone, perfil no rodape do menu lateral.
class MenuLateralDesktopVacatio extends StatefulWidget {
  const MenuLateralDesktopVacatio({
    super.key,
    required this.itemAtivo,
    required this.onSelecionar,
    this.nomePerfil = 'Usuário',
    this.avatarUrl,
  });
  final String itemAtivo;
  final void Function(String id) onSelecionar;
  final String nomePerfil;
  final String? avatarUrl;
  @override
  State<MenuLateralDesktopVacatio> createState() =>
      _MenuLateralDesktopVacatioState();
}

class _MenuLateralDesktopVacatioState extends State<MenuLateralDesktopVacatio> {
  bool _recolhido = false;

  Widget _item(ItemMenuDesktopVacatio item) {
    final ativo = widget.itemAtivo == item.id;
    final inicio = item.id == 'inicio';
    return Semantics(
      label: item.rotulo,
      button: true,
      selected: ativo,
      onTap: () => widget.onSelecionar(item.id),
      child: ExcludeSemantics(
        child: Tooltip(
      message: _recolhido ? item.rotulo : '',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => widget.onSelecionar(item.id),
        child: Container(
          padding: EdgeInsets.symmetric(
              horizontal: _recolhido ? 8 : 12, vertical: 10),
          decoration: BoxDecoration(
            color: ativo && !inicio
                ? Colors.white.withValues(alpha: .08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: ativo && !inicio
                ? Border(
                    top: BorderSide(color: Colors.white.withValues(alpha: .08)))
                : null,
          ),
          child: Stack(clipBehavior: Clip.none, children: [
            if (ativo)
              const Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  child: BrilhoDiscretoVacatio(alfa: .14),
                ),
              ),
            if (ativo)
              Positioned(
                left: _recolhido ? -8 : -12,
                top: 2,
                child: Container(
                  width: 3,
                  height: 24,
                  decoration: const BoxDecoration(
                    borderRadius:
                        BorderRadius.horizontal(right: Radius.circular(999)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFF5C7A), _vermelho],
                    ),
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: _recolhido
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: inicio
                      ? BoxDecoration(
                          color: _vermelho,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                                color: _vermelho.withValues(alpha: .35),
                                blurRadius: 16,
                                offset: const Offset(0, 6)),
                          ],
                        )
                      : null,
                  child: Icon(item.icone,
                      size: inicio ? 18 : 21,
                      color: inicio ? Colors.white : _vermelho),
                ),
                if (!_recolhido) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(item.rotulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 13.5,
                          fontWeight: ativo ? FontWeight.w400 : FontWeight.w400,
                          color: ativo
                              ? Colors.white
                              : Colors.white.withValues(alpha: .65),
                        )),
                  ),
                  if (item.atalho != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .06),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .1)),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(item.atalho!,
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.white.withValues(alpha: .4))),
                    ),
                ],
              ],
            ),
          ]),
        ),
      ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        width: _recolhido ? 76 : 264,
        decoration: BoxDecoration(
          color: _fundoMenu,
          border: Border(
              right: BorderSide(color: Colors.white.withValues(alpha: .07))),
        ),
        child: Column(children: [
          Container(
            height: 68,
            padding: EdgeInsets.symmetric(horizontal: _recolhido ? 8 : 12),
            decoration: BoxDecoration(
              border: Border(
                  bottom:
                      BorderSide(color: Colors.white.withValues(alpha: .06))),
            ),
            child: Row(
              mainAxisAlignment: _recolhido
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Semantics(
                    label: 'Estudos Jurídicos, Início',
                    button: true,
                    onTap: () => widget.onSelecionar('inicio'),
                    child: ExcludeSemantics(
                      child: InkWell(
                  onTap: () => widget.onSelecionar('inicio'),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .8)),
                        color: Colors.transparent,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Transform.scale(
                        scale: 1.08,
                          child: Image.asset(
                              'assets/images/logo-estudos-juridicos.webp',
                              cacheWidth: 144,
                              fit: BoxFit.contain),
                      ),
                    ),
                    if (!_recolhido) ...[
                      const SizedBox(width: 10),
                      const Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Estudos Jurídicos',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.visible,
                              style: TextStyle(
                                fontFamily: 'PlayfairDisplay',
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                                height: 1,
                                color: Colors.white,
                              )),
                          SizedBox(height: 4),
                          Text('USO PROFISSIONAL',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.1,
                                height: 1,
                                color: Color(0xE6E61942),
                              )),
                        ],
                          ),
                        ),
                      ),
                    ],
                  ]),
                      ),
                    ),
                  ),
                ),
                if (!_recolhido)
                  IconButton(
                    tooltip: 'Recolher menu lateral',
                    onPressed: () => setState(() => _recolhido = true),
                    icon: const Icon(Icons.view_sidebar_outlined,
                        size: 16, color: _vermelho),
                  ),
              ],
            ),
          ),
          if (_recolhido)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: IconButton(
                tooltip: 'Expandir menu lateral',
                onPressed: () => setState(() => _recolhido = false),
                icon: const Icon(Icons.view_sidebar_outlined,
                    size: 16, color: _vermelho),
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              children: [
                for (final (grupo, itens) in gruposMenuDesktopVacatio) ...[
                  if (!_recolhido)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      child: Text(grupo.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.8,
                            color: Colors.white.withValues(alpha: .35),
                          )),
                    ),
                  for (final item in itens) _item(item),
                  const SizedBox(height: 12),
                  Divider(
                      height: 1, color: Colors.white.withValues(alpha: .06)),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0A0D),
              border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: .07))),
            ),
            child: Semantics(
              label: 'Meu Perfil, ${widget.nomePerfil}',
              button: true,
              onTap: () => widget.onSelecionar('perfil'),
              child: ExcludeSemantics(
                child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => widget.onSelecionar('perfil'),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: _recolhido ? 6 : 10, vertical: 8),
                child: Row(
                  mainAxisAlignment: _recolhido
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    FotoPessoaEstudos(
                      nome: widget.nomePerfil,
                      fotoUrl: widget.avatarUrl,
                      tamanho: 36,
                    ),
                    if (!_recolhido) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.nomePerfil,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white,
                                )),
                            Text('Meu Perfil',
                                style: TextStyle(
                                    fontSize: 11,
                                    color:
                                        Colors.white.withValues(alpha: .45))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
                ),
              ),
            ),
          ),
        ]),
      );
}

/// Menu flutuante de rodape do desktop, ordem de Mason em
/// 2026-12-21 igual ao Vacatio: pilula escura flutuando no
/// rodape da area de conteudo, Professor que fala em circulo
/// vermelho elevado no centro, Questoes e Flashcards a
/// esquerda, Chat e Simulados a direita. So desktop, a
/// partir de 1024px, e so no Inicio de verdade, regra 630
/// de Wesley em 2026-12-25: fora do Inicio, inclusive
/// pagina empurrada por cima dele, a barra some e o menu
/// lateral continua. Celular mantem o dock de cinco abas.
/// Lei aberta esconde o menu junto do lateral, para nao
/// cobrir o artigo. Destino de cada item e o mesmo
/// _selecionarDesktop do menu lateral, sem rota paralela.
class MenuFlutuanteDesktopVacatio extends StatelessWidget {
  const MenuFlutuanteDesktopVacatio({
    super.key,
    required this.itemAtivo,
    required this.onSelecionar,
  });
  final String itemAtivo;
  final void Function(String id) onSelecionar;

  static const _itens = <(String, String, IconData)>[
    ('questoes', 'Questões', Icons.quiz_outlined),
    ('flashcards', 'Flashcards', Icons.style_outlined),
    ('professor', 'Professor', Icons.record_voice_over_outlined),
    ('chat', 'Chat', Icons.chat_bubble_outline),
    ('simulados', 'Simulados', Icons.timer_outlined),
  ];

  Widget _item((String, String, IconData) item) {
    final (id, rotulo, icone) = item;
    final ativo = itemAtivo == id;
    final professor = id == 'professor';
    return Expanded(
      child: Semantics(
        label: rotulo,
        button: true,
        selected: ativo,
        onTap: () => onSelecionar(id),
        child: ExcludeSemantics(
          child: InkWell(
            key: Key('menu-flutuante-desktop-$id'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => onSelecionar(id),
            child: SizedBox(
              height: 64,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (professor)
                    Positioned(
                      top: -22,
                      child: Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFF5C7A), _vermelho],
                          ),
                          border: Border.all(
                              color: const Color(0xFF181819), width: 4),
                          boxShadow: [
                            BoxShadow(
                                color: _vermelho.withValues(alpha: .45),
                                blurRadius: 22,
                                offset: const Offset(0, 8)),
                          ],
                        ),
                        child: const Icon(
                            Icons.record_voice_over_outlined,
                            size: 26,
                            color: Colors.white),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 8,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!professor)
                          Icon(icone,
                              size: 23,
                              shadows: const [
                                Shadow(
                                    color: Color(0xCC000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2)),
                              ],
                              color: ativo
                                  ? _vermelho
                                  : Colors.white.withValues(alpha: .85)),
                        if (!professor) const SizedBox(height: 3),
                        Text(rotulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 11.5,
                              fontWeight:
                                  ativo ? FontWeight.w400 : FontWeight.w400,
                              color: ativo || professor
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: .8),
                              shadows: const [
                                Shadow(
                                    color: Color(0xCC000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2)),
                              ],
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('menu-flutuante-desktop'),
        constraints: const BoxConstraints(maxWidth: 540),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        // Vazado, ordem de Wesley em 2026-12-23: sem fundo
        // cinza, sem borda e sem sombra de pilula. So icones,
        // rotulos com sombra de leitura e Professor vermelho.
        decoration: const BoxDecoration(color: Colors.transparent),
        child: Row(children: [for (final item in _itens) _item(item)]),
      );
}
