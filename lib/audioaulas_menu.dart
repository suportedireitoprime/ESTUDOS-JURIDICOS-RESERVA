// Menu principal de Audioaulas, regra 702, ordem de Wesley
// em 2026-12-31: uma porta so mostrando Materias e Lei Seca,
// com as funcoes dentro, recentes e estatistica incluidos,
// tudo linkado em destino real. Tela deferred, fora da
// abertura, sem pacote pesado novo: os cards abrem as rotas
// reais e cada funcao abre a tela real ja na secao pedida.
import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart' show voltarEstudos;
import 'rotas_deferred.dart'
    show TelaAudioaulasAcervoDeferred, TelaLeiSecaAudioDeferred;
import 'tema_estudos.dart' show BotaoVoltarEstudos;

const _fundo = Color(0xFF181819);
const _superficie = Color(0xFF2E3036);
const _muted = Color(0xFFA1A1AA);
const _corMaterias = Color(0xFFFF7A00);
const _corLeiSeca = Color(0xFF2563EB);

/// Menu principal de Audioaulas: painel, dois cards grandes,
/// Materias e Lei Seca, e a fileira de funcoes Recentes,
/// Favoritos, Baixados, Continuar ouvindo e Estatistica.
/// Nome sempre em uma linha, fundo e superficie do padrao do
/// aplicativo, regra 702.
class TelaAudioaulasMenu extends StatelessWidget {
  const TelaAudioaulasMenu({super.key});

