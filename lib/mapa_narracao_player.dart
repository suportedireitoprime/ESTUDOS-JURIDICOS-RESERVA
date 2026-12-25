// Player de narracao guiada dos Mapas Mentais, piloto de
// Mason em 2026-12-19: a pessoa toca em Ouvir mapa, a tela
// desce acompanhando o bloco falado, o bloco atual fica claro
// e ampliado e os outros escurecem e borram. A fala e audio
// gerado na voz feminina Placid Sandbar em pt-BR a 1,01x,
// ordem de Mason em 2026-12-19, nunca a voz sintetica do
// aparelho e sem gastar API nem cota de Mason no aplicativo.
import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import 'conteudo_remoto.dart';
import 'registro_erros.dart';

/// Um passo da narracao. O indice visual e -1 na abertura,
/// o indice real do ramo narrado nos blocos e o total de ramos
/// no fecho. Ramos de aprofundamento do mapa principal nao
/// entram na fila narrada, para os audios ja gerados continuarem
/// casando bloco a bloco.
/// Voz feminina gerada dos mapas, mesma Placid Sandbar pt-BR
/// das narracoes do projeto, gravada a 1,01x. A reproducao fica
/// em 1,0 para nao acelerar duas vezes.
const vozNarracaoMapaGerada = 'Placid Sandbar';
const velocidadeNarracaoMapaGerada = 1.01;

class BlocoNarracaoMapa {
  const BlocoNarracaoMapa({
    required this.indiceVisual,
    required this.titulo,
    required this.explicacao,
    this.assetAudio,
  });

  final int indiceVisual;
  final String titulo;
  final String explicacao;

  /// MP3 gerado deste bloco no R2 em mapas/narracao, com
  /// cache local, um por bloco para zoom, foco e descida
  /// ficarem sincronizados. Nada pesado na build.
  final String? assetAudio;
}

/// URL do MP3 do bloco no R2. Nome antigo mantido, agora
/// URL com cache local e nao asset empacotado.
String? assetAudioNarracaoMapa(String itemKey, int indiceVisual) {
  final marcador = '#tema-';
  final posicao = itemKey.indexOf(marcador);
  if (posicao < 0) return null;
  final slug = itemKey.substring(posicao + marcador.length).trim();
  if (slug.isEmpty) return null;
  final ordem = (indiceVisual + 1).toString().padLeft(2, '0');
  return urlR2Conteudo('mapas/narracao/$slug-b$ordem.mp3');
}

String _txtNarracao(Object? valor) => valor?.toString().trim() ?? '';

String _fraseNarracao(String texto) {
  var limpo = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (limpo.isEmpty) return '';
  limpo = limpo.replaceAll('§', 'parágrafo ');
  limpo = limpo.replaceAll('›', ', ');
  if (!RegExp(r'[.!?]$').hasMatch(limpo)) limpo = '$limpo.';
  return limpo;
}

int _sementeNarracao(String titulo) =>
    titulo.codeUnits.fold(0, (soma, unidade) => (soma * 17 + unidade) % 1000003);

String _escolherNarracao(List<String> opcoes, int semente) =>
    opcoes[semente.abs() % opcoes.length];

String _aberturaMapa(String titulo, String central, int semente) {
  final centro = central.isEmpty || central == titulo
      ? ''
      : ' No centro do mapa está $central.';
  if (titulo.toLowerCase().contains('infanticídio')) {
    return 'Vamos lá. Vou explicar para você o Infanticídio em mapa '
        'mental. Me siga nos blocos, que eu vou destacando cada parte '
        'enquanto falo.$centro Pronto? Então vem comigo, sem pressa e '
        'ligando uma ideia na outra.';
  }
  return _escolherNarracao([
    'Vamos lá. Vou explicar para você $titulo em mapa mental. Me siga '
        'nos blocos, que eu destaco cada parte enquanto falo.$centro '
        'Pronto? Então vem comigo.',
    'Olha só: $titulo fica bem mais simples quando a gente segue a rota '
        'do mapa. Eu vou descendo com você, bloco a bloco, e o bloco '
        'aceso mostra onde estamos.$centro',
    'Bora destrinchar $titulo? Nada de decorar solto: vou conectar os '
        'tópicos na ordem do mapa e parar nos pontos que merecem '
        'atenção.$centro Me acompanha na descida.',
    'Se $titulo parecia confuso, respira. Neste mapa mental eu organizo '
        'a ideia em partes pequenas e explico uma de cada vez.$centro '
        'Fica de olho no bloco em destaque.',
    'Agora é a vez de $titulo. Vou te guiar pelo mapa como quem segue '
        'uma trilha: cada bloco prepara o próximo.$centro Vamos começar '
        'pelo caminho mais simples.',
    'Vem cá, vamos montar $titulo como um quebra-cabeça. Primeiro a '
        'peça central, depois cada bloco encaixando no seu lugar.$centro '
        'Eu falo e você acompanha o destaque na tela.',
    'Direto ao ponto, mas sem correr: vou explicar $titulo em mapa '
        'mental, com exemplos de ligação entre os tópicos e pausas para '
        'você pensar.$centro Me siga nos blocos.',
    'Pronto para enxergar $titulo de um jeito mais leve? A gente desce '
        'pelo mapa, entende um bloco, respira e só então passa para o '
        'seguinte.$centro',
  ], semente);
}

