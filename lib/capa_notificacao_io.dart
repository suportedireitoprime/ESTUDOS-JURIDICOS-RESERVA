import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'registro_erros.dart';

final _cacheCapasNotificacao = <String, Future<Uri?>>{};

/// Copia a capa embutida para um arquivo do aparelho e devolve o
/// endereco dele. A notificacao de midia do Android e a tela de
/// bloqueio do iOS leem capa de URL remota ou de arquivo, nunca de
/// asset do pacote, entao sem esta copia a faixa de capa local
/// nasceria sem imagem fora do aplicativo. Uma copia por asset,
/// reaproveitada nas proximas faixas.
Future<Uri?> arquivoDeCapaNotificacao(String asset) {
  return _cacheCapasNotificacao.putIfAbsent(asset, () async {
    try {
      final dados = await rootBundle.load(asset);
      final pasta = await getTemporaryDirectory();
      final destino = Directory('${pasta.path}/capas-notificacao');
      await destino.create(recursive: true);
      // Nome com o caminho inteiro resumido: so o nome do
      // arquivo colidia entre pastas diferentes com capa de
      // mesmo nome, e a notificacao mostrava a capa errada.
      var resumo = 0x811c9dc5;
      for (final unidade in asset.codeUnits) {
        resumo = ((resumo ^ unidade) * 0x01000193) & 0xFFFFFFFF;
      }
      final nome =
          '${resumo.toRadixString(16)}-${asset.split('/').last}';
      final arquivo = File('${destino.path}/$nome');
      if (!await arquivo.exists() ||
          await arquivo.length() != dados.lengthInBytes) {
        await arquivo.writeAsBytes(
          dados.buffer.asUint8List(dados.offsetInBytes, dados.lengthInBytes),
          flush: true,
        );
      }
      return arquivo.uri;
    } catch (erro, stack) {
      // Falha nao fica em cache para sempre: proxima faixa
      // com a mesma capa tenta de novo.
      _cacheCapasNotificacao.remove(asset);
      registrarErroEstudos(erro, stack, 'capa-notificacao');
      return null;
    }
  });
}
