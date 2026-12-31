// Player global do Vacatio Flutter.
//
// Convertido do comportamento real: miniplayer cápsula do
// components/spotify/SpotifyMiniPlayer.tsx (progresso no topo, capa,
// play branco, próximo, X encerra o áudio) e folha de pílula de
// pages/Pilulas.tsx (96dvh, cantos superiores de 2rem, fundo #141416,
// painel na cor da área, voltar sem matar o áudio, velocidade
// 1x, 1,25x, 1,5x, 2x, tabela Cornell e resumo âmbar).
//
// O áudio vive no singleton [PlayerGlobalVacatio.instancia], fora da
// árvore de widgets: fechar a folha ou trocar de tela não para a faixa.
// Só o X do miniplayer (ou [PlayerGlobalVacatio.fechar]) encerra.
import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart' show SchedulerPhase;
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import 'artigo_micro_animacao.dart';
import 'conteudo_remoto.dart';
import 'offline_downloads.dart';
import 'player_modelos.dart';
import 'transicoes_pagina.dart' show estiloFolhaResponsivaEstudos;
import 'rotas_deferred.dart'
    show SecaoTranscricaoPlayerEstudos, precarregarTranscricaoPlayerEstudos;
import 'r2_compartilhado.dart';
import 'transcricao_modelos.dart'
    show
        FraseTranscricaoEstudos,
        QuestaoVisualTranscricaoEstudos,
        TabelaTranscricaoEstudos;

/// Pergunta e resposta curta da tabela Cornell de uma pílula.
class ParCornellVacatio {
  const ParCornellVacatio(this.pergunta, this.resposta);
  final String pergunta;
  final String resposta;
}

/// Faixa tocável pelo player global: pílula, audioaula, narração de lei.
class FaixaPlayerGlobal {
  const FaixaPlayerGlobal({
    required this.id,
    required this.titulo,
    required this.subtitulo,
    required this.url,
    this.cor = const Color(0xFF5B3DF0),
    this.icone = Icons.headphones,
    this.rotuloArtigo,
    this.cornell = const [],
    this.resumo,
    this.capaAsset,
    this.capaUrl,
    this.aoAbrir,
    this.transcricao = const [],
    this.tabelasTranscricao = const {},
    this.transcricaoTexto,
    this.fonteTitulo,
    this.fonteTexto,
    this.fonteDescricao,
    this.fonteEhArtigo = false,
    this.estudo,
    this.questaoVisual,
    this.mostrarFila = true,
    this.minimalista = false,
    this.transcricaoLigadaInicial = false,
  });

  /// Identidade estável da faixa, por exemplo `cp:5`.
  final String id;
  final String titulo;
  final String subtitulo;
  final String url;
  final Color cor;
  final IconData icone;

  /// Rótulo curto do artigo, por exemplo `Art. 5º`, quando houver.
  final String? rotuloArtigo;
  final List<ParCornellVacatio> cornell;
  final String? resumo;

  /// Capa local do capitulo no card flutuante, audiobook imersivo.
  final String? capaAsset;

  /// Capa remota da faixa, para a notificacao de midia do sistema
  /// mostrar a mesma capa do aplicativo fora dele. Asset local
  /// tambem entra aqui quando a capa do livro e embutida.
  final String? capaUrl;

  /// Tela dedicada que o card flutuante reabre, quando houver.
  /// Sem isto, tocar no card abre a folha comum do player.
  final Future<void> Function(BuildContext context)? aoAbrir;

  /// Transcricao sincronizada da faixa, frase a frase com tempo.
  /// A folha do player mostra a opcao Transcrição desligada e a
  /// pessoa ativa para o texto acompanhar a narracao.
  final List<FraseTranscricaoEstudos> transcricao;
  final Map<int, TabelaTranscricaoEstudos> tabelasTranscricao;

  /// Texto corrido da faixa, quando so o texto existe, sem tempo.
  final String? transcricaoTexto;

  /// Texto real da fonte explicada, por exemplo enunciado da
  /// sumula, para alternancia abaixo do player.
  final String? fonteTitulo;
  final String? fonteTexto;
  final String? fonteDescricao;
  final bool fonteEhArtigo;

  /// Ideia central, Cornell, formula e termos da audioaula.
  final EstudoAudioPlayerEstudos? estudo;
  final QuestaoVisualTranscricaoEstudos? questaoVisual;

  /// Lista da fila embaixo na folha. Lei Seca abre so o artigo
  /// clicado e nao mostra fila, ordem de Wesley em 2026-12-23:
  /// montar centenas de itens embaixo pesava a abertura.
  final bool mostrarFila;

  /// Folha enxuta, regra 633: sem icone acima do titulo,
  /// titulo limpo e controles so do essencial. Pilulas usa,
  /// os outros players seguem como estavam.
  final bool minimalista;

  /// Chavinha de transcricao nascendo ligada, regra 702:
  /// so audioaulas de Materias e da Lei Seca passam true,
  /// os outros players seguem nascendo desligados.
  final bool transcricaoLigadaInicial;

  /// Mesma faixa com a transcricao que chegou depois do
  /// play, sem parar o audio, igual ao padrao da Lei Seca.
  FaixaPlayerGlobal comTranscricao({
    required List<FraseTranscricaoEstudos> frases,
    String? texto,
  }) => FaixaPlayerGlobal(
    id: id,
    titulo: titulo,
    subtitulo: subtitulo,
    url: url,
    cor: cor,
    icone: icone,
    rotuloArtigo: rotuloArtigo,
    cornell: cornell,
    resumo: resumo,
    capaAsset: capaAsset,
    capaUrl: capaUrl,
    aoAbrir: aoAbrir,
    transcricao: frases.isEmpty ? transcricao : frases,
    tabelasTranscricao: tabelasTranscricao,
    transcricaoTexto: texto ?? transcricaoTexto,
    fonteTitulo: fonteTitulo,
    fonteTexto: fonteTexto,
    fonteDescricao: fonteDescricao,
    fonteEhArtigo: fonteEhArtigo,
    estudo: estudo,
    questaoVisual: questaoVisual,
    mostrarFila: mostrarFila,
    minimalista: minimalista,
    transcricaoLigadaInicial: transcricaoLigadaInicial,
  );
}

enum ModoRepeticaoPlayer { desligado, fila, faixa }

/// Motor de áudio atrás do player global. O padrão é o just_audio;
/// teste injeta um motor falso e confere fila, aleatório e repetição
/// sem tocar rede nem plataforma.
abstract class MotorAudioVacatio {
  Stream<Duration> get posicao;
  Stream<Duration?> get duracao;
  Stream<bool> get tocando;

  /// True enquanto a fonte carrega ou bufferiza, false quando
  /// ela esta pronta. Trocar de capitulo com o audio ja tocando
  /// pode nao gerar um novo evento tocando true no just_audio,
  /// porque o estado ja era true, e o spinner ficava infinito
  /// mesmo com o capitulo novo andando. Este fluxo e a prova
  /// de pronto que apaga o carregando. Motor falso antigo sem
  /// este fluxo continua valido com o fluxo vazio.
  Stream<bool> get carregando => const Stream<bool>.empty();

  /// Emite quando a faixa chega ao fim natural.
  Stream<void> get terminou;

  /// Prepara a fonte sem esperar o audio inteiro carregar: o
  /// play seguinte e quem dispara o carregamento e toca assim
  /// que houver audio pronto, igual a documentacao do just_audio.
  Future<void> carregar(String url, {Duration posicaoInicial = Duration.zero});
  Future<void> tocar();
  Future<void> pausar();
  Future<void> buscar(Duration destino);
  Future<void> definirVelocidade(double velocidade);
  Future<void> parar();
  Future<void> dispose();
}