String _transicaoBloco(String titulo, int indice, int semente) {
  final tituloLimpo = titulo.toLowerCase();
  if (tituloLimpo.contains('não confunda') ||
      tituloLimpo.contains('nao confunda')) {
    return _escolherNarracao([
      'Agora vem a parte de separar as coisas: $titulo. É aqui que muita gente mistura os conceitos.',
      'Segura um pouco a descida, porque $titulo evita uma confusão clássica.',
      'Antes de fechar, vamos limpar o terreno em $titulo. Presta atenção no contraste.',
    ], semente + indice);
  }
  if (tituloLimpo.contains('pegadinha')) {
    return _escolherNarracao([
      'E agora, olho vivo: $titulo. Vou falar devagar para você perceber onde a banca tenta te pegar.',
      'Chegamos ao bloco de alerta, $titulo. Aqui, cada palavra faz diferença.',
      'Para terminar com segurança, $titulo. Repara nos detalhes que costumam derrubar quem lê rápido demais.',
    ], semente + indice);
  }
  if (tituloLimpo.contains('o que é') || tituloLimpo.contains('conceito')) {
    return _escolherNarracao([
      'Vamos começar pela base, em $titulo. Se esta parte ficar clara, o resto encaixa.',
      'Primeiro, a ideia central de $titulo. Sem pressa, porque ela sustenta os próximos blocos.',
      'O ponto de partida é $titulo. Entendeu aqui, você já anda metade do caminho.',
    ], semente + indice);
  }
  if (tituloLimpo.contains('consequ')) {
    return _escolherNarracao([
      'Agora que a ideia está de pé, olha o que ela provoca em $titulo.',
      'Descendo mais um pouco, chegamos ao efeito prático em $titulo.',
      'E o que acontece depois? É isso que $titulo mostra.',
    ], semente + indice);
  }
  if (indice == 0) {
    return _escolherNarracao([
      'Começando a descida por $titulo. Olha para o bloco aceso e vem comigo.',
      'Primeira parada: $titulo. Vou explicar com calma e já deixar a ponte para o próximo bloco.',
      'Vamos abrir o mapa por $titulo, que é a porta de entrada do tema.',
    ], semente);
  }
  return _escolherNarracao([
    'Descendo mais um pouco, chegamos a $titulo.',
    'Agora repara neste bloco: $titulo. Ele conversa direto com o que acabamos de ver.',
    'Seguindo a trilha, a próxima parada é $titulo.',
    'Olha que interessante: $titulo amarra a ideia anterior e prepara a seguinte.',
    'Sem perder o fio, vamos para $titulo.',
    'Aqui o mapa muda de ângulo e mostra $titulo.',
    'Próximo bloco aceso: $titulo. Fica comigo nesta parte.',
    'E a história continua em $titulo.',
  ], semente + indice * 3);
}

String _itemFluido(String item, int indice, int semente) {
  final frase = _fraseNarracao(item);
  if (frase.isEmpty || indice == 0) return frase;
  final conectores = [
    'Além disso,',
    'Repara também:',
    'E tem um detalhe importante:',
    'Junto com isso,',
    'Outro ponto que entra aqui:',
    'Na mesma linha,',
    'E não para por aí:',
    'Somando a essa ideia,',
  ];
  final conector = _escolherNarracao(conectores, semente + indice * 5);
  final corpo = conector.endsWith(':')
      ? frase
      : '${frase[0].toLowerCase()}${frase.substring(1)}';
  return '$conector $corpo';
}

