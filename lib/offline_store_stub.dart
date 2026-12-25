// Web: sem pasta de documentos persistente neste build. O servico
// avisa que o download offline e so no aplicativo instalado, igual ao
// BibliotecaOffline real na web, em vez de fingir arquivo em memoria.
import 'offline_store_base.dart';

export 'offline_store_base.dart';

ArmazenamentoOffline criarArmazenamentoOffline() =>
    ArmazenamentoOfflineIndisponivel();