class MotorJustAudioVacatio extends MotorAudioVacatio {
  MotorJustAudioVacatio([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  /// Fila das trocas de fonte: tocar capitulo atras de capitulo
  /// nao deixa duas cargas disputarem o mesmo AudioPlayer, com
  /// a antiga terminando depois e vencendo a nova.
  Future<void> _filaCarga = Future<void>.value();

  @override
  Stream<Duration> get posicao => _player.positionStream;
  @override
  Stream<Duration?> get duracao => _player.durationStream;
  @override
  Stream<bool> get tocando => _player.playingStream;
  @override
  Stream<bool> get carregando => _player.playerStateStream
      .map(
        (estado) =>
            estado.processingState == ProcessingState.loading ||
            estado.processingState == ProcessingState.buffering,
      )
      .distinct();
  @override
  Stream<void> get terminou => _player.playerStateStream
      .where((estado) => estado.processingState == ProcessingState.completed)
      .map((_) {});
  @override
  Future<void> carregar(String url, {Duration posicaoInicial = Duration.zero}) {
    final carga = _filaCarga.then(
      (_) => _carregarAgora(url, posicaoInicial: posicaoInicial),
    );
    // A fila segue mesmo se uma carga falhar, a proxima troca
    // de capitulo nao herda o erro da anterior.
    _filaCarga = carga.catchError((Object _) {});
    return carga;
  }

  Future<void> _carregarAgora(
    String url, {
    Duration posicaoInicial = Duration.zero,
  }) async {
    // Para a fonte anterior antes de trocar: sem isto o estado
    // tocando ja era true e nenhum evento novo apagava o
    // spinner do capitulo novo.
    await _player.stop();
    // Sem preload aguardado: setUrl, setAsset e setFilePath com
    // preload true so completam quando a duracao e conhecida, e
    // o play ficava atras dessa espera, com a barra ja na tela e
    // nenhum audio. Com preload false a fonte e registrada na
    // hora e o play logo em seguida dispara o carregamento e
    // toca assim que o primeiro trecho estiver pronto, que e o
    // comportamento documentado do just_audio.
    final inicio = posicaoInicial > Duration.zero ? posicaoInicial : null;
    // Audiobook piloto embutido: asset: toca do pacote, sem rede.
    if (url.startsWith('asset:')) {
      await _player.setAsset(
        url.substring('asset:'.length),
        preload: false,
        initialPosition: inicio,
      );
      return;
    }
    // Faixa baixada toca do arquivo local, sem rede, venha de onde
    // vier. Cache antigo pode estar chaveado pela URL de origem.
    // Uma varredura so do registro offline, com prazo curto: se a
    // conferencia demorar, toca da rede em vez de segurar o play
    // atras do indice de downloads.
    final normalizada = normalizarUrlR2Compartilhado(url);
    final local = url.startsWith('file://')
        ? url
        : await ServicoDownloadsOfflineVacatio.instancia
              .uriLocalPorUrls([normalizada, url])
              .timeout(const Duration(milliseconds: 400), onTimeout: () => null)
              .catchError((_) => null);
    // Cache local do conteudo remoto: audio do R2 ja baixado
    // toca do aparelho, e a primeira escuta em fluxo enche o
    // cache em segundo plano para a proxima, sem segurar o
    // play. Midia pesada mora no R2, nao na build.
    final emCacheRemoto = local == null && !url.startsWith('file://')
        ? await CacheConteudoRemoto.caminhoAudioSeEmCache(normalizada)
              .timeout(const Duration(milliseconds: 250), onTimeout: () => null)
              .catchError((_) => null)
        : null;
    final alvo =
        local ??
        (emCacheRemoto == null
            ? normalizada
            : Uri.file(emCacheRemoto).toString());
    if (local == null && emCacheRemoto == null && alvo.startsWith('http')) {
      // Encher o cache baixando o arquivo inteiro ao mesmo tempo
      // do fluxo disputava a rede com o comeco do audio e a
      // entrada engasgava, correcao de Wesley em 2026-12-23.
      // O cache enche depois, com o audio ja andando e com
      // folga de buffer, sem segurar nem disputar o play.
      unawaited(
        Future<void>.delayed(const Duration(seconds: 20), () async {
          await CacheConteudoRemoto.baixarBytes(alvo, guardarMemoria: false);
        }),
      );
    }
    if (alvo.startsWith('file://')) {
      await _player.setFilePath(
        Uri.parse(alvo).toFilePath(),
        preload: false,
        initialPosition: inicio,
      );
    } else {
      await _player.setUrl(alvo, preload: false, initialPosition: inicio);
    }
  }

  @override
  Future<void> tocar() => _player.play();
  @override
  Future<void> pausar() => _player.pause();
  @override
  Future<void> buscar(Duration destino) => _player.seek(destino);
  @override
  Future<void> definirVelocidade(double velocidade) =>
      _player.setSpeed(velocidade);
  @override
  Future<void> parar() => _player.stop();
  @override
  Future<void> dispose() => _player.dispose();
}

/// Singleton do player global, com fila, próximo e anterior, aleatório,
/// repetição desligada, da fila ou da faixa, e velocidade.
class PlayerGlobalVacatio extends ChangeNotifier {
  PlayerGlobalVacatio({MotorAudioVacatio? motor, Random? fonteAleatoria})
    : _motor = motor ?? MotorJustAudioVacatio(),
      _aleatorioFonte = fonteAleatoria ?? Random() {
    _assinaturas.add(
      _motor.posicao.listen((valor) {
        // Posicao andando e prova de audio tocando: spinner
        // nunca fica girando com o tempo avancando na tela.
        if (_carregando && valor > _posicao && (_intencaoTocar ?? false)) {
          _carregando = false;
          _tocando = true;
        }
        _posicao = valor;
        _notificar();
      }),
    );
    _assinaturas.add(
      _motor.duracao.listen((valor) {
        _duracao = valor;
        _notificar();
      }),
    );
    _assinaturas.add(
      _motor.tocando.listen((valor) {
        _tocando = valor;
        // Carregando apaga quando o audio comeca de verdade, e
        // o prazo da carga se cumpre junto: nao sobra
        // temporizador para marcar erro numa faixa que ja toca.
        if (valor) {
          _carregando = false;
          _prazoCarga?.cancel();
          _prazoCarga = null;
        }
        _notificar();
      }),
    );
    _assinaturas.add(
      _motor.carregando.listen((valor) {
        // Fonte pronta com intencao de tocar apaga o spinner,
        // mesmo sem novo evento tocando true na troca de
        // capitulo. Buffer no meio da faixa nao acende spinner
        // de novo, quem avisa e a posicao parada.
        if (!valor && (_intencaoTocar ?? false) && temFaixa) {
          _carregando = false;
          _notificar();
        }
      }),
    );
    _assinaturas.add(_motor.terminou.listen((_) => _aoTerminar()));
  }

  /// Instância única do aplicativo. Criada só no primeiro uso.
  static final PlayerGlobalVacatio instancia = PlayerGlobalVacatio();

  /// Gancho da notificacao de midia, registrado por
  /// player_notificacao.dart. Chamado a cada play para o
  /// servico tentar subir de novo se a abertura falhou, sem
  /// import circular entre os dois arquivos.
  static Future<void> Function()? garantirNotificacaoMidia;

  /// Velocidades da folha de pílula do Vacatio real, nesta ordem.
  static const velocidades = <double>[1, 1.25, 1.5, 2];

  final MotorAudioVacatio _motor;
  final Random _aleatorioFonte;
  final _assinaturas = <StreamSubscription<dynamic>>[];

  List<FaixaPlayerGlobal> _fila = const [];
  List<int> _ordem = const [];
  int _posNaOrdem = -1;
  bool _tocando = false;
  bool _carregando = false;
  bool _aleatorio = false;
  bool _descartado = false;
  ModoRepeticaoPlayer _repeticao = ModoRepeticaoPlayer.desligado;
  double _velocidade = 1;
  Duration _posicao = Duration.zero;
  Duration? _duracao;
  String? _erro;

  List<FaixaPlayerGlobal> get fila => List.unmodifiable(_fila);

  /// Índices da fila na ordem de reprodução, já com aleatório aplicado.
  List<int> get ordemReproducao => List.unmodifiable(_ordem);
  int get indiceAtual => (_posNaOrdem >= 0 && _posNaOrdem < _ordem.length)
      ? _ordem[_posNaOrdem]
      : -1;
  FaixaPlayerGlobal? get faixaAtual =>
      indiceAtual >= 0 ? _fila[indiceAtual] : null;

  /// Posicao da faixa atual na ordem de reproducao, para a fila
  /// da notificacao de midia apontar para a faixa certa.
  int get posicaoNaOrdem => _posNaOrdem;
  bool get tocando => _tocando;
  bool get carregando => _carregando;
  bool get aleatorio => _aleatorio;
  ModoRepeticaoPlayer get repeticao => _repeticao;
  double get velocidade => _velocidade;
  Duration get posicao => _posicao;
  Duration? get duracao => _duracao;
  String? get erro => _erro;
  bool get temFaixa => faixaAtual != null;
  bool get temProxima =>
      _posNaOrdem >= 0 &&
      (_posNaOrdem < _ordem.length - 1 ||
          (_repeticao == ModoRepeticaoPlayer.fila && _ordem.length > 1));
  bool get temAnterior =>
      _posNaOrdem > 0 || _posicao > const Duration(seconds: 3);

  // Nullable de proposito: campo novo no singleton ja montado entra
  // nulo no hot reload do preview. Null vale zero em todos os usos.
  int? _solicitacoesOcultarMiniplayerGlobal;

  // Folhas completas do player abertas agora. Nullable pelo
  // mesmo motivo do campo acima, hot reload. Enquanto houver
  // folha aberta, nenhum miniplayer aparece, nem o global nem
  // capsula embutida com ignorarOcultacaoGlobal: nunca dois
  // players na tela, ordem de Mason em 2026-12-23. Fechar a
  // folha zera a contagem e o miniplayer flutuante aparece.
  int? _folhasPlayerAbertas;

  bool get folhaPlayerAberta => (_folhasPlayerAbertas ?? 0) > 0;

  void registrarFolhaPlayerAberta() {
    _folhasPlayerAbertas = (_folhasPlayerAbertas ?? 0) + 1;
    _notificarNoFimDoQuadro();
  }

  void registrarFolhaPlayerFechada() {
    final atual = _folhasPlayerAbertas ?? 0;
    _folhasPlayerAbertas = atual > 0 ? atual - 1 : 0;
    _notificarNoFimDoQuadro();
  }

  // A folha registra no initState e no dispose, fases em que
  // notificar na hora chama setState do miniplayer durante o
  // build e com a arvore travada (build 170, folha Cornell).
  // A contagem muda ja, o aviso sai no fim do quadro, uma vez.
  bool? _avisoFolhaAgendado;

  void _notificarNoFimDoQuadro() {
    // Fora da fase de build o aviso sai na hora: adiar sempre
    // deixava o miniplayer visivel um quadro a mais ao lado da
    // folha aberta (build 170.4).
    final fase = WidgetsBinding.instance.schedulerPhase;
    if (fase == SchedulerPhase.idle ||
        fase == SchedulerPhase.postFrameCallbacks) {
      _notificar();
      return;
    }
    if (_avisoFolhaAgendado ?? false) return;
    _avisoFolhaAgendado = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _avisoFolhaAgendado = false;
      _notificar();
    });
  }

