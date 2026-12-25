// Armazenamento de arquivos do Modo Offline.
//
// No aplicativo instalado os arquivos ficam em disco, na pasta de
// suporte do aplicativo, subpasta vacatio-offline. Na web nao ha pasta
// de documentos persistente neste build, entao gravar lanca
// OfflineIndisponivelException em vez de fingir download em memoria,
// igual ao BibliotecaOffline real, que so baixa no app instalado.
import 'dart:async';

class OfflineIndisponivelException implements Exception {
  const OfflineIndisponivelException(
      [this.mensagem = 'Download offline disponível apenas no app']);
  final String mensagem;
  @override
  String toString() => mensagem;
}

class ArquivoOffline {
  const ArquivoOffline({required this.caminhoRelativo, required this.bytes});
  final String caminhoRelativo;
  final int bytes;
}

/// Arquivos offline por caminho relativo, por exemplo
/// `audios/<hash>.mp3`, `biblioteca-pdfs/<hash>.pdf`,
/// `biblioteca-capas/<hash>.webp` e `leitura-nativa/<livro>/content.json`.
abstract class ArmazenamentoOffline {
  /// Verdadeiro quando da para gravar arquivo persistente neste aparelho.
  Future<bool> get suportado;

  /// Grava o fluxo inteiro e devolve os bytes gravados. A gravacao e
  /// atomica onde ha disco: primeiro um arquivo .part, depois renomeia.
  /// Se o fluxo falhar no meio, nada fica no caminho final.
  Future<int> gravarStream(
    String caminhoRelativo,
    Stream<List<int>> dados, {
    void Function(int carregados)? onProgresso,
  });

  Future<void> gravarBytes(String caminhoRelativo, List<int> bytes);

  Future<List<int>?> lerBytes(String caminhoRelativo);

  Future<bool> existe(String caminhoRelativo);

  /// Tamanho real em disco, null quando o arquivo nao existe.
  Future<int?> tamanho(String caminhoRelativo);

  /// Caminho absoluto para player e leitor de PDF, null sem arquivo.
  Future<String?> caminhoAbsoluto(String caminhoRelativo);

  Future<void> apagar(String caminhoRelativo);

  /// Apaga a pasta inteira e tudo dentro dela.
  Future<void> apagarPasta(String caminhoRelativo);

  /// Arquivos dentro da pasta, recursivo, com tamanho real.
  Future<List<ArquivoOffline>> listar(String pastaRelativa);

  Future<int> tamanhoPasta(String pastaRelativa) async {
    final arquivos = await listar(pastaRelativa);
    return arquivos.fold<int>(0, (soma, a) => soma + a.bytes);
  }
}

/// Sem disco persistente: nada existe, nada grava.
class ArmazenamentoOfflineIndisponivel extends ArmazenamentoOffline {
  @override
  Future<bool> get suportado async => false;

  @override
  Future<int> gravarStream(
    String caminhoRelativo,
    Stream<List<int>> dados, {
    void Function(int carregados)? onProgresso,
  }) =>
      throw const OfflineIndisponivelException();

  @override
  Future<void> gravarBytes(String caminhoRelativo, List<int> bytes) =>
      throw const OfflineIndisponivelException();

  @override
  Future<List<int>?> lerBytes(String caminhoRelativo) async => null;

  @override
  Future<bool> existe(String caminhoRelativo) async => false;

  @override
  Future<int?> tamanho(String caminhoRelativo) async => null;

  @override
  Future<String?> caminhoAbsoluto(String caminhoRelativo) async => null;

  @override
  Future<void> apagar(String caminhoRelativo) async {}

  @override
  Future<void> apagarPasta(String caminhoRelativo) async {}

  @override
  Future<List<ArquivoOffline>> listar(String pastaRelativa) async => const [];
}