String _atencaoFluida(String nota, int indice, int semente) {
  final prefixo = _escolherNarracao([
    'Guarda isso com carinho:',
    'Aqui vai um alerta rápido:',
    'Não deixa este detalhe escapar:',
    'Ponto de atenção, sem drama:',
    'Se for para lembrar de uma coisa neste bloco, lembra disto:',
    'Olho vivo neste aviso:',
  ], semente + indice * 7);
  return '$prefixo ${_fraseNarracao(nota)}';
}

String _reflexaoBloco(String titulo, int indice, int semente) {
  return _escolherNarracao([
    'Percebe como $titulo se encaixa no desenho inteiro do mapa?',
    'Pensa comigo por um instante: qual palavra de $titulo você guardaria primeiro?',
    'Respira e fixa a ligação: $titulo não está solto, ele conversa com os outros blocos.',
    'Se alguém te perguntasse sobre $titulo agora, você já teria por onde começar, não é?',
    'Repara na lógica: entender $titulo deixa o próximo passo bem mais leve.',
    'Antes de descer, deixa esta ideia assentar por um segundo.',
    'Viu como o mapa transforma um tema grande em partes que cabem na cabeça?',
    'Guarda o sentido de $titulo, porque a gente ainda vai usar essa peça.',
  ], semente + indice * 11);
}

String _ponteProximoBloco(String? proximo, int indice, int semente) {
  if (proximo == null || proximo.isEmpty) {
    return _escolherNarracao([
      'Com isso, a gente fecha a descida e já pode amarrar o mapa inteiro.',
      'Última peça encaixada. Agora vamos olhar o desenho completo.',
      'Pronto, percorremos a trilha. Falta só fechar a ideia.',
    ], semente + indice);
  }
  return _escolherNarracao([
    'Agora que isso ficou claro, a gente desce para $proximo.',
    'Segura essa ideia, porque ela abre a porta de $proximo.',
    'Com essa base, o próximo bloco, $proximo, vai fazer muito mais sentido.',
    'E é justamente daqui que nasce a próxima parada: $proximo.',
    'Vamos seguir a seta do mapa até $proximo.',
  ], semente + indice * 13);
}

String _fechamentoMapa(String titulo, List<String> titulos, int semente) {
  final rota = titulos.where((t) => t.isNotEmpty).join(', ');
  return _escolherNarracao([
    'E assim a gente fecha $titulo. Olha a rota que percorremos: $rota. '
        'Se algum bloco ainda estiver nebuloso, volta nele e ouve de novo, sem pressa.',
    'Pronto, $titulo já não é um monte de tópicos soltos. Passamos por '
        '$rota, ligando uma ideia na outra. Respira, revisa o bloco que '
        'pesou mais e segue confiante.',
    'Para amarrar $titulo, volta mentalmente pela trilha: $rota. '
        'Percebe como cada bloco preparou o seguinte? É essa ligação que '
        'faz o mapa funcionar na memória.',
    'Fechamos $titulo com o mapa inteiro na cabeça: $rota. Se quiser, '
        'ouve de novo só o bloco em que você travou e depois desce até o fim.',
  ], semente);
}