  // Intencao de tocar e geracao da carga, nullable pelo mesmo
  // motivo do campo acima. A intencao separa pausar durante o
  // carregamento de tocar de novo, e a geracao impede o prazo
  // de uma faixa antiga de marcar erro na faixa nova.
  bool? _intencaoTocar;
  int? _geracaoCarga;

  // Prazo de 20 segundos da carga atual, cancelavel: audio que
  // comecou, faixa fechada, carga nova e player descartado nao
  // deixam temporizador vivo atras. Com Future.delayed ele
  // ficava pendente ate o fim mesmo com a guarda de geracao
  // impedindo o erro, e o teste da folha Cornell fechava com
  // temporizador pendente depois de desmontar a arvore
  // (build 165.4). Anulavel pelo hot reload, nulo vale sem prazo.
  Timer? _prazoCarga;

  /// A folha do termo do Dicionario mostra a propria barra no lugar
  /// do botao Ouvir termo. Enquanto ela esta aberta, a capsula
  /// global some para nao duplicar nem cobrir a definicao. Ao fechar
  /// a folha, a capsula global volta se o audio continuar.
  // Ocultacao por token, regra 586: cada tela que esconde o
  // miniplayer guarda o token dela e libera so o dela, uma vez.
  // Contagem solta vazava quando uma tela liberava duas vezes,
  // como ler PDF nos Exploradores, e outra tela continuava
  // escondendo sem dono, miniplayer sumido ao sair do audiobook
  // no Galaxy. Nullable pelo hot reload, nulo vale conjunto vazio.
  Set<Object>? _ocultacoesMiniplayerGlobal;

  bool get miniplayerGlobalOculto =>
      (_solicitacoesOcultarMiniplayerGlobal ?? 0) > 0 ||
      (_ocultacoesMiniplayerGlobal?.isNotEmpty ?? false);

  Object ocultarMiniplayerGlobal() {
    final token = Object();
    (_ocultacoesMiniplayerGlobal ??= <Object>{}).add(token);
    _notificar();
    return token;
  }

  void mostrarMiniplayerGlobal([Object? token]) {
    if (token != null) {
      _ocultacoesMiniplayerGlobal?.remove(token);
    } else {
      final atual = _solicitacoesOcultarMiniplayerGlobal ?? 0;
      _solicitacoesOcultarMiniplayerGlobal = atual > 0 ? atual - 1 : 0;
    }
    _notificar();
  }

  void _notificar() {
    if (!_descartado) notifyListeners();
  }

  /// Troca a fila inteira e já toca a faixa de [indice], como tocar um
  /// artigo abre a fila da lei naquela pílula.
  Future<void> tocarFila(
    List<FaixaPlayerGlobal> faixas, {
    int indice = 0,
    Duration posicaoInicial = Duration.zero,
  }) async {
    if (faixas.isEmpty) return;
    final inicio = indice.clamp(0, faixas.length - 1);
    // Regra 607: toque repetido no mesmo card nao recarrega a
    // mesma fila nem volta o audio ao inicio. Carregando ou
    // tocando, mantem. Pausado no meio, retoma de onde parou.
    // Posicao inicial explicita e erro continuam recarregando.
    final mesmaFila =
        _fila.length == faixas.length &&
        List.generate(faixas.length, (i) => i).every(
          (i) => _fila[i].id == faixas[i].id && _fila[i].url == faixas[i].url,
        );
    if (mesmaFila &&
        indiceAtual == inicio &&
        posicaoInicial == Duration.zero &&
        _erro == null &&
        faixaAtual != null) {
      if (_carregando || _tocando) return;
      if (_posicao > Duration.zero) {
        await alternarPlayPause();
        return;
      }
    }
    _fila = List.of(faixas);
    _ordem = _montarOrdem(inicio);
    _posNaOrdem = _ordem.indexOf(inicio);
    await _carregarAtual(posicaoInicial: posicaoInicial);
  }

  Future<void> tocarFaixa(FaixaPlayerGlobal faixa) => tocarFila([faixa]);

