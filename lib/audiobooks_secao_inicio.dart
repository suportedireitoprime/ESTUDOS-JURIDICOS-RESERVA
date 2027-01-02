// Secao Audiobooks do Inicio, ordem de Mason em 2026-12-20: logo
// depois de Ferramentas entra so o carrossel de Audiobooks, sem
// alternancia Livros, Audiobooks e Resumos. Sao os 25 audiobooks
// completos dos classicos do Direito ja conferidos no R2, em card
// alto no fundo vermelho dos livros, capa inteira em 2/3 igual ao
// Em Alta da Biblioteca, com margem em cima, embaixo e na
// esquerda, os quatro cantos arredondados sem cortar o lado
// direito, e notas musicais subindo com elegancia no fundo.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'biblioteca_modelo.dart'
    show
        BibliotecaLocal,
        LivroBiblioteca,
        carregarLivrosBibliotecaVacatio,
        livrosBibliotecaCacheMemoria,
        selecionarEmAltaBiblioteca, CapaLivroInternaBiblioteca;
import 'design_vacatio.dart'
    show
        BuscaVacatio,
        ItemFolhaAtalhoAprendaAudio,
        abrirFolhaAtalhoAprendaAudioEstudos,
        TituloSecaoVacatio;
import 'audiobook_delitos_penas_catalogo.dart';
import 'rotas_deferred.dart'
    show
        TelaAudiobookImersivoInicio,
        TelaAudiobooksTodosInicio,
        TelaResumoImersivoInicio,
        abrirAudiobookExploradoresCavernasDeferred,
        slugAudiobookExploradoresCavernasDeferred;
import 'livro_audio_resumo.dart';
import 'ordem_aleatoria_abertura.dart';
import 'player_global.dart';
import 'registro_erros.dart' show registrarErroEstudos;
import 'rolagem_fluida.dart'
    show
        AcoesFlutuantesVoltarPesquisarEstudos,
        BotaoVoltarTopoEstudos,
        CarrosselInicioEstudos,
        FisicaCarrosselCentralizadoEstudos,
        RegistroFocoCarrosselInicio,
        SangriaCarrosselEstudos,
        ToqueResponsivoCarrosselEstudos,
        subirEFocarBuscaEstudos;
import 'transicoes_pagina.dart' show RotaPaginaEstudos;

const principalAudiobooksInicio = Color(0xFF00BFA6);
const corResumosAudiobooksInicio = Color(0xFF34D399);
const fundoLivroAudiobooksInicio = Color(0xFF004D40);
const fundoLivroClaroAudiobooksInicio = Color(0xFF00897B);

/// Tamanho do card no carrossel do Inicio. Mason pediu em
/// 2026-12-20 diminuir um pouco altura e largura para aparecer
/// mais do segundo livro: de 292 por 188 para 262 por 168,
/// mantendo quase a mesma proporcao. Numa tela de 360, o
/// segundo card passa de cerca de 40 para cerca de 70 pixels
/// visiveis antes da rolagem.
const larguraCardAudiobookInicio = 262.0;
const alturaCardAudiobookInicio = 168.0;

/// Prefixo da faixa de cada item de Dos Delitos e das Penas no
/// player global. A apresentacao mantem o id antigo da obra,
/// audiobook:dos-delitos-e-das-penas, para o progresso ja
/// guardado no aparelho continuar valendo. Os demais itens
/// ganham id proprio e estavel com o id do catalogo.
const prefixoFaixaDelitosPenas = 'audiobook:dos-delitos-e-das-penas:';

String idFaixaItemDelitosPenas(ItemAudiobookDelitosPenas item) =>
    item.id == 'apresentacao-do-livro'
    ? 'audiobook:dos-delitos-e-das-penas'
    : '$prefixoFaixaDelitosPenas${item.id}';

/// Faixa tocavel de um item catalogado da obra: titulo do
/// capitulo ou da parte, subtitulo com o nome da obra e a capa
/// da obra herdada da faixa inicial, para a notificacao de
/// midia mostrar a mesma capa fora do aplicativo.
FaixaPlayerGlobal faixaItemDelitosPenas(
  ItemAudiobookDelitosPenas item, {
  String? capaUrl,
  String? capaAsset,
  Future<void> Function(BuildContext context)? aoAbrir,
}) => FaixaPlayerGlobal(
  id: idFaixaItemDelitosPenas(item),
  titulo: item.titulo,
  subtitulo: 'Dos Delitos e das Penas',
  url: item.audioUrl,
  cor: principalAudiobooksInicio,
  icone: Icons.headphones_outlined,
  capaUrl: capaUrl,
  capaAsset: capaAsset,
  aoAbrir: aoAbrir,
);

typedef AbrirLivroAudiobooksInicio = void Function(
  BuildContext context,
  LivroBiblioteca livro,
);

/// Progresso guardado no aparelho por faixa de audio do Inicio.
/// O catalogo atual de cada audiobook expoe o primeiro audio ja
/// conferido, entao posicao e percentual sao deste audio, nunca
/// da obra inteira de varias horas. Guardar os dois tempos evita
/// a barra voltar para zero ao fechar e reabrir o aplicativo e
/// permite continuar de onde a pessoa parou.
String _baseProgressoAudioInicio(String faixaId) =>
    'audio_inicio_${faixaId.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')}';

