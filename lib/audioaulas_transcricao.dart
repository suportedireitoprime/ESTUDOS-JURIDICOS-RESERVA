// Transcricao das audioaulas de Materias, regra 702, ordem de
// Wesley em 2026-12-31: frases sincronizadas no padrao da Lei
// Seca, produzidas fora e gravadas na tabela
// audioaulas_materias_transcricoes do Supabase estudos-db.
// Leitura so para logado. Tabela ainda sem a aula, sem sessao
// ou sem rede devolve nulo honesto e o play segue sem travar.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'registro_erros.dart' show registrarErroEstudos;
import 'transcricao_modelos.dart'
    show FormatoFraseTranscricao, FraseTranscricaoEstudos;

/// Transcricao pronta de uma aula de Materias: frases com
/// tempo para o grifo acompanhar a voz e texto corrido de
/// reserva, igual ao desenho da Lei Seca.
class TranscricaoAudioaulaMaterias {
  const TranscricaoAudioaulaMaterias({required this.frases, this.texto});
  final List<FraseTranscricaoEstudos> frases;
  final String? texto;
}

/// Le o jsonb de frases no formato gravado pela producao:
/// objeto com a chave frases, cada frase com paragrafo,
/// inicio, fim e texto. Lista direta tambem entra, sem
/// inventar tempo onde nao houver numero.
List<FraseTranscricaoEstudos> frasesTranscricaoMaterias(Object? bruto) {
  final lista = bruto is Map ? bruto['frases'] : bruto;
  if (lista is! List) return const [];
  final frases = <FraseTranscricaoEstudos>[];
  for (final item in lista.whereType<Map>()) {
    final f = Map<String, dynamic>.from(item);
    final texto = '${f['texto'] ?? ''}'.trim();
    if (texto.isEmpty) continue;
    frases.add(
      FraseTranscricaoEstudos(
        paragrafo: (f['paragrafo'] as num?)?.toInt() ?? 0,
        inicio: (f['inicio'] as num?)?.toDouble() ?? 0,
        fim: (f['fim'] as num?)?.toDouble() ?? 0,
        texto: texto,
        formato: switch ('${f['formato'] ?? ''}') {
          'titulo' => FormatoFraseTranscricao.titulo,
          'topico' => FormatoFraseTranscricao.topico,
          'citacao' => FormatoFraseTranscricao.citacao,
          'destaque' => FormatoFraseTranscricao.destaque,
          _ => FormatoFraseTranscricao.paragrafo,
        },
      ),
    );
  }
  frases.sort((a, b) => a.inicio.compareTo(b.inicio));
  return frases;
}

/// Linha da tabela vira transcricao pronta, nula quando a
/// linha nao traz frase nem texto.
TranscricaoAudioaulaMaterias? transcricaoMateriasDeLinha(
  Map<String, dynamic>? linha,
) {
  if (linha == null) return null;
  final frases = frasesTranscricaoMaterias(linha['frases']);
  final texto = '${linha['texto'] ?? ''}'.trim();
  if (frases.isEmpty && texto.isEmpty) return null;
  return TranscricaoAudioaulaMaterias(
    frases: frases,
    texto: texto.isEmpty ? null : texto,
  );
}

final _cacheTranscricaoMaterias = <int, TranscricaoAudioaulaMaterias?>{};

/// Busca a transcricao da aula por aula_id, em paralelo com o
/// play, nunca no caminho do toque. Erro de tabela ainda nao
/// criada, sem sessao ou sem rede vira sem transcricao ainda,
/// sem quebrar o audio, regra 702.
Future<TranscricaoAudioaulaMaterias?> buscarTranscricaoAudioaulaMaterias(
  int aulaId,
) async {
  if (aulaId <= 0) return null;
  if (_cacheTranscricaoMaterias.containsKey(aulaId)) {
    return _cacheTranscricaoMaterias[aulaId];
  }
  SupabaseClient? cliente;
  try {
    cliente = Supabase.instance.client;
  } catch (_) {
    return null;
  }
  if (cliente.auth.currentUser == null) return null;
  try {
    final linha = await cliente
        .from('audioaulas_materias_transcricoes')
        .select('frases,texto')
        .eq('aula_id', aulaId)
        .limit(1)
        .maybeSingle()
        .timeout(const Duration(seconds: 12));
    final pronta = transcricaoMateriasDeLinha(
      linha == null ? null : Map<String, dynamic>.from(linha),
    );
    _cacheTranscricaoMaterias[aulaId] = pronta;
    return pronta;
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'audioaulas-materias-transcricao');
    return null;
  }
}