  /// Troca a faixa de mesmo id ja na fila, sem parar o audio.
  /// A Lei Seca abre o artigo leve na hora e a transcricao e o
  /// estudo do artigo clicado chegam depois, entrando na folha
  /// aberta sem reabrir nem engasgar, regra 484.
  void atualizarFaixa(FaixaPlayerGlobal faixa) {
    final i = _fila.indexWhere((f) => f.id == faixa.id);
    if (i < 0) return;
    _fila = [..._fila]..[i] = faixa;
    _notificar();
  }

  /// Acrescenta no fim da fila sem interromper o que está tocando.
  void adicionarAFila(FaixaPlayerGlobal faixa) {
    if (_fila.isEmpty) {
      _fila = [faixa];
      _ordem = [0];
      _posNaOrdem = 0;
      _notificar();
      return;
    }
    _fila = [..._fila, faixa];
    _ordem = [..._ordem, _fila.length - 1];
    _notificar();
  }

  List<int> _montarOrdem(int atual) {
    final indices = List.generate(_fila.length, (i) => i);
    if (!_aleatorio) return indices;
    final resto = indices.where((i) => i != atual).toList()
      ..shuffle(_aleatorioFonte);
    return [atual, ...resto];
  }

  /// Aguarda o servico de midia do sistema subir antes de o
  /// audio comecar: anuncio de tocando sem tratador registrado
  /// nao liga o servico em primeiro plano e a notificacao nao
  /// nasce, correcao de 2026-12-23. Teto curto para servico
  /// travado nunca segurar o play: vencido, toca dentro do
  /// aplicativo e o proximo play tenta de novo.
  Future<void> _garantirNotificacaoAntesDoPlay() async {
    final garantir = garantirNotificacaoMidia;
    if (garantir == null) return;
    try {
      await garantir().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Notificacao nao segura o audio.
    }
  }

  Future<void> _carregarAtual({Duration posicaoInicial = Duration.zero}) async {
    final faixa = faixaAtual;
    if (faixa == null) return;
    // Estado primeiro, servico depois: aguardar a notificacao
    // antes de avisar a tela deixava o toque sem resposta e a
    // folha so abria depois, a engasgada de Wesley em
    // 2026-12-23. Agora a faixa e o carregando aparecem no
    // mesmo quadro do toque e o servico sobe em paralelo.
    final geracao = (_geracaoCarga ?? 0) + 1;
    _geracaoCarga = geracao;
    _intencaoTocar = true;
    _erro = null;
    _carregando = true;
    _posicao = posicaoInicial;
    _duracao = null;
    _notificar();
    // Transcricao e estudo moram em chunk deferred: baixar e
    // montar essa parte em paralelo com o audio, nunca no
    // caminho do toque nem da subida da folha.
    precarregarTranscricaoPlayerEstudos();
    await _garantirNotificacaoAntesDoPlay();
    if (_geracaoCarga != geracao || !(_intencaoTocar ?? false)) return;
    // Prazo honesto: se em 20 segundos o audio nao comecou, a
    // barra mostra o erro e tocar nela tenta de novo, em vez de
    // ficar parada sem som e sem explicacao. Timer cancelavel,
    // nunca Future.delayed: carga nova cancela o prazo da
    // anterior em vez de empilhar temporizador guardado so
    // pela geracao.
    _prazoCarga?.cancel();
    _prazoCarga = Timer(const Duration(seconds: 20), () {
      _prazoCarga = null;
      if (_descartado || _geracaoCarga != geracao) return;
      if ((_intencaoTocar ?? false) && !_tocando && _erro == null) {
        _erro = 'Áudio demorou para começar. Toque para tentar de novo.';
        _carregando = false;
        _intencaoTocar = false;
        _notificar();
      }
    });
    try {
      await _motor.carregar(faixa.url, posicaoInicial: posicaoInicial);
      if (_geracaoCarga != geracao || !(_intencaoTocar ?? false)) return;
      unawaited(
        _motor.definirVelocidade(_velocidade).catchError((Object _) {}),
      );
      // play() do just_audio só completa ao pausar ou terminar, por isso
      // não se espera aqui: quem manda no estado é o fluxo tocando.
      // O play vai logo apos registrar a fonte, sem esperar preload,
      // entao ele mesmo dispara o carregamento.
      unawaited(
        _motor.tocar().catchError((Object _) {
          if (_geracaoCarga != geracao) return;
          _prazoCarga?.cancel();
          _prazoCarga = null;
          _erro = 'Áudio não carregou agora. Confira a conexão.';
          _tocando = false;
          _carregando = false;
          _intencaoTocar = false;
          _notificar();
        }),
      );
    } catch (_) {
      if (_geracaoCarga != geracao) return;
      _prazoCarga?.cancel();
      _prazoCarga = null;
      _erro = 'Áudio não carregou agora. Confira a conexão.';
      _tocando = false;
      _carregando = false;
      _intencaoTocar = false;
      _notificar();
    }
  }

  /// Tenta carregar a faixa atual de novo depois de um erro de rede.
  Future<void> tentarDeNovo() => _carregarAtual();

  Future<void> alternarPlayPause() async {
    if (!temFaixa) return;
    if (_tocando || (_intencaoTocar ?? false)) {
      // Pausar vale tambem durante o carregamento, antes de o
      // primeiro som sair. Sem a intencao, tocar na barra nesse
      // meio chamava play de novo em vez de pausar.
      _intencaoTocar = false;
      _carregando = false;
      _notificar();
      await _motor.pausar();
    } else if (_erro != null) {
      await _carregarAtual();
    } else {
      _intencaoTocar = true;
      _carregando = true;
      _notificar();
      await _garantirNotificacaoAntesDoPlay();
      unawaited(
        _motor.tocar().catchError((Object _) {
          _prazoCarga?.cancel();
          _prazoCarga = null;
          _erro = 'Áudio não carregou agora. Confira a conexão.';
          _carregando = false;
          _intencaoTocar = false;
          _notificar();
        }),
      );
    }
  }

  Future<void> proxima() async {
    if (_posNaOrdem < 0) return;
    if (_posNaOrdem < _ordem.length - 1) {
      _posNaOrdem++;
      await _carregarAtual();
    } else if (_repeticao == ModoRepeticaoPlayer.fila && _ordem.isNotEmpty) {
      _posNaOrdem = 0;
      await _carregarAtual();
    }
  }

  /// Anterior volta de faixa, mas com mais de 3 segundos tocados só
  /// reinicia a atual, igual ao player de música.
  Future<void> anterior() async {
    if (_posNaOrdem < 0) return;
    if (_posicao > const Duration(seconds: 3) || _posNaOrdem == 0) {
      await buscarPara(Duration.zero);
      return;
    }
    _posNaOrdem--;
    await _carregarAtual();
  }

  Future<void> irParaIndice(int indice) async {
    final pos = _ordem.indexOf(indice);
    if (pos < 0) return;
    _posNaOrdem = pos;
    await _carregarAtual();
  }

  Future<void> _aoTerminar() async {
    if (!temFaixa) return;
    switch (_repeticao) {
      case ModoRepeticaoPlayer.faixa:
        await buscarPara(Duration.zero);
        unawaited(_motor.tocar().catchError((Object _) {}));
      case ModoRepeticaoPlayer.fila:
        await proxima();
      case ModoRepeticaoPlayer.desligado:
        if (_posNaOrdem < _ordem.length - 1) {
          await proxima();
        } else {
          _tocando = false;
          _intencaoTocar = false;
          _notificar();
        }
    }
  }

  void alternarAleatorio() {
    _aleatorio = !_aleatorio;
    final atual = indiceAtual;
    if (atual >= 0) {
      _ordem = _montarOrdem(atual);
      _posNaOrdem = _ordem.indexOf(atual);
    }
    _notificar();
  }