  void _abrir(BuildContext context, Widget tela) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
  }

  void _abrirMaterias(BuildContext context, [String? secao]) {
    _abrir(context, TelaAudioaulasAcervoDeferred(secaoInicial: secao));
  }

  void _abrirLeiSeca(BuildContext context, [String? atalho]) {
    _abrir(context, TelaLeiSecaAudioDeferred(atalhoInicial: atalho));
  }

  /// Funcao que existe dos dois lados pergunta Materias ou
  /// Lei Seca e abre a secao real do lado escolhido, sem
  /// botao morto e sem duplicar a logica das telas.
  Future<void> _escolherLado(
    BuildContext context, {
    required String titulo,
    required String secaoMaterias,
    required String atalhoLeiSeca,
  }) async {
    final lado = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _superficie,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (contexto) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Escolha onde quer abrir.',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              _OpcaoLadoAudioaulas(
                chave: 'audioaulas-menu-escolha-materias',
                titulo: 'Matérias',
                subtitulo: '2.234 aulas em 19 áreas',
                icone: Icons.headphones_outlined,
                cor: _corMaterias,
                onTap: () => Navigator.of(contexto).pop('materias'),
              ),
              const SizedBox(height: 10),
              _OpcaoLadoAudioaulas(
                chave: 'audioaulas-menu-escolha-lei-seca',
                titulo: 'Lei Seca',
                subtitulo: '20.732 audioaulas em 168 leis',
                icone: Icons.menu_book_outlined,
                cor: _corLeiSeca,
                onTap: () => Navigator.of(contexto).pop('lei-seca'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || lado == null) return;
    if (lado == 'materias') {
      _abrirMaterias(context, secaoMaterias);
    } else {
      _abrirLeiSeca(context, atalhoLeiSeca);
    }
  }

  @override
  Widget build(BuildContext context) {
    final funcoes = <Widget>[
      _FuncaoMenuAudioaulas(
        chave: 'audioaulas-menu-recentes',
        titulo: 'Recentes',
        icone: Icons.history,
        onTap: () => _escolherLado(
          context,
          titulo: 'Recentes',
          secaoMaterias: 'recentes',
          atalhoLeiSeca: 'recentes',
        ),
      ),
      _FuncaoMenuAudioaulas(
        chave: 'audioaulas-menu-favoritos',
        titulo: 'Favoritos',
        icone: Icons.favorite_border,
        onTap: () => _escolherLado(
          context,
          titulo: 'Favoritos',
          secaoMaterias: 'favoritos',
          atalhoLeiSeca: 'favoritos',
        ),
      ),
      // Baixados so existe nas Materias, onde a aula grava no
      // aparelho. Abre direto, sem escolha fingida.
      _FuncaoMenuAudioaulas(
        chave: 'audioaulas-menu-baixados',
        titulo: 'Baixados',
        icone: Icons.download_outlined,
        onTap: () => _abrirMaterias(context, 'baixados'),
      ),
      _FuncaoMenuAudioaulas(
        chave: 'audioaulas-menu-continuar',
        titulo: 'Continuar ouvindo',
        icone: Icons.play_circle_outline,
        onTap: () => _escolherLado(
          context,
          titulo: 'Continuar ouvindo',
          secaoMaterias: 'continuar',
          atalhoLeiSeca: 'continuar',
        ),
      ),
      _FuncaoMenuAudioaulas(
        chave: 'audioaulas-menu-estatistica',
        titulo: 'Estatística',
        icone: Icons.bar_chart_outlined,
        onTap: () => _escolherLado(
          context,
          titulo: 'Estatística',
          secaoMaterias: 'estatistica',
          atalhoLeiSeca: 'estatistica',
        ),
      ),
    ];
    return Scaffold(
      backgroundColor: _fundo,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 14,
              16,
              28,
            ),
            children: [
              Row(
                children: [
                  BotaoVoltarEstudos(
                    tooltip: 'Voltar',
                    onPressed: () => voltarEstudos(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Audioaulas',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.only(left: 60),
                child: Text(
                  'Matérias e Lei Seca em áudio, com transcrição, recentes e estatística.',
                  style: TextStyle(color: _muted, fontSize: 13.5, height: 1.4),
                ),
              ),
              const SizedBox(height: 20),
              _CardGrandeAudioaulas(
                chave: 'audioaulas-menu-materias',
                titulo: 'Matérias',
                subtitulo: '2.234 aulas em 19 áreas',
                descricao: 'Aprenda ouvindo por área e matéria, com transcrição sincronizada.',
                icone: Icons.headphones_outlined,
                cor: _corMaterias,
                imagem: 'assets/images/materias-painel.webp',
                onTap: () => _abrirMaterias(context),
              ),
              const SizedBox(height: 14),
              _CardGrandeAudioaulas(
                chave: 'audioaulas-menu-lei-seca',
                titulo: 'Lei Seca',
                subtitulo: '20.732 audioaulas em 168 leis',
                descricao: 'Ouça a lei artigo por artigo, com transcrição sincronizada.',
                icone: Icons.menu_book_outlined,
                cor: _corLeiSeca,
                imagem: 'assets/images/lei-seca-painel.webp',
                onTap: () => _abrirLeiSeca(context),
              ),
              const SizedBox(height: 24),
              const Text(
                'Suas funções',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, caixa) {
                  final colunas = caixa.maxWidth >= 760 ? 5 : 2;
                  final larguraItem =
                      (caixa.maxWidth - 10 * (colunas - 1)) / colunas;
                  final alturaItem = larguraItem / (colunas == 5 ? 1.35 : 1.7);
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final funcao in funcoes)
                        SizedBox(
                          width: larguraItem,
                          height: alturaItem,
                          child: funcao,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardGrandeAudioaulas extends StatelessWidget {
  const _CardGrandeAudioaulas({
    required this.chave,
    required this.titulo,
    required this.subtitulo,
    required this.descricao,
    required this.icone,
    required this.cor,
    required this.imagem,
    required this.onTap,
  });
  final String chave;
  final String titulo;
  final String subtitulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final String imagem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Abrir $titulo, $subtitulo',
      child: Material(
        color: _superficie,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key(chave),
          onTap: onTap,
          child: SizedBox(
            height: 196,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  imagem,
                  fit: BoxFit.cover,
                  cacheWidth: 960,
                  errorBuilder: (_, _, _) => ColoredBox(color: cor),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xE6181819), Color(0x66181819)],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(icone, color: cor, size: 30),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            titulo,
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitulo,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: cor,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        descricao,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFE4E4E7),
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  right: 16,
                  top: 16,
                  child: Icon(Icons.chevron_right, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FuncaoMenuAudioaulas extends StatelessWidget {
  const _FuncaoMenuAudioaulas({
    required this.chave,
    required this.titulo,
    required this.icone,
    required this.onTap,
  });
  final String chave;
  final String titulo;
  final IconData icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Abrir $titulo',
      child: Material(
        color: _superficie,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key(chave),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icone, color: Colors.white, size: 26),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      titulo,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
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

class _OpcaoLadoAudioaulas extends StatelessWidget {
  const _OpcaoLadoAudioaulas({
    required this.chave,
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    required this.cor,
    required this.onTap,
  });
  final String chave;
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Color cor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _fundo,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key(chave),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icone, color: cor, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitulo,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}