/// Monta a explicacao falada de todo o mapa a partir do mesmo
/// conteudo fiel ao PDF que ja esta na folha. Nenhum fato novo
/// entra: a narracao organiza, conecta e resume os itens e a
/// nota de atencao de cada ramo, bloco por bloco. A fala e
/// dinamica e fluida, ordem de Mason em 2026-12-19: abertura
/// variada por capitulo, no estilo vou explicar para voce em
/// mapa mental, me siga nos blocos, transicoes e reflexoes
/// curtas diferentes por bloco, conectores entre os topicos e
/// ponte para o proximo bloco, nunca a mesma frase repetida em
/// todo mapa nem o primeiro item repetido como resumo.
List<BlocoNarracaoMapa> montarBlocosNarracaoMapa({
  required String titulo,
  required String central,
  required List<Map<String, dynamic>> ramos,
  String itemKey = '',
}) {
  final tituloLimpo = titulo.replaceFirst(RegExp(r'^\d+\.\s*'), '').trim();
  final linhasCentral = central
      .split('\n')
      .map((linha) => linha.trim())
      .where((linha) => linha.isNotEmpty)
      .toList();
  final centralLimpo = linhasCentral.isEmpty
      ? ''
      : linhasCentral.first == tituloLimpo && linhasCentral.length > 1
      ? linhasCentral.skip(1).join(', ')
      : linhasCentral.first;
  final semente = _sementeNarracao(tituloLimpo);
  final blocos = <BlocoNarracaoMapa>[
    BlocoNarracaoMapa(
      indiceVisual: -1,
      titulo: 'Abertura',
      explicacao: _aberturaMapa(tituloLimpo, centralLimpo, semente),
      assetAudio: assetAudioNarracaoMapa(itemKey, -1),
    ),
  ];

  final indicesNarrados = <int>[
    for (var i = 0; i < ramos.length; i++)
      if (ramos[i]['narrar'] != false &&
          ramos[i]['aprofundamento'] != true)
        i,
  ];
  for (var ordem = 0; ordem < indicesNarrados.length; ordem++) {
    final i = indicesNarrados[ordem];
    final ramo = ramos[i];
    final tituloRamo = _txtNarracao(ramo['titulo']);
    final itensBrutos = ramo['itens'];
    final itens = itensBrutos is List
        ? itensBrutos.map(_txtNarracao).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final nota = _txtNarracao(ramo['nota']);
    final proximo = ordem + 1 < indicesNarrados.length
        ? _txtNarracao(ramos[indicesNarrados[ordem + 1]]['titulo'])
        : null;
    final partes = <String>[_transicaoBloco(tituloRamo, ordem, semente)];
    for (var j = 0; j < itens.length; j++) {
      partes.add(_itemFluido(itens[j], j, semente + ordem));
    }
    if (nota.isNotEmpty) {
      partes.add(_atencaoFluida(nota, ordem, semente));
    }
    partes.add(_reflexaoBloco(tituloRamo, ordem, semente));
    partes.add(_ponteProximoBloco(proximo, ordem, semente));
    blocos.add(
      BlocoNarracaoMapa(
        indiceVisual: i,
        titulo: tituloRamo,
        explicacao: partes.where((e) => e.isNotEmpty).join(' '),
        // Audio pela ordem narrada, nao pelo indice visual:
        // ramo de aprofundamento inserido nao desloca o MP3.
        assetAudio: assetAudioNarracaoMapa(itemKey, ordem),
      ),
    );
  }

  blocos.add(
    BlocoNarracaoMapa(
      indiceVisual: ramos.length,
      titulo: 'Fechamento',
      explicacao: _fechamentoMapa(
        tituloLimpo,
        [
          for (final i in indicesNarrados)
            _txtNarracao(ramos[i]['titulo']),
        ],
        semente,
      ),
      assetAudio: assetAudioNarracaoMapa(
        itemKey,
        indicesNarrados.length,
      ),
    ),
  );
  return blocos;
}

/// Contrato do audio gerado, para o teste trocar o player
/// real por um falso e provar a descida, o zoom e a troca de
/// bloco sem depender do aparelho.
abstract interface class NarradorMapa {
  Future<void> falarBloco(BlocoNarracaoMapa bloco);
  Future<void> parar();
  Future<void> fechar();
}