  void alternarRepeticao() {
    _repeticao = switch (_repeticao) {
      ModoRepeticaoPlayer.desligado => ModoRepeticaoPlayer.fila,
      ModoRepeticaoPlayer.fila => ModoRepeticaoPlayer.faixa,
      ModoRepeticaoPlayer.faixa => ModoRepeticaoPlayer.desligado,
    };
    _notificar();
  }

  Future<void> definirVelocidade(double valor) async {
    _velocidade = valor;
    _notificar();
    try {
      await _motor.definirVelocidade(valor);
    } catch (_) {
      // Sem faixa carregada a velocidade vale no próximo carregamento.
    }
  }

  Future<void> alternarVelocidade() {
    final i = velocidades.indexOf(_velocidade);
    return definirVelocidade(velocidades[(i + 1) % velocidades.length]);
  }

  Future<void> buscarPara(Duration destino) async {
    final total = _duracao;
    var alvo = destino < Duration.zero ? Duration.zero : destino;
    if (total != null && alvo > total) alvo = total;
    _posicao = alvo;
    _notificar();
    try {
      await _motor.buscar(alvo);
    } catch (_) {
      // Busca sem áudio carregado não derruba o player.
    }
  }

  Future<void> pularSegundos(int segundos) =>
      buscarPara(_posicao + Duration(seconds: segundos));

  /// Encerra o áudio e some com o miniplayer. Fechar a folha completa
  /// não chama isto, a faixa continua tocando atrás.
  Future<void> fechar() async {
    _prazoCarga?.cancel();
    _prazoCarga = null;
    try {
      await _motor.parar();
    } catch (_) {
      // Encerrar nunca pode travar a tela.
    }
    _fila = const [];
    _ordem = const [];
    _posNaOrdem = -1;
    _tocando = false;
    _carregando = false;
    _intencaoTocar = false;
    _geracaoCarga = (_geracaoCarga ?? 0) + 1;
    _erro = null;
    _posicao = Duration.zero;
    _duracao = null;
    _notificar();
  }

  @override
  void dispose() {
    _descartado = true;
    _prazoCarga?.cancel();
    _prazoCarga = null;
    for (final assinatura in _assinaturas) {
      unawaited(assinatura.cancel());
    }
    unawaited(_motor.dispose());
    super.dispose();
  }
}

String formatarTempoPlayer(Duration tempo) {
  final total = tempo.isNegative ? Duration.zero : tempo;
  final minutos = total.inMinutes;
  final segundos = total.inSeconds % 60;
  return '$minutos:${segundos.toString().padLeft(2, '0')}';
}

/// Escurece ou clareia dentro da mesma cor, igual ao shade do real.
Color shadePlayerGlobal(Color cor, double amt) {
  int canal(double valor) {
    final alvo = amt >= 0 ? 1.0 : 0.0;
    return ((valor + (alvo - valor) * amt.abs()) * 255).round().clamp(0, 255);
  }

  return Color.fromARGB(255, canal(cor.r), canal(cor.g), canal(cor.b));
}

LinearGradient fundoCorPlayerGlobal(Color cor) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [shadePlayerGlobal(cor, .14), cor, shadePlayerGlobal(cor, -.24)],
  stops: const [0, .52, 1],
);

typedef EhFavoritaPlayer = bool Function(FaixaPlayerGlobal faixa);
typedef AlternarFavoritoPlayer = Future<void> Function(FaixaPlayerGlobal faixa);

/// Botao do miniplayer sem tooltip: a capsula global mora no
/// builder do MaterialApp, acima do Navigator, onde nao existe
/// Overlay ancestral. IconButton com tooltip cria RawTooltip e
/// quebrava em tela vermelha "No Overlay widget found". O rotulo
/// vai por Semantics, sem depender de Overlay.
class _BotaoMiniplayerSemOverlay extends StatelessWidget {
  const _BotaoMiniplayerSemOverlay({
    super.key,
    required this.rotulo,
    required this.icone,
    required this.cor,
    required this.aoTocar,
    this.tamanhoIcone = 22,
  });

  final String rotulo;
  final IconData icone;
  final Color cor;
  final VoidCallback? aoTocar;
  final double tamanhoIcone;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: aoTocar != null,
      label: rotulo,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: aoTocar,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icone,
              size: tamanhoIcone,
              color: aoTocar == null ? Colors.white38 : cor,
            ),
          ),
        ),
      ),
    );
  }
}

/// Aberturas de tela de audio em andamento, por chave estavel.
///
/// Regra 607, correcao de Wesley em 2026-12-24 pelo Audiobooks:
/// card que espera catalogo, recente ou biblioteca deferred antes
/// de empurrar a rota aceitava varios toques e empilhava a mesma
/// tela. Cada copia imersiva escondia o miniplayer com token
/// proprio, sair de uma ainda deixava outra por baixo e o
/// flutuante nao aparecia. A mesma chave devolve o mesmo futuro
/// enquanto a abertura ou a rota nao termina. Depois que fecha,
/// a chave libera e o proximo toque abre de novo, uma vez.
Map<String, Future<void>>? _aberturasAudioUmaVezEstudos;

Future<void> abrirUmaVezAudioEstudos(
  String chave,
  Future<void> Function() abrir,
) {
  final aberturas = _aberturasAudioUmaVezEstudos ??= {};
  final existente = aberturas[chave];
  if (existente != null) return existente;
  late final Future<void> futuro;
  futuro = Future<void>.sync(abrir).whenComplete(() {
    if (identical(aberturas[chave], futuro)) aberturas.remove(chave);
  });
  aberturas[chave] = futuro;
  return futuro;
}

bool aberturaAudioEmAndamentoEstudos(String chave) =>
    _aberturasAudioUmaVezEstudos?.containsKey(chave) ?? false;

/// Miniplayer cápsula flutuante. Some sem faixa, tocar abre a folha
/// completa, X encerra o áudio de verdade.
class MiniplayerGlobalVacatio extends StatelessWidget {
  const MiniplayerGlobalVacatio({
    super.key,
    this.player,
    this.aoAbrirFolha,
    this.ehFavorita,
    this.aoAlternarFavorito,
    this.ignorarOcultacaoGlobal = false,
    this.recuoHorizontal = 12,
  });

  final PlayerGlobalVacatio? player;
  final VoidCallback? aoAbrirFolha;
  final EhFavoritaPlayer? ehFavorita;
  final AlternarFavoritoPlayer? aoAlternarFavorito;

  /// A barra embutida no lugar do botao Ouvir termo do Dicionario e
  /// a mesma capsula, entao ela ignora a ocultacao que esconde a
  /// capsula global duplicada enquanto a folha do termo esta aberta.
  final bool ignorarOcultacaoGlobal;

  /// Recuo lateral da capsula. Embutida numa lista que ja tem margem,
  /// entra zero para alinhar com o conteudo.
  final double recuoHorizontal;

