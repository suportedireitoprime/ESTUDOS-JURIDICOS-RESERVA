// Armazenamento offline em disco, Android, iOS e desktop.
// Raiz: pasta de suporte do aplicativo, subpasta vacatio-offline,
// que o sistema nao limpa como cache. Teste injeta uma pasta temporaria.
import 'registro_erros.dart';
import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'offline_store_base.dart';

export 'offline_store_base.dart';

class ArmazenamentoOfflineDisco extends ArmazenamentoOffline {
  ArmazenamentoOfflineDisco({Directory? raiz}) : _raizInjetada = raiz;

  final Directory? _raizInjetada;
  Directory? _raiz;

  Future<Directory> _pastaRaiz() async {
    if (_raiz != null) return _raiz!;
    final base = _raizInjetada ??
        Directory(
            '${(await getApplicationSupportDirectory()).path}/vacatio-offline');
    await base.create(recursive: true);
    return _raiz = base;
  }

  static int _sequenciaParcial = 0;

  /// Caminho relativo sempre interno, sem escapar da raiz, com barra
  /// comum mesmo quando quem chamou usou barra invertida do Windows.
  static String _limparCaminho(String caminhoRelativo) => caminhoRelativo
      .replaceAll('\\', '/')
      .split('/')
      .where((parte) =>
          parte.isNotEmpty && parte != '.' && parte != '..' &&
          !parte.endsWith(':'))
      .join('/');

  Future<File> _arquivo(String caminhoRelativo) async {
    final raiz = await _pastaRaiz();
    return File('${raiz.path}/${_limparCaminho(caminhoRelativo)}');
  }

  @override
  Future<bool> get suportado async => true;

  @override
  Future<int> gravarStream(
    String caminhoRelativo,
    Stream<List<int>> dados, {
    void Function(int carregados)? onProgresso,
  }) async {
    final destino = await _arquivo(caminhoRelativo);
    await destino.parent.create(recursive: true);
    // Parcial unico por gravacao: dois downloads do mesmo destino ao
    // mesmo tempo nao escrevem no mesmo .part e nao se corrompem.
    final parcial = File('${destino.path}.'
        '${DateTime.now().microsecondsSinceEpoch}-${_sequenciaParcial++}.part');
    var carregados = 0;
    final saida = parcial.openWrite();
    try {
      await for (final pedaco in dados) {
        carregados += pedaco.length;
        saida.add(pedaco);
        onProgresso?.call(carregados);
      }
      await saida.flush();
      await saida.close();
    } catch (_) {
      try {
        await saida.close();
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_store_io'); }
      try {
        await parcial.delete();
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_store_io'); }
      rethrow;
    }
    if (await destino.exists()) await destino.delete();
    await parcial.rename(destino.path);
    return carregados;
  }

  @override
  Future<void> gravarBytes(String caminhoRelativo, List<int> bytes) async {
    await gravarStream(caminhoRelativo, Stream.value(bytes));
  }

  @override
  Future<List<int>?> lerBytes(String caminhoRelativo) async {
    final arquivo = await _arquivo(caminhoRelativo);
    if (!await arquivo.exists()) return null;
    return arquivo.readAsBytes();
  }

  @override
  Future<bool> existe(String caminhoRelativo) async =>
      (await _arquivo(caminhoRelativo)).exists();

  @override
  Future<int?> tamanho(String caminhoRelativo) async {
    final arquivo = await _arquivo(caminhoRelativo);
    if (!await arquivo.exists()) return null;
    return arquivo.length();
  }

  @override
  Future<String?> caminhoAbsoluto(String caminhoRelativo) async {
    final arquivo = await _arquivo(caminhoRelativo);
    return await arquivo.exists() ? arquivo.path : null;
  }

  @override
  Future<void> apagar(String caminhoRelativo) async {
    final arquivo = await _arquivo(caminhoRelativo);
    try {
      if (await arquivo.exists()) await arquivo.delete();
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_store_io'); }
    // Parciais orfaos deste destino, de download interrompido.
    try {
      final nome = arquivo.uri.pathSegments.last;
      await for (final entidade in arquivo.parent.list(followLinks: false)) {
        if (entidade is File &&
            entidade.uri.pathSegments.last.startsWith('$nome.') &&
            entidade.path.endsWith('.part')) {
          try {
            await entidade.delete();
          } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_store_io'); }
        }
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_store_io'); }
  }

  @override
  Future<void> apagarPasta(String caminhoRelativo) async {
    // Pasta vazia e a raiz offline inteira: nunca apagar por engano
    // de quem chamou sem nome de pasta.
    if (_limparCaminho(caminhoRelativo).isEmpty) return;
    final arquivo = await _arquivo(caminhoRelativo);
    final pasta = Directory(arquivo.path);
    try {
      if (await pasta.exists()) await pasta.delete(recursive: true);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_store_io'); }
  }

  @override
  Future<List<ArquivoOffline>> listar(String pastaRelativa) async {
    final raiz = await _pastaRaiz();
    final limpa = _limparCaminho(pastaRelativa);
    final pasta =
        limpa.isEmpty ? raiz : Directory('${raiz.path}/$limpa');
    if (!await pasta.exists()) return const [];
    final arquivos = <ArquivoOffline>[];
    await for (final entidade
        in pasta.list(recursive: true, followLinks: false)) {
      if (entidade is File && !entidade.path.endsWith('.part')) {
        // Barra comum sempre: no Windows o caminho vem com barra
        // invertida e quem confere '/content.json' falharia.
        final relativo = entidade.path
            .substring(raiz.path.length + 1)
            .replaceAll('\\', '/');
        arquivos.add(ArquivoOffline(
          caminhoRelativo: relativo,
          bytes: await entidade.length(),
        ));
      }
    }
    arquivos.sort((a, b) => a.caminhoRelativo.compareTo(b.caminhoRelativo));
    return arquivos;
  }
}

ArmazenamentoOffline criarArmazenamentoOffline() => ArmazenamentoOfflineDisco();