String chavePosicaoProgressoAudioInicio(String faixaId) =>
    '${_baseProgressoAudioInicio(faixaId)}_posicao_ms';

String chaveDuracaoProgressoAudioInicio(String faixaId) =>
    '${_baseProgressoAudioInicio(faixaId)}_duracao_ms';

/// Duracoes dos 10 trechos integrais do Exploradores, sem o
/// Indice narrado, so os
/// segundos para o progresso do card: legenda e imagens ficam
/// na tela imersiva deferred, fora da abertura.
const duracoesExploradoresSegundos = <int>[
  20, 133, 912, 654, 1100, 961, 1017, 1316, 150, 594
];

/// Fracoes ja escutadas dos 25 audiobooks, chaveadas pelo slug.
/// Sem registro ou sem duracao guardada, o audiobook nao entra no
/// mapa e o card nao inventa progresso.
Future<Map<String, double>> carregarProgressosAudiobooksInicio() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final progressos = <String, double>{};
    for (final a in audiobooksLivrosClassicos) {
      final faixaId = 'audiobook:${a.slug}';
      final posicao =
          prefs.getInt(chavePosicaoProgressoAudioInicio(faixaId)) ?? 0;
      final duracao =
          prefs.getInt(chaveDuracaoProgressoAudioInicio(faixaId)) ?? 0;
      if (posicao > 0 && duracao > 0) {
        progressos[a.slug] = (posicao / duracao).clamp(0.0, 1.0);
      }
    }
    // Exploradores guarda capitulo e posicao nas chaves da tela
    // imersiva propria. O card le o mesmo registro e mostra a
    // fracao da apresentacao narrada de 4 capitulos.
    final salvoExploradores =
        prefs.getInt('audiobook_exploradores_capitulo') ?? 0;
    final ordemExploradores =
        prefs.getInt('audiobook_exploradores_ordem_versao') ?? 1;
    // Progresso antigo mapeado sem o Indice, igual a tela
    // imersiva: quem estava nele cai na Apresentacao do inicio.
    final mapeadoExploradores = mapearProgressoExploradoresSemIndice(
      salvoExploradores,
      ordemExploradores,
    );
    final capituloExploradores = mapeadoExploradores.capitulo.clamp(
      0,
      duracoesExploradoresSegundos.length - 1,
    );
    final posicaoExploradores = mapeadoExploradores.zerarPosicao
        ? 0
        : prefs.getInt('audiobook_exploradores_posicao_ms') ?? 0;
    if (capituloExploradores > 0 || posicaoExploradores > 0) {
      final totalSegundos =
          duracoesExploradoresSegundos.fold<int>(0, (soma, c) => soma + c);
      var ouvidoSegundos = 0;
      for (var i = 0; i < capituloExploradores; i++) {
        ouvidoSegundos += duracoesExploradoresSegundos[i];
      }
      ouvidoSegundos += math.min(
        posicaoExploradores ~/ 1000,
        duracoesExploradoresSegundos[capituloExploradores],
      );
      if (totalSegundos > 0) {
        progressos[slugAudiobookExploradoresCavernasDeferred] =
            (ouvidoSegundos / totalSegundos).clamp(0.0, 1.0);
      }
    }
    return progressos;
  } catch (_) {
    return const {};
  }
}

/// Ordem da aba Livros: Em Alta curado primeiro, depois os
/// Classicos do Direito e o resto do acervo em ordem alfabetica.
/// Nenhum livro some e nenhum repete.
List<LivroBiblioteca> ordenarLivrosAudiobooksInicio(
  List<LivroBiblioteca> livros,
) {
  final emAlta = selecionarEmAltaBiblioteca(livros);
  final vistos = <String>{for (final l in emAlta) l.chave};
  final classicos =
      livros
          .where((l) => l.colecaoId == 'classicos' && vistos.add(l.chave))
          .toList()
        ..sort((a, b) => a.titulo.compareTo(b.titulo));
  final resto = livros.where((l) => vistos.add(l.chave)).toList()
    ..sort((a, b) => a.titulo.compareTo(b.titulo));
  return [...emAlta, ...classicos, ...resto];
}

/// Ordem do carrossel de Audiobooks do Inicio nesta abertura,
/// ordem de Mason em 2026-12-21: aleatoria a cada abertura do
/// aplicativo, igual a Ferramentas, para a pessoa ver um
/// audiobook diferente primeiro. Embaralha uma vez por
/// abertura e guarda: rebuild, troca de aba, voltar ao Inicio
/// e carregar capa ou progresso nao mudam a ordem durante o
/// uso. A tela Ver todos continua na ordem do catalogo, com
/// busca, para achar a obra sempre no mesmo lugar.
List<AudiobookLivroClassico>? _audiobooksCarrosselSessao;