  @override
  Widget build(BuildContext context) {
    final tocador = player ?? PlayerGlobalVacatio.instancia;
    return ListenableBuilder(
      listenable: tocador,
      builder: (context, _) {
        final faixa = tocador.faixaAtual;
        if (faixa == null ||
            tocador.folhaPlayerAberta ||
            (!ignorarOcultacaoGlobal && tocador.miniplayerGlobalOculto)) {
          return const SizedBox.shrink();
        }
        final total = tocador.duracao?.inMilliseconds ?? 0;
        final fracao = total > 0
            ? (tocador.posicao.inMilliseconds / total).clamp(0.0, 1.0)
            : 0.0;
        final favorita = ehFavorita?.call(faixa) ?? false;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: recuoHorizontal),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('miniplayer-global'),
              borderRadius: BorderRadius.circular(999),
              onTap:
                  aoAbrirFolha ??
                  (faixa.aoAbrir == null
                      ? () => abrirFolhaPlayerGlobal(
                          context,
                          player: tocador,
                          ehFavorita: ehFavorita,
                          aoAlternarFavorito: aoAlternarFavorito,
                        )
                      : () => faixa.aoAbrir!(context)),
              child: Container(
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xF217171A),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .12),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black54,
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Stack(
                    children: [
                      FractionallySizedBox(
                        widthFactor: fracao,
                        child: Container(
                          color: faixa.cor.withValues(alpha: .22),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                        child: Row(
                          children: [
                            // Ondas sonoras saindo do circulo da
                            // faixa enquanto carrega ou toca,
                            // ordem de Mason em 2026-12-20.
                            OndasSonorasNarracao(
                              ativa: tocador.tocando || tocador.carregando,
                              cor: faixa.cor,
                              tamanho: 44,
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: fundoCorPlayerGlobal(faixa.cor),
                                  shape: BoxShape.circle,
                                ),
                                child: faixa.capaAsset == null
                                    ? Icon(
                                        tocador.carregando
                                            ? Icons.hourglass_top
                                            : faixa.icone,
                                        color: const Color(0xFFFDE68A),
                                        size: 22,
                                      )
                                    : ClipOval(
                                        child: Image.asset(
                                          faixa.capaAsset!,
                                          fit: BoxFit.cover,
                                          cacheWidth: 144,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tocador.erro ?? faixa.titulo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                      height: 1.15,
                                    ),
                                  ),
                                  Text(
                                    faixa.subtitulo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: .62,
                                      ),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (aoAlternarFavorito != null)
                              _BotaoMiniplayerSemOverlay(
                                rotulo: favorita
                                    ? 'Remover dos favoritos'
                                    : 'Adicionar aos favoritos',
                                icone: favorita
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                tamanhoIcone: 20,
                                cor: favorita
                                    ? const Color(0xFFF43F5E)
                                    : Colors.white70,
                                aoTocar: () => aoAlternarFavorito!(faixa),
                              ),
                            Material(
                              color: Colors.white,
                              shape: const CircleBorder(),
                              child: InkWell(
                                key: const Key('miniplayer-play'),
                                customBorder: const CircleBorder(),
                                onTap: tocador.alternarPlayPause,
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    tocador.tocando
                                        ? Icons.pause
                                        : Icons.play_arrow,
                                    color: Colors.black,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                            _BotaoMiniplayerSemOverlay(
                              rotulo: 'Próxima faixa',
                              icone: Icons.skip_next,
                              cor: Colors.white,
                              aoTocar: tocador.temProxima
                                  ? tocador.proxima
                                  : null,
                            ),
                            _BotaoMiniplayerSemOverlay(
                              key: const Key('miniplayer-fechar'),
                              rotulo: 'Encerrar áudio',
                              icone: Icons.close,
                              tamanhoIcone: 19,
                              cor: Colors.white70,
                              aoTocar: tocador.fechar,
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
        );
      },
    );
  }
}

/// Envolve uma tela e mantém o miniplayer por cima do conteúdo.
/// [margemInferior] é a altura do rodapé da tela, para a cápsula
/// flutuar acima dele sem cobrir a navegação.
class PlayerGlobalOverlayVacatio extends StatelessWidget {
  const PlayerGlobalOverlayVacatio({
    super.key,
    required this.child,
    this.player,
    this.margemInferior = 0,
    this.aoAbrirFolha,
    this.ehFavorita,
    this.aoAlternarFavorito,
  });

  final Widget child;
  final PlayerGlobalVacatio? player;
  final double margemInferior;
  // No builder do MaterialApp o miniplayer mora acima do
  // Navigator, entao o contexto dele nao acha Navigator nenhum
  // para abrir a folha. Quem monta passa a abertura pelo
  // contexto do Navigator raiz.
  final VoidCallback? aoAbrirFolha;
  final EhFavoritaPlayer? ehFavorita;
  final AlternarFavoritoPlayer? aoAlternarFavorito;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          bottom: margemInferior + 10,
          child: SafeArea(
            top: false,
            child: MiniplayerGlobalVacatio(
              player: player,
              aoAbrirFolha: aoAbrirFolha,
              ehFavorita: ehFavorita,
              aoAlternarFavorito: aoAlternarFavorito,
            ),
          ),
        ),
      ],
    );
  }
}

/// Esconde o miniplayer global somente enquanto esta tela e a
/// rota atual e nao esta coberta por outra pagina ou folha.
///
/// Regra 607: token preso ao dispose nao bastava. Audiobook
/// imersivo coberto por livro, PDF ou outra copia repetida
/// continuava dono da ocultacao mesmo fora da frente, e sair da
/// tela nao trazia o flutuante. Aqui a rota manda: cobriu ou
/// saiu, libera o token na hora. Voltou para a frente e a
/// cobertura terminou de sair, esconde de novo. Dispose libera
/// uma vez, sem tocar no token de outra tela.
class OcultarMiniplayerEnquantoRotaAtualEstudos extends StatefulWidget {
  const OcultarMiniplayerEnquantoRotaAtualEstudos({
    super.key,
    required this.child,
    this.player,
    this.ativo = true,
  });

  final Widget child;
  final PlayerGlobalVacatio? player;
  final bool ativo;

  @override
  State<OcultarMiniplayerEnquantoRotaAtualEstudos> createState() =>
      _OcultarMiniplayerEnquantoRotaAtualEstudosState();
}

class _OcultarMiniplayerEnquantoRotaAtualEstudosState
    extends State<OcultarMiniplayerEnquantoRotaAtualEstudos> {
  PlayerGlobalVacatio get _player =>
      widget.player ?? PlayerGlobalVacatio.instancia;
  ModalRoute<dynamic>? _rota;
  Object? _ocultacaoMiniplayer;
  bool _sincronizacaoAgendada = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rota = ModalRoute.of(context);
    if (rota != _rota) {
      _rota?.animation?.removeListener(_agendarSincronizacao);
      _rota?.secondaryAnimation?.removeListener(_agendarSincronizacao);
      _rota = rota;
      _rota?.animation?.addListener(_agendarSincronizacao);
      _rota?.secondaryAnimation?.addListener(_agendarSincronizacao);
    }
    _agendarSincronizacao();
  }

  @override
  void didUpdateWidget(OcultarMiniplayerEnquantoRotaAtualEstudos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ativo != widget.ativo || oldWidget.player != widget.player) {
      _liberar();
      _agendarSincronizacao();
    }
  }

  void _agendarSincronizacao() {
    if (_sincronizacaoAgendada) return;
    _sincronizacaoAgendada = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sincronizacaoAgendada = false;
      if (mounted) _sincronizar();
    });
  }

  void _sincronizar() {
    final rota = _rota;
    final coberta = (rota?.secondaryAnimation?.value ?? 0) > .001;
    final deveOcultar =
        widget.ativo && (rota == null || (rota.isCurrent && !coberta));
    if (deveOcultar && _ocultacaoMiniplayer == null) {
      _ocultacaoMiniplayer = _player.ocultarMiniplayerGlobal();
    } else if (!deveOcultar) {
      _liberar();
    }
  }

  void _liberar() {
    final token = _ocultacaoMiniplayer;
    if (token == null) return;
    _ocultacaoMiniplayer = null;
    _player.mostrarMiniplayerGlobal(token);
  }

  @override
  void dispose() {
    _rota?.animation?.removeListener(_agendarSincronizacao);
    _rota?.secondaryAnimation?.removeListener(_agendarSincronizacao);
    _liberar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Abre a folha completa subindo de baixo. Fechar a folha, pelo voltar,
/// pelo arrasto ou tocando fora, não para o áudio: ele segue no
/// miniplayer, igual ao player global do Vacatio real.
Future<void> abrirFolhaPlayerGlobal(
  BuildContext context, {
  PlayerGlobalVacatio? player,
  EhFavoritaPlayer? ehFavorita,
  AlternarFavoritoPlayer? aoAlternarFavorito,
}) async {
  final tocador = player ?? PlayerGlobalVacatio.instancia;
  // Folha ja aberta nao empilha outra, e o miniplayer some
  // antes de a folha comecar a subir: registrar so no
  // initState deixava a capsula visivel atras da folha durante
  // a subida, erro de Wesley em 2026-12-23. O flutuante so
  // volta quando a folha fecha de verdade e este futuro
  // completa, nunca atras da folha aberta.
  if (tocador.folhaPlayerAberta) return;
  tocador.registrarFolhaPlayerAberta();
  precarregarTranscricaoPlayerEstudos();
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // Sem arrastar a folha, correcao de Wesley em
      // 2026-12-24 pelo Galaxy: o gesto de arrastar da folha
      // competia com a lista de dentro e a fila embaixo
      // travava, nao deixava subir. Fecha pelo Voltar do
      // painel ou tocando fora, a lista rola livre.
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .72),
      sheetAnimationStyle: estiloFolhaResponsivaEstudos(context),
      builder: (_) => FolhaPlayerGlobalVacatio(
        player: player,
        ehFavorita: ehFavorita,
        aoAlternarFavorito: aoAlternarFavorito,
      ),
    );
  } finally {
    tocador.registrarFolhaPlayerFechada();
  }
}