/// Toca o MP3 gerado do bloco, voz feminina Placid Sandbar
/// pt-BR gravada a 1,01x, do cache local ou em fluxo do R2.
/// Nunca cai para a voz sintetica do aparelho: sem audio no
/// servidor e sem cache, o erro aparece para ser corrigido.
class NarradorMapaAudioGerado implements NarradorMapa {
  NarradorMapaAudioGerado([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  int _geracao = 0;

  @override
  Future<void> falarBloco(BlocoNarracaoMapa bloco) async {
    final asset = bloco.assetAudio;
    if (asset == null || asset.isEmpty) {
      throw StateError('Narração gerada ausente para ${bloco.titulo}.');
    }
    final geracao = ++_geracao;
    try {
      await _player.stop();
      if (geracao != _geracao) return;
      final emCache = await CacheConteudoRemoto.caminhoAudioSeEmCache(
        asset,
      );
      if (geracao != _geracao) return;
      if (emCache != null) {
        await _player.setFilePath(emCache);
      } else {
        await _player.setUrl(asset);
        unawaited(
          CacheConteudoRemoto.baixarBytes(asset, guardarMemoria: false),
        );
      }
      // O arquivo ja nasceu a 1,01x; tocar a 1,0 evita 1,0201x.
      await _player.setSpeed(1);
      if (geracao != _geracao) return;
      await _player.play();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'mapa_narracao_audio_gerado');
      rethrow;
    }
  }

  @override
  Future<void> parar() async {
    _geracao++;
    await _player.stop();
  }

  @override
  Future<void> fechar() async {
    _geracao++;
    await _player.dispose();
  }
}

/// Player narrado no rodape, no lugar do Copiar, ordem de
/// Mason em 2026-12-19: controles centralizados, Copiar em
/// cima no cabecalho e sem legenda de texto da explicacao.
class BarraPlayerNarracaoMapa extends StatelessWidget {
  const BarraPlayerNarracaoMapa({
    super.key,
    required this.ativo,
    required this.narrando,
    required this.pausado,
    required this.terminado,
    required this.blocoAtual,
    required this.totalBlocos,
    required this.aoAlternar,
    required this.aoAnterior,
    required this.aoProximo,
    required this.aoParar,
  });

  final bool ativo;
  final bool narrando;
  final bool pausado;
  final bool terminado;
  final int blocoAtual;
  final int totalBlocos;
  final VoidCallback aoAlternar;
  final VoidCallback? aoAnterior;
  final VoidCallback? aoProximo;
  final VoidCallback? aoParar;

  @override
  Widget build(BuildContext context) {
    final progresso = totalBlocos == 0
        ? 0.0
        : ativo
        ? (blocoAtual + 1) / totalBlocos
        : terminado
        ? 1.0
        : 0.0;
    final controles = ativo || pausado;
    return Material(
      key: const Key('player-narracao-mapa'),
      color: const Color(0xFF101827),
      // Mesmo raio de pilula dos botoes do menu flutuante do
      // rodape, ordem de Mason em 2026-12-19.
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 52,
        // Overflow do print de Mason em 2026-12-19: os quatro
        // controles somavam 136 de largura num terco de rodape
        // de cerca de 104 no celular e a coluna estourava 52
        // pixels embaixo. Agora o progresso e faixa sobreposta
        // no pe, sem coluna, e os controles sao compactos e
        // encolhem com FittedBox para caber em qualquer largura.
        child: Stack(
          children: [
            Positioned.fill(
              child: Center(
                child: controles
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Bloco anterior',
                            onPressed: aoAnterior,
                            color: Colors.white,
                            disabledColor: Colors.white30,
                            constraints: const BoxConstraints.tightFor(
                              width: 26,
                              height: 36,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.skip_previous_rounded,
                              size: 20,
                            ),
                          ),
                          IconButton(
                            key: const Key('player-narracao-alternar'),
                            tooltip: narrando
                                ? 'Pausar narração'
                                : 'Continuar narração',
                            onPressed: aoAlternar,
                            color: Colors.white,
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFF005BFF),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            constraints: const BoxConstraints.tightFor(
                              width: 36,
                              height: 36,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              narrando
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 22,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Próximo bloco',
                            onPressed: aoProximo,
                            color: Colors.white,
                            disabledColor: Colors.white30,
                            constraints: const BoxConstraints.tightFor(
                              width: 26,
                              height: 36,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              size: 20,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Parar narração',
                            onPressed: aoParar,
                            color: Colors.white,
                            disabledColor: Colors.white30,
                            constraints: const BoxConstraints.tightFor(
                              width: 26,
                              height: 36,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.stop_rounded, size: 20),
                          ),
                        ],
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: FilledButton.icon(
                        key: const Key('player-narracao-alternar'),
                        onPressed: aoAlternar,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF005BFF),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: Text(
                          terminado ? 'Ouvir de novo' : 'Ouvir mapa',
                          maxLines: 1,
                          style: const TextStyle(fontWeight: FontWeight.w400),
                        ),
                        ),
                      ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: progresso.clamp(0, 1),
                minHeight: 3,
                backgroundColor: const Color(0xFF26324A),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD400)),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