List<AudiobookLivroClassico> audiobooksCarrosselAbertura({int? semente}) {
  if (semente != null) {
    return embaralharNaAbertura(audiobooksLivrosClassicos, semente: semente);
  }
  return _audiobooksCarrosselSessao ??= embaralharNaAbertura(
    audiobooksLivrosClassicos,
  );
}

/// Card alto do audiobook, fundo vermelho dos livros, capa
/// inteira em 2/3 com margem em cima, embaixo e na esquerda,
/// quatro cantos arredondados e notas subindo. O mesmo card
/// serve o carrossel do Inicio e a tela Ver todos.
Widget cartaoAudiobookInicio({
  required Key chave,
  required int indice,
  required double altura,
  double largura = larguraCardAudiobookInicio,
  required String titulo,
  required String meta,
  required VoidCallback onTap,
  LivroBiblioteca? livro,
  VoidCallback? onVerLivro,
  double progressoEscutado = 0,
  String capaUrl = '',
  String capaMiniAsset = '',
}) {
  // Capa inteira igual ao Em Alta da Biblioteca: proporcao 2/3
  // exata sobre a altura ja descontada da margem de 10 em cima
  // e de 10 embaixo que voltou a pedido de Mason. Sem descontar
  // a margem, a capa ficaria mais larga que 2/3 da altura dela
  // e o BoxFit.cover voltaria a cortar as laterais, inclusive o
  // lado direito.
  const margemCapa = 10.0;
  final larguraCapa = (altura - margemCapa * 2) * 2 / 3;
  // Capa desenhada honesta para obra sem livro na Biblioteca e
  // sem capa real respondendo, nunca fingindo capa que nao ha.
  final capaDesenhada = Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          principalAudiobooksInicio.withValues(alpha: .5),
          principalAudiobooksInicio.withValues(alpha: .14),
        ],
      ),
    ),
    padding: const EdgeInsets.all(8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.headphones_outlined, color: Colors.white, size: 20),
        const Spacer(),
        Text(
          titulo,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    ),
  );
  return Tooltip(
    message: titulo,
    child: SizedBox(
      width: largura,
      // Altura exata do card: sem ela o respiro vertical do
      // zoom no carrossel esticava o card e a capa perdia o
      // 2/3 (0,587 medido na build 173).
      height: altura,
      child: Material(
        color: fundoLivroAudiobooksInicio,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: chave,
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            // Borda na frente: assim ela nao empurra o conteudo
            // 1px para dentro nem come a margem da capa.
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: principalAudiobooksInicio.withValues(alpha: .38)),
            ),
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(16)),
              // Fundo vermelho vivo dos livros, correcao de
              // Mason em 2026-12-21: o vinho quase preto
              // apagava o card ao lado dos demais.
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [fundoLivroAudiobooksInicio, fundoLivroClaroAudiobooksInicio, Color(0xFFE61942)],
                stops: [0, .55, 1],
              ),
            ),
            child: Stack(
              children: [
                // Notas musicais subindo no fundo vermelho, com
                // elegancia e sem capturar toque.
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _NotasMusicaisSubindo(semente: indice),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Margem que tinha antes de volta: 10 na
                    // esquerda, em cima e embaixo, e a capa
                    // arredondada tambem do lado direito, nos
                    // quatro cantos, sem cortar a capa.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        margemCapa,
                        margemCapa,
                        0,
                        margemCapa,
                      ),
                      child: SizedBox(
                        key: Key('${chave.toString()}-capa'),
                        width: larguraCapa,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .38),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            // Capa catalogada da obra vence a
                            // capa generica da Biblioteca, regras
                            // 463 e 467: Crime e Castigo e 50
                            // Discursos tem capa propria no R2 e
                            // o livro casado escondia a capa no
                            // card verde. Biblioteca so entra se
                            // a rede falhar, desenhada por ultimo.
                            // Mini embutida vence, regra 489:
                            // abre na hora sem rede. Sem mini,
                            // capa catalogada da obra, depois
                            // Biblioteca, desenhada por ultimo.
                            child: capaMiniAsset.isNotEmpty
                                ? Image.asset(
                                    capaMiniAsset,
                                    key: ValueKey(capaMiniAsset),
                                    fit: BoxFit.cover,
                                    cacheWidth: 300,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) =>
                                        livro != null
                                            ? CapaLivroInternaBiblioteca(
                                                livro,
                                                raio: 0,
                                              )
                                            : capaDesenhada,
                                  )
                                : capaUrl.isNotEmpty
                                ? Image.network(
                                    capaUrl,
                                    key: ValueKey(capaUrl),
                                    fit: BoxFit.cover,
                                    cacheWidth: 300,
                                    errorBuilder: (_, _, _) => livro != null
                                        ? CapaLivroInternaBiblioteca(
                                            livro,
                                            raio: 0,
                                          )
                                        : capaDesenhada,
                                  )
                                : livro != null
                                ? CapaLivroInternaBiblioteca(livro, raio: 0)
                                : capaDesenhada,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: principalAudiobooksInicio.withValues(
                                          alpha: .22,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: const Text(
                                        'AUDIOBOOK',
                                        style: TextStyle(
                                          color: Color(0xFFFF8FA3),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: .7,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                if (onVerLivro != null)
                                  IconButton(
                                    key: Key('${chave.toString()}-ver-livro'),
                                    tooltip: 'Ver o livro',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 32,
                                      minHeight: 32,
                                    ),
                                    icon: const Icon(
                                      Icons.menu_book_outlined,
                                      color: Colors.white70,
                                      size: 18,
                                    ),
                                    onPressed: onVerLivro,
                                  ),
                                const Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: Color(0xFFFF4D6D),
                                  size: 26,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Expanded, nunca Flexible com
                            // Spacer: dividiam o resto da
                            // altura e a terceira linha do
                            // titulo nascia cortada, print
                            // de Mason em 2026-12-21.
                            Expanded(
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Text(
                                  titulo,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    height: 1.22,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              meta,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .72),
                                fontSize: 11.5,
                                height: 1.25,
                              ),
                            ),
                            if (progressoEscutado > 0) ...[
                              const SizedBox(height: 7),
                              Row(
                                children: [
                                  Expanded(
                                    child: Semantics(
                                      label: 'Progresso deste audio',
                                      value:
                                          '${(progressoEscutado.clamp(0.0, 1.0) * 100).round()} por cento',
                                      child: Container(
                                        key: Key(
                                          '${chave.toString()}-progresso',
                                        ),
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: .16,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: FractionallySizedBox(
                                            widthFactor: progressoEscutado
                                                .clamp(0.0, 1.0),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF00E5C3),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        '${(progressoEscutado.clamp(0.0, 1.0) * 100).round()}% deste áudio',
                                        maxLines: 1,
                                        style: const TextStyle(
                                          color: Color(0xFFFF8FA3),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Livro do catalogo que corresponde ao audiobook, pelo slug ou
/// pelo titulo exato. Sem livro, a capa desenhada assume.
LivroBiblioteca? livroDoAudiobookInicio(
  List<LivroBiblioteca> livros,
  AudiobookLivroClassico audiobook,
) {
  final alvo = audiobook.titulo.toLowerCase().trim();
  for (final l in livros) {
    final slug = slugDoLivroBiblioteca(titulo: l.titulo, pdf: l.pdf);
    if (slug == audiobook.slug || l.titulo.toLowerCase().trim() == alvo) {
      return l;
    }
  }
  return null;
}

/// Abre o audiobook em tela toda, igual ao piloto de O Caso dos
/// Exploradores de Cavernas, correcao de Mason em 2026-12-20 a
/// partir do print da folha: imagem da capa de fundo ocupando a
/// tela, menu flutuante no topo com a opcao Ver capitulos,
/// informacoes embaixo e player compacto. Sair nao para o audio,
/// que continua no player global e reabre esta mesma tela pelo
/// miniplayer.
Future<void> abrirAudiobookImersivoInicio(
  BuildContext context, {
  required AudiobookLivroClassico audiobook,
  required PlayerGlobalVacatio player,
  LivroBiblioteca? livro,
  void Function(LivroBiblioteca livro)? abrirLivro,
}) {
  // Regra 607: toque repetido enquanto recente, deferred ou
  // transicao ainda nao assentou nao empilha outra tela
  // imersiva. Uma tela de audiobook por vez, qualquer obra.
  if (aberturaAudioEmAndamentoEstudos('audiobook-imersivo')) {
    return abrirUmaVezAudioEstudos('audiobook-imersivo', () async {});
  }
  return abrirUmaVezAudioEstudos('audiobook-imersivo', () async {
  if (livro != null) BibliotecaLocal.registrarRecente(livro);
  // Play na conta: recente, desempenho e Em Alta de todos.
  // Direto aqui para nao puxar arquivo novo para a abertura,
  // regra 442. Servico completo em lib/audiobooks_conta.dart,
  // deferred com as telas pesadas de audiobook.
  unawaited(() async {
    try {
      final cliente = Supabase.instance.client;
      if (cliente.auth.currentUser == null) return;
      await cliente.rpc(
        'audiobooks_registrar_play',
        params: {'p_slug': audiobook.slug},
      );
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'audiobooks-play-conta');
    }
  }());
  // Exploradores tem tela imersiva propria com os 4 capitulos
  // embutidos e imagens de momento. Nunca abre o MP3 antigo 404
  // nem a tela generica com audio vazio.
  if (audiobook.slug == slugAudiobookExploradoresCavernasDeferred) {
    await abrirAudiobookExploradoresCavernasDeferred(
      context,
      aoLerPdf: livro == null || abrirLivro == null
          ? null
          : () => abrirLivro(livro),
    );
    return;
  }
  await Navigator.of(context).push<void>(
    RotaPaginaEstudos<void>(
      builder: (_) => TelaAudiobookImersivoInicio(
        audiobook: audiobook,
        livro: livro,
        player: player,
        abrirLivro: abrirLivro,
      ),
    ),
  );
  });
}

/// Tela Ver todos nascendo na hora, regra 705: abre com os
/// livros ja guardados e completa quando a carga termina,
/// sem segurar o toque esperando as 5 colecoes. Sem
/// catalogo o audiobook continua tocando, so o botao Ver o
/// livro entra depois, nunca link inventado.
class _TelaAudiobooksTodosCarregando extends StatefulWidget {
  const _TelaAudiobooksTodosCarregando({
    required this.livrosIniciais,
    required this.carregarLivros,
    required this.player,
    this.abrirLivro,
    this.abrirBiblioteca,
  });
  final List<LivroBiblioteca> livrosIniciais;
  final Future<List<LivroBiblioteca>> Function() carregarLivros;
  final PlayerGlobalVacatio player;
  final void Function(LivroBiblioteca livro)? abrirLivro;
  final VoidCallback? abrirBiblioteca;
  @override
  State<_TelaAudiobooksTodosCarregando> createState() =>
      _TelaAudiobooksTodosCarregandoState();
}

class _TelaAudiobooksTodosCarregandoState
    extends State<_TelaAudiobooksTodosCarregando> {
  late List<LivroBiblioteca> _livros = widget.livrosIniciais;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final livros = await widget.carregarLivros();
        if (!mounted || livros.isEmpty) return;
        if (!identical(livros, _livros)) {
          setState(() => _livros = livros);
        }
      } catch (_) {
        // Lista guardada continua valendo sem rede.
      }
    });
  }

  @override
  Widget build(BuildContext context) => TelaAudiobooksTodosInicio(
        livros: _livros,
        player: widget.player,
        abrirLivro: widget.abrirLivro,
        abrirBiblioteca: widget.abrirBiblioteca,
      );
}

/// Abre a tela dedicada com todos os audiobooks, destino do card
/// Audiobooks do Aprenda em audio. O carrossel ja mora no Inicio,
/// ordem de Mason em 2026-12-21, entao o card nao empurra outra
/// copia do mesmo carrossel: ele abre a lista completa com busca.
Future<void> abrirTodosAudiobooksInicio(
  BuildContext context, {
  required void Function(BuildContext context) abrirBiblioteca,
  AbrirLivroAudiobooksInicio? abrirLivro,
  Future<List<LivroBiblioteca>> Function()? carregarLivros,
}) {
  // Regra 607: sem trava, cada toque no card Audiobooks
  // enfileirava outra lista. Regra 705: a rota abre na hora
  // com o cache da memoria e a carga completa por dentro.
  return abrirUmaVezAudioEstudos('audiobooks-todos', () async {
    await Navigator.of(context).push<void>(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaAudiobooksTodosCarregando(
          livrosIniciais: carregarLivros == null
              ? livrosBibliotecaCacheMemoria()
              : const [],
          carregarLivros:
              carregarLivros ?? carregarLivrosBibliotecaVacatio,
          player: PlayerGlobalVacatio.instancia,
          abrirLivro: abrirLivro == null
              ? null
              : (livro) => abrirLivro(context, livro),
          abrirBiblioteca: () => abrirBiblioteca(context),
        ),
      ),
    );
  });
}

class SecaoAudiobooksInicio extends StatefulWidget {
  const SecaoAudiobooksInicio({
    super.key,
    required this.margem,
    required this.abrirBiblioteca,
    this.abrirLivro,
    this.carregarLivros,
    this.player,
    this.sementeAleatoria,
  });

  /// Margem lateral da secao no Inicio. O carrossel usa a margem
  /// para encostar nas duas bordas da tela, esquerda e direita,
  /// com card cortado dos dois lados, igual aos outros
  /// carrosseis do Inicio, ordem de Mason em 2026-12-23.
  final double margem;
  final void Function(BuildContext context) abrirBiblioteca;
  final AbrirLivroAudiobooksInicio? abrirLivro;
  final Future<List<LivroBiblioteca>> Function()? carregarLivros;

  /// Player injetavel para teste; no aplicativo e o global.
  final PlayerGlobalVacatio? player;

  /// Semente da ordem aleatoria, so para teste conferir a
  /// abertura sem depender do sorteio. No aplicativo fica nula
  /// e vale a semente unica desta abertura.
  final int? sementeAleatoria;

  @override
  State<SecaoAudiobooksInicio> createState() => _SecaoAudiobooksInicioState();
}

class _SecaoAudiobooksInicioState extends State<SecaoAudiobooksInicio> {
  PlayerGlobalVacatio get _player =>
      widget.player ?? PlayerGlobalVacatio.instancia;
  // Infinito, ordem de Mason em 2026-12-21: base multipla
  // de 25 e repeticao por modulo, depois do ultimo volta o
  // primeiro sem rebobinar.
  static const _baseCarrossel = 25 * 270;
  static const _passoCarrossel = larguraCardAudiobookInicio + 12;
  // Nasce na primeira medida real da lista, ja com o card
  // da base centralizado no meio da tela e zoom nele, igual
  // Pratique, Aprenda e Ferramentas, ordem de Mason em
  // 2026-12-23. Controller criado antes da medida so
  // conseguia encostar o primeiro card a esquerda.
  // Maestro unico do Inicio, regra 429: notas do card central
  // so animam na etapa de Audiobooks, um carrossel por vez.
  // Preguicoso pelo mesmo motivo do player, erro de Mason em
  // 2026-12-23: campo novo em tela ja aberta fica nulo no hot
  // reload. O getter cria e liga o ouvinte na primeira leitura.
  RegistroFocoCarrosselInicio? _registroMaestroCache;
  RegistroFocoCarrosselInicio get _registroMaestro =>
      _registroMaestroCache ??=
          RegistroFocoCarrosselInicio(CarrosselInicioEstudos.audiobooks)
            ..addListener(_aoTrocarEtapaMaestro);
  ScrollController? _controleCarrossel;
  double? _larguraCentrada;
  bool _interagiuCarrossel = false;

  double _offsetCentrado(double larguraLista) =>
      _baseCarrossel * _passoCarrossel +
      larguraCardAudiobookInicio / 2 -
      larguraLista / 2;
  List<LivroBiblioteca> _livros = const [];
  // Regra 689: indice slug e titulo para livro, montado uma
  // vez quando o catalogo chega. Antes cada card do
  // carrossel varria os 544 livros recalculando o slug de
  // cada um a cada montagem, bem quando a secao entrava na
  // tela rolando. Agora a busca do card e direta.
  Map<String, (int, LivroBiblioteca)> _indiceLivros = const {};
  Map<String, double> _progressos = const {};

  @override
  void initState() {
    super.initState();
    // Livros carregam depois do primeiro quadro: a secao nasce com
    // os audiobooks prontos para tocar e as capas reais entram
    // quando o catalogo chega, sem segurar a abertura do Inicio.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_carregar());
      unawaited(_carregarProgressos());
      unawaited(_precarregarCapasAudiobooks());
    });
  }

  /// Cache pre-aquecido das capas mini embutidas do
  /// carrossel, regras 486 e 489: as 25 capas locais aquecem
  /// uma a uma em segundo plano depois do primeiro quadro,
  /// no mesmo tamanho de decodificacao do card, cacheWidth
  /// 300, para a rolagem nao decodificar no gesto. Sem rede.
  Future<void> _precarregarCapasAudiobooks() async {
    for (final obra in audiobooksCarrosselAbertura()) {
      if (!mounted) return;
      try {
        await precacheImage(
          ResizeImage(
              AssetImage(capaMiniAssetAudiobook(obra.slug)),
              width: 300),
          context,
        );
      } catch (_) {
        // Card tem reserva desenhada e da Biblioteca.
      }
    }
  }

  Future<void> _carregarProgressos() async {
    final progressos = await carregarProgressosAudiobooksInicio();
    if (!mounted) return;
    setState(() => _progressos = progressos);
  }

  double _progressoDe(AudiobookLivroClassico a) {
    if (_player.faixaAtual?.id == 'audiobook:${a.slug}') {
      final duracao = _player.duracao?.inMilliseconds ?? 0;
      if (duracao > 0) {
        return (_player.posicao.inMilliseconds / duracao).clamp(0.0, 1.0);
      }
    }
    return _progressos[a.slug] ?? 0;
  }

  void _aoTrocarEtapaMaestro() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registroMaestro.anexar(context);
  }

  @override
  void dispose() {
    _registroMaestroCache?.removeListener(_aoTrocarEtapaMaestro);
    _registroMaestroCache?.dispose();
    _registroMaestroCache = null;
    _controleCarrossel?.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final livros =
          await (widget.carregarLivros ?? carregarLivrosBibliotecaVacatio)();
      if (!mounted) return;
      final ordenados = ordenarLivrosAudiobooksInicio(livros);
      final indice = <String, (int, LivroBiblioteca)>{};
      for (var i = 0; i < ordenados.length; i++) {
        final livro = ordenados[i];
        indice.putIfAbsent(
            slugDoLivroBiblioteca(titulo: livro.titulo, pdf: livro.pdf),
            () => (i, livro));
        indice.putIfAbsent(
            'titulo:${livro.titulo.toLowerCase().trim()}', () => (i, livro));
      }
      setState(() {
        _livros = ordenados;
        _indiceLivros = indice;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {});
    }
  }

  LivroBiblioteca? _livroPorSlug(String slug, String titulo) {
    // Mesmo resultado da varredura antiga, regra 689: vale o
    // primeiro livro da lista que casa por slug ou por
    // titulo, agora pelo indice montado na carga.
    final porSlug = _indiceLivros[slug];
    final porTitulo =
        _indiceLivros['titulo:${titulo.toLowerCase().trim()}'];
    if (porSlug == null) return porTitulo?.$2;
    if (porTitulo == null) return porSlug.$2;
    return porSlug.$1 <= porTitulo.$1 ? porSlug.$2 : porTitulo.$2;
  }

  void _abrirLivro(LivroBiblioteca livro) {
    BibliotecaLocal.registrarRecente(livro);
    if (widget.abrirLivro != null) {
      widget.abrirLivro!(context, livro);
    } else {
      widget.abrirBiblioteca(context);
    }
  }

  Future<void> _abrirAudiobook(
    AudiobookLivroClassico a,
    LivroBiblioteca? livro,
  ) async {
    await abrirAudiobookImersivoInicio(
      context,
      audiobook: a,
      livro: livro,
      player: _player,
      abrirLivro: livro == null ? null : _abrirLivro,
    );
    // Ao voltar, a barrinha do card ja mostra quanto foi
    // escutado, sem esperar reabrir o Inicio.
    await _carregarProgressos();
  }

  /// Botao Ver todos: abre a tela dedicada so de audiobooks,
  /// com todos os classicos, busca pelo titulo e o mesmo card
  /// do carrossel em largura toda.
  void _abrirTodos() {
    // Regra 705: abre na hora com o que a secao ja tem, ou
    // com o cache da memoria, e completa por dentro quando
    // a carga termina. Toque nunca espera as 5 colecoes.
    final iniciais =
        _livros.isNotEmpty ? _livros : livrosBibliotecaCacheMemoria();
    Navigator.of(context).push<void>(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaAudiobooksTodosCarregando(
          livrosIniciais: iniciais,
          carregarLivros:
              widget.carregarLivros ?? carregarLivrosBibliotecaVacatio,
          player: _player,
          abrirLivro: widget.abrirLivro == null
              ? null
              : (livro) => widget.abrirLivro!(context, livro),
          abrirBiblioteca: () => widget.abrirBiblioteca(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('inicio-audiobooks-secao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloSecaoVacatio(
          'Audiobooks',
          acao: TextButton.icon(
            key: const Key('inicio-audiobooks-ver-todos'),
            onPressed: _abrirTodos,
            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
            label: const Text('Ver todos'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white70,
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _carrossel(context),
      ],
    );
  }

  Widget _carrossel(BuildContext context) {
    final fatorFonte = MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(1.0, 1.3);
    final altura = alturaCardAudiobookInicio * fatorFonte;
    return LayoutBuilder(
      builder: (context, box) {
        // Encosta nas duas bordas da tela: a lista vaza a margem
        // do pai dos dois lados e card nasce cortado na esquerda
        // e na direita, infinito sem margem esquerda, ordem de
        // Mason em 2026-12-23. Titulo alinhado na margem e card
        // de abertura centralizado com zoom, laterais cortados.
        final larguraLista = box.maxWidth + widget.margem * 2;
        // Respiro vertical para o zoom central nao cortar o
        // card em cima nem embaixo.
        final alturaTotal = altura + 20;
        if (_controleCarrossel == null) {
          _larguraCentrada = larguraLista;
          _controleCarrossel = ScrollController(
            initialScrollOffset: _offsetCentrado(larguraLista),
          );
        } else if (!_interagiuCarrossel &&
            (_larguraCentrada == null ||
                (larguraLista - _larguraCentrada!).abs() > 1)) {
          // Rotacao ou mudanca de largura antes de a pessoa
          // mexer: recentraliza no fim do quadro, sem brigar
          // com quem ja rolou o carrossel.
          _larguraCentrada = larguraLista;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _interagiuCarrossel) return;
            final controle = _controleCarrossel;
            if (controle != null && controle.hasClients) {
              controle.jumpTo(_offsetCentrado(larguraLista));
            }
          });
        }
        // Sangria com toque integral: OverflowBox deixava
        // a faixa da direita morta para o dedo, correcao
        // de Wesley em 2026-12-24.
        return SangriaCarrosselEstudos(
          margem: widget.margem,
          altura: alturaTotal,
          child: SizedBox(
            width: larguraLista,
            height: alturaTotal,
            child: _listaAudiobooks(altura, larguraLista),
          ),
        );
      },
    );
  }

  Widget _listaBase({
    required Key chave,
    required int total,
    required double larguraLista,
    required Widget Function(int index, String sufixoChave) item,
  }) {
    final controle = _controleCarrossel!;
    final reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    // builder sem itemCount: infinito. separated exige
    // itemCount neste Flutter. Respiro de 12 na largura.
    return NotificationListener<ScrollNotification>(
      onNotification: (notificacao) {
        if (notificacao is ScrollStartNotification &&
            notificacao.dragDetails != null) {
          _interagiuCarrossel = true;
        }
        return false;
      },
      child: ToqueResponsivoCarrosselEstudos(
        controle: controle,
        child: ListView.builder(
        key: chave,
        controller: controle,
        scrollDirection: Axis.horizontal,
        // Encaixe igual Ferramentas, regra 451: soltar nunca
        // para no meio, sempre card centralizado.
        physics: FisicaCarrosselCentralizadoEstudos(
          passo: _passoCarrossel,
          deslocamentoCentro:
              larguraCardAudiobookInicio / 2 - larguraLista / 2,
        ),
        scrollCacheExtent: const ScrollCacheExtent.pixels(180),
        itemExtent: _passoCarrossel,
        padding: EdgeInsets.zero,
        itemBuilder: (_, index) {
          // Copia repetida do carrossel infinito nao repete a
          // chave da copia da base: chave igual fazia o Flutter
          // reaproveitar elemento errado entre copias e
          // disparava assertion _dependents.isEmpty na
          // abertura, igual ao Pratique e a Ferramentas.
          final conteudo = item(
            index % total,
            index >= _baseCarrossel && index < _baseCarrossel + total
                ? ''
                : '-copia-$index',
          );
          return SizedBox(
            key: ValueKey('audiobooks-item-$index'),
            width: _passoCarrossel,
            child: AnimatedBuilder(
              animation: controle,
              // Regra 688: card como filho estatico, so
              // escala e opacidade remontam por quadro.
              child: conteudo,
              builder: (context, filho) {
                final deslocamento =
                    controle.hasClients && controle.position.hasPixels
                        ? controle.offset
                        : _offsetCentrado(larguraLista);
                final centroTela = deslocamento + larguraLista / 2;
                final centroCard =
                    index * _passoCarrossel + larguraCardAudiobookInicio / 2;
                final distancia =
                    ((centroCard - centroTela).abs() / _passoCarrossel)
                        .clamp(0.0, 1.0);
                // Mesmo zoom central de Pratique e Aprenda:
                // meio em 1,06, laterais caindo para 0,94 e
                // opacidade de 0,82, acompanhando a rolagem.
                final escala = reduzirMovimento ? 1.0 : 1.06 - .12 * distancia;
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Opacity(
                    opacity: reduzirMovimento ? 1 : 1 - .18 * distancia,
                    child: Transform.scale(
                      key: Key('audiobooks-zoom-central-$index'),
                      scale: escala,
                      // So o card central anima as notas, regra
                      // 419: vizinho e copia do cache parados.
                      // Regra 689: fronteira de pintura dentro
                      // do zoom, igual Pratique, para rolar nao
                      // repintar capa e texto do card a cada
                      // quadro, so compor.
                      child: RepaintBoundary(
                        key: Key('audiobooks-card-isolado-$index'),
                        child: TickerMode(
                          key: Key('audiobooks-central-animacao-$index'),
                          enabled: distancia < .5 &&
                              _registroMaestro.podeAnimarCena &&
                              !reduzirMovimento,
                          child: filho!,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
        ),
      ),
    );
  }

  Widget _listaAudiobooks(double altura, double larguraLista) {
    // Ordem aleatoria desta abertura, guardada na sessao: o
    // primeiro audiobook que a pessoa ve muda a cada abertura
    // e nao muda durante o uso, ordem de Mason em 2026-12-21.
    final audiobooks = audiobooksCarrosselAbertura(
      semente: widget.sementeAleatoria,
    );
    return _listaBase(
      chave: const Key('inicio-audiobooks-carrossel-audiobooks'),
      total: audiobooks.length,
      larguraLista: larguraLista,
      item: (index, sufixoChave) {
        final a = audiobooks[index];
        final livro = _livroPorSlug(a.slug, a.titulo);
        return cartaoAudiobookInicio(
          chave: Key('inicio-audiobooks-audiobook-$index$sufixoChave'),
          indice: index,
          altura: altura,
          titulo: a.titulo,
          meta: '${a.capitulos} capítulos · ${a.duracao}',
          livro: livro,
          capaUrl: a.capaUrl,
          capaMiniAsset: capaMiniAssetAudiobook(a.slug),
          progressoEscutado: _progressoDe(a),
          onTap: () => unawaited(_abrirAudiobook(a, livro)),
          onVerLivro: livro == null ? null : () => _abrirLivro(livro),
        );
      },
    );
  }
}

/// Notas musicais paradas pelo fundo vermelho do card de
/// audiobook, regra 587. Cinco notas discretas na imagem pronta,
/// sem subir, sem relogio e sem capturar toque.
class _NotasMusicaisSubindo extends StatelessWidget {
  const _NotasMusicaisSubindo({required this.semente});

  final int semente;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, box) {
            final notas = <Widget>[];
            for (var i = 0; i < 5; i++) {
              final fase = (i + .5) / 5;
              final y = box.maxHeight * (1.08 - fase * 1.2);
              final xBase = box.maxWidth * (.52 + .09 * i);
              final deriva = math.sin((fase * 2 + i) * math.pi) * 7;
              notas.add(
                Positioned(
                  key: Key('nota-musical-parada-$i'),
                  left: xBase + deriva,
                  top: y,
                  child: Icon(
                    i.isEven
                        ? Icons.music_note_rounded
                        : Icons.queue_music_rounded,
                    size: 15.0 + (i % 3) * 4,
                    color: const Color(0xFFFF8FA3).withValues(alpha: .10),
                  ),
                ),
              );
            }
            return Stack(clipBehavior: Clip.none, children: notas);
          },
        ),
      ),
    );
  }
}

/// Tela dedicada so de audiobooks, aberta pelo botao Ver todos
/// da secao do Inicio, ordem de Mason em 2026-12-20. Todos os
/// classicos completos em lista, busca pelo titulo e o mesmo
/// card alto do carrossel em largura toda. Tocar num audiobook
/// abre a tela imersiva dele em tela toda, com capa de fundo,
/// capitulos, descricao e controles para ouvir.