/// Folha completa do player: painel na cor da faixa, controles, fila e
/// tabela Cornell quando a faixa tiver pergunta e resposta.
class FolhaPlayerGlobalVacatio extends StatefulWidget {
  const FolhaPlayerGlobalVacatio({
    super.key,
    this.player,
    this.ehFavorita,
    this.aoAlternarFavorito,
  });

  final PlayerGlobalVacatio? player;
  final EhFavoritaPlayer? ehFavorita;
  final AlternarFavoritoPlayer? aoAlternarFavorito;

  @override
  State<FolhaPlayerGlobalVacatio> createState() =>
      _FolhaPlayerGlobalVacatioState();
}

class _FolhaPlayerGlobalVacatioState extends State<FolhaPlayerGlobalVacatio> {
  PlayerGlobalVacatio get _player =>
      widget.player ?? PlayerGlobalVacatio.instancia;

  /// Posicao em segundos para a transcricao acompanhar a voz.
  final _segundos = ValueNotifier<double>(0);

  // Rolagem propria da folha com controlador guardado: a
  // folha reconstrói a cada tick de posicao do player e sem
  // controlador a lista da fila perdia o gesto no Galaxy.
  final _rolagemFolha = ScrollController();

  // Chavinha da transcricao ao lado da velocidade, ordem de
  // Mason em 2026-12-23. Preguicoso, regra 432.
  bool? _transcricaoLigadaCache;
  bool get _transcricaoLigada => _transcricaoLigadaCache ?? false;
  set _transcricaoLigada(bool v) => _transcricaoLigadaCache = v;
  String? _transcricaoFaixaIdCache;

  /// Regra 702: faixa nova nasce com a chavinha no estado
  /// dela, ligada em Materias e Lei Seca, desligada nos
  /// outros players. Toque da pessoa vale ate trocar a faixa.
  void _sincronizarTranscricao(FaixaPlayerGlobal faixa) {
    if (_transcricaoFaixaIdCache == faixa.id) return;
    _transcricaoFaixaIdCache = faixa.id;
    _transcricaoLigadaCache = faixa.transcricaoLigadaInicial;
  }

  void _aoMoverPlayer() {
    _segundos.value = _player.posicao.inMilliseconds / 1000;
  }

  // Conteudo abaixo do painel guardado por faixa: o aviso de
  // posicao redesenha so o painel, transcricao acompanha pelo
  // _segundos e Cornell e fila nao remontam a cada tick.
  Widget? _conteudoFaixaCache;
  String? _conteudoFaixaChaveCache;

  Widget _conteudoAbaixoPainel(BuildContext context, FaixaPlayerGlobal faixa) {
    final chave =
        '${faixa.id}|${faixa.transcricao.length}|${faixa.cornell.length}|'
        '${faixa.estudo?.ideiaCentral.length}|${faixa.resumo?.length}|'
        '${_player.fila.length}|${_player.indiceAtual}|$_transcricaoLigada';
    final pronto = _conteudoFaixaCache;
    if (pronto != null && _conteudoFaixaChaveCache == chave) return pronto;
    final conteudo = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: SecaoTranscricaoPlayerEstudos(
            key: ValueKey('transcricao-${faixa.id}'),
            segundos: _segundos,
            cor: faixa.cor,
            frases: faixa.transcricao,
            tabelas: faixa.tabelasTranscricao,
            texto: faixa.transcricaoTexto,
            fonteTitulo: faixa.fonteTitulo,
            fonteTexto: faixa.fonteTexto,
            fonteDescricao: faixa.fonteDescricao,
            fonteEhArtigo: faixa.fonteEhArtigo,
            estudo: faixa.estudo,
            questaoVisual: faixa.questaoVisual,
            aoBuscarSegundos: (segundos) => _player.buscarPara(
              Duration(milliseconds: (segundos * 1000).round()),
            ),
            transcricaoLigada: _transcricaoLigada,
            aoMudarTranscricao: (v) =>
                setState(() => _transcricaoLigada = v),
          ),
        ),
        if (_player.fila.length > 1 && faixa.mostrarFila) _fila(faixa),
        if (faixa.cornell.isNotEmpty) _cornell(faixa),
        const SizedBox(height: 32),
      ],
    );
    _conteudoFaixaCache = conteudo;
    _conteudoFaixaChaveCache = chave;
    return conteudo;
  }

  @override
  void initState() {
    super.initState();
    // Registro unico da folha em abrirFolhaPlayerGlobal, regra
    // 586: registrar aqui e la duplicava a contagem e qualquer
    // caminho sem dispose pareado deixava o miniplayer sumido.
    _aoMoverPlayer();
    _player.addListener(_aoMoverPlayer);
  }

  @override
  void dispose() {
    _player.removeListener(_aoMoverPlayer);
    _rolagemFolha.dispose();
    _segundos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height * .96;
    return Container(
      key: const Key('folha-player-global'),
      height: altura,
      decoration: const BoxDecoration(
        color: Color(0xFF2E3036),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListenableBuilder(
        listenable: _player,
        builder: (context, _) {
          final faixa = _player.faixaAtual;
          if (faixa != null) _sincronizarTranscricao(faixa);
          if (faixa == null) {
            return const Center(
              child: Text(
                'Nenhuma faixa tocando',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          return ListView(
            key: const Key('folha-player-rolagem'),
            controller: _rolagemFolha,
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: EdgeInsets.zero,
            children: [
              _painel(context, faixa),
              _conteudoAbaixoPainel(context, faixa),
            ],
          );
        },
      ),
    );
  }

  Widget _painel(BuildContext context, FaixaPlayerGlobal faixa) {
    final favorita = widget.ehFavorita?.call(faixa) ?? false;
    final total = _player.duracao ?? Duration.zero;
    final posicao = _player.posicao > total && total > Duration.zero
        ? total
        : _player.posicao;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            faixa.cor,
            shadePlayerGlobal(faixa.cor, -.48),
            const Color(0xFF2A1220),
            const Color(0xFF141416),
          ],
          stops: const [0, .48, .78, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .28),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Voltar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.black.withValues(alpha: .35),
                  side: BorderSide(color: Colors.white.withValues(alpha: .3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              if (widget.aoAlternarFavorito != null)
                Material(
                  color: Colors.black.withValues(alpha: .35),
                  shape: CircleBorder(
                    side: BorderSide(color: Colors.white.withValues(alpha: .3)),
                  ),
                  child: IconButton(
                    tooltip: favorita
                        ? 'Remover dos favoritos'
                        : 'Adicionar aos favoritos',
                    onPressed: () async {
                      await widget.aoAlternarFavorito!(faixa);
                      if (mounted) setState(() {});
                    },
                    icon: Icon(
                      favorita ? Icons.favorite : Icons.favorite_border,
                      color: favorita ? const Color(0xFFF43F5E) : Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          if (!faixa.minimalista) ...[
            const SizedBox(height: 8),
            Icon(faixa.icone, color: const Color(0xFFFDE68A), size: 28),
          ],
          const SizedBox(height: 10),
          Text(
            faixa.titulo,
            style: TextStyle(
              color: Colors.white,
              fontSize: faixa.minimalista ? 21 : 25,
              fontWeight: faixa.minimalista ? FontWeight.w400 : FontWeight.w900,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            faixa.subtitulo,
            style: TextStyle(
              color: Colors.white.withValues(
                alpha: faixa.minimalista ? .65 : .85,
              ),
              fontSize: faixa.minimalista ? 13 : 15,
              fontWeight: FontWeight.w400,
            ),
          ),
          if (_player.erro != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: .25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _player.erro!,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: _player.tentarDeNovo,
                    child: const Text(
                      'Tentar de novo',
                      style: TextStyle(color: Color(0xFFFDE68A)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.white,
              inactiveTrackColor: Colors.white.withValues(alpha: .3),
              thumbColor: Colors.white,
              overlayColor: Colors.white.withValues(alpha: .15),
            ),
            child: Slider(
              value: total.inMilliseconds > 0
                  ? posicao.inMilliseconds.toDouble()
                  : 0,
              max: total.inMilliseconds > 0
                  ? total.inMilliseconds.toDouble()
                  : 1,
              onChanged: total > Duration.zero
                  ? (valor) => _player.buscarPara(
                      Duration(milliseconds: valor.round()),
                    )
                  : null,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatarTempoPlayer(posicao),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                formatarTempoPlayer(total),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .7),
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!faixa.minimalista)
                _botaoControle(
                  tooltip: 'Aleatório',
                  icone: Icons.shuffle,
                  ativo: _player.aleatorio,
                  onPressed: _player.alternarAleatorio,
                ),
              _botaoControle(
                tooltip: 'Faixa anterior',
                icone: Icons.skip_previous,
                onPressed: _player.anterior,
              ),
              _botaoPular(-10),
              const SizedBox(width: 6),
              Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 2,
                child: InkWell(
                  key: const Key('folha-play'),
                  customBorder: const CircleBorder(),
                  onTap: _player.alternarPlayPause,
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: _player.carregando
                        ? Padding(
                            padding: const EdgeInsets.all(18),
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: faixa.cor,
                            ),
                          )
                        : Icon(
                            _player.tocando ? Icons.pause : Icons.play_arrow,
                            color: faixa.cor,
                            size: 36,
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _botaoPular(10),
              _botaoControle(
                tooltip: 'Próxima faixa',
                icone: Icons.skip_next,
                onPressed: _player.temProxima ? _player.proxima : null,
              ),
              if (!faixa.minimalista)
                _botaoControle(
                  tooltip: switch (_player.repeticao) {
                    ModoRepeticaoPlayer.desligado => 'Repetir fila',
                    ModoRepeticaoPlayer.fila => 'Repetir faixa',
                    ModoRepeticaoPlayer.faixa => 'Desligar repetição',
                  },
                  icone: _player.repeticao == ModoRepeticaoPlayer.faixa
                      ? Icons.repeat_one
                      : Icons.repeat,
                  ativo: _player.repeticao != ModoRepeticaoPlayer.desligado,
                  onPressed: _player.alternarRepeticao,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed: _player.alternarVelocidade,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.black.withValues(alpha: .2),
                  side: BorderSide(color: Colors.white.withValues(alpha: .3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  minimumSize: const Size(68, 40),
                ),
                child: Text(
                  '${_player.velocidade.toStringAsFixed(2).replaceAll('.', ',').replaceFirst(RegExp(r'0$'), '')}x',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              // Chavinha encolhe em tela estreita: velocidade e
              // transcricao na mesma linha sem overflow.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: ChavinhaTranscricaoPlayerEstudos(
                    ligada: _transcricaoLigada,
                    cor: faixa.cor,
                    aoMudar: (v) => setState(() => _transcricaoLigada = v),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _botaoControle({
    required String tooltip,
    required IconData icone,
    required VoidCallback? onPressed,
    bool ativo = false,
  }) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      icon: Icon(
        icone,
        size: 24,
        color: onPressed == null
            ? Colors.white.withValues(alpha: .3)
            : ativo
            ? const Color(0xFFFDE68A)
            : Colors.white,
      ),
    );
  }

  Widget _botaoPular(int segundos) {
    return Material(
      color: Colors.black.withValues(alpha: .2),
      shape: CircleBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: .3)),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _player.pularSegundos(segundos),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                segundos < 0 ? Icons.replay : Icons.forward_10,
                color: Colors.white,
                size: 20,
              ),
              const Text(
                '10 s',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<int> _janelaFila() {
    final total = _player.fila.length;
    const janela = 21;
    if (total <= janela) return List.generate(total, (i) => i);
    final atual = _player.indiceAtual.clamp(0, total - 1);
    var inicio = atual - janela ~/ 2;
    if (inicio < 0) inicio = 0;
    if (inicio + janela > total) inicio = total - janela;
    return List.generate(janela, (i) => inicio + i);
  }

  Widget _fila(FaixaPlayerGlobal atual) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Fila',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          // Janela em volta da faixa atual: montar a fila
          // inteira embaixo, centenas de itens de uma vez,
          // pesava a abertura da folha, regra 484. Proxima e
          // anterior continuam alcancando a fila toda.
          for (final i in _janelaFila())
            _itemFila(i, _player.fila[i], _player.fila[i].id == atual.id),
        ],
      ),
    );
  }

  Widget _itemFila(int indice, FaixaPlayerGlobal faixa, bool atual) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: atual
            ? faixa.cor.withValues(alpha: .18)
            : Colors.white.withValues(alpha: .04),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _player.irParaIndice(indice),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                Icon(
                  atual && _player.tocando
                      ? Icons.graphic_eq
                      : Icons.play_arrow,
                  color: atual ? Colors.white : Colors.white54,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        faixa.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: atual ? FontWeight.w400 : FontWeight.w400,
                        ),
                      ),
                      Text(
                        faixa.subtitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .55),
                          fontSize: 12,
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
    );
  }

  Widget _cornell(FaixaPlayerGlobal faixa) {
    final rotulo = faixa.rotuloArtigo;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo == null
                ? 'Perguntas e respostas'
                : 'O ${rotulo.replaceAll('Art.', 'artigo')} em tabela',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'À esquerda ficam as perguntas e à direita as respostas '
            'curtas. Para revisar amanhã, cubra a coluna da direita e '
            'tente responder só olhando a pergunta.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: .6),
              fontSize: 15,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .1)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [faixa.cor, const Color(0xFF17142A)],
                      stops: const [0, .9],
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 38,
                        child: Text(
                          'PERGUNTA',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 62,
                        child: Text(
                          'RESPOSTA CURTA',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final par in faixa.cornell)
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withValues(alpha: .1),
                        ),
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 38,
                            child: Container(
                              color: Colors.white.withValues(alpha: .04),
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                par.pergunta,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 62,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                par.resposta,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .72),
                                  fontSize: 14,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (faixa.resumo != null)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFFBBF24),
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      faixa.resumo!,
                      style: const TextStyle(
                        color: Color(0xFF451A03),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w400,
                        height: 1.45,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Revisão rápida: leia só as perguntas, responda de cabeça e '
            'confira nas respostas. Onde travar, volte naquele pedaço da '
            'pílula.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: .55),
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
