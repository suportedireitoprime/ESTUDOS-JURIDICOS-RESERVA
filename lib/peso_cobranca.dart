// Tag de peso de cobranca e ordenacao das listas de audio,
// ordem de Mason em 2026-12-23: toda lista do Aprenda em audio
// mostra o peso em tres niveis, alto, medio e baixo, e a pessoa
// ordena por Todos, Por peso ou Favoritos dela. Favorito fica
// salvo no aparelho, por funcao, sem depender de login.
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Jeito de ordenar uma lista de audio.
enum OrdenacaoListaAudio { todos, peso, favoritos }

/// Rotulo e cor de cada nivel de peso, 1 baixo, 2 medio, 3 alto.
(String, Color) rotuloCorPesoCobranca(int nivel) => switch (nivel) {
      3 => ('Peso alto', const Color(0xFFFF4D2E)),
      2 => ('Peso médio', const Color(0xFFF59E0B)),
      _ => ('Peso baixo', const Color(0xFF7DD3FC)),
    };

/// Tag do peso com tres chamas, acesas conforme o nivel.
class TagPesoCobranca extends StatelessWidget {
  const TagPesoCobranca({super.key, required this.nivel});
  final int nivel;

  @override
  Widget build(BuildContext context) {
    final (rotulo, cor) = rotuloCorPesoCobranca(nivel);
    return Container(
      key: Key('tag-peso-$nivel'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cor.withValues(alpha: .45)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 3; i++)
          Icon(
            Icons.local_fire_department,
            size: 11,
            color: i <= nivel ? cor : cor.withValues(alpha: .25),
          ),
        const SizedBox(width: 4),
        Text(
          rotulo,
          style: TextStyle(
            color: cor,
            fontSize: 10.5,
            fontWeight: FontWeight.w400,
          ),
        ),
      ]),
    );
  }
}

/// Barra Todos, Por peso e Favoritos, padrao das listas.
class BarraOrdenacaoPesoEstudos extends StatelessWidget {
  const BarraOrdenacaoPesoEstudos({
    super.key,
    required this.valor,
    required this.onChanged,
    required this.cor,
    required this.chavePrefixo,
  });
  final OrdenacaoListaAudio valor;
  final ValueChanged<OrdenacaoListaAudio> onChanged;
  final Color cor;
  final String chavePrefixo;

  @override
  Widget build(BuildContext context) {
    final opcoes = <(OrdenacaoListaAudio, IconData, String)>[
      (OrdenacaoListaAudio.todos, Icons.list_alt_outlined, 'Todos'),
      (
        OrdenacaoListaAudio.peso,
        Icons.local_fire_department_outlined,
        'Por peso'
      ),
      (OrdenacaoListaAudio.favoritos, Icons.bookmark_border, 'Favoritos'),
    ];
    return Row(
      key: Key('$chavePrefixo-ordenacao-peso'),
      children: [
        for (final (opcao, icone, rotulo) in opcoes) ...[
          Expanded(
            child: Material(
              color: valor == opcao
                  ? cor.withValues(alpha: .20)
                  : const Color(0xFF2E3036),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                key: Key('$chavePrefixo-ordenar-${opcao.name}'),
                borderRadius: BorderRadius.circular(999),
                onTap: () => onChanged(opcao),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: valor == opcao
                          ? cor
                          : Colors.white.withValues(alpha: .10),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icone,
                          size: 16,
                          color: valor == opcao ? cor : Colors.white70),
                      const SizedBox(width: 5),
                      Text(
                        rotulo,
                        style: TextStyle(
                          color: valor == opcao ? Colors.white : Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (opcao != OrdenacaoListaAudio.favoritos)
            const SizedBox(width: 8),
        ],
      ],
    );
  }
}

/// Botao de favoritar da linha, marcador cheio quando favorito.
class BotaoFavoritoAudioEstudos extends StatelessWidget {
  const BotaoFavoritoAudioEstudos({
    super.key,
    required this.favorito,
    required this.onTap,
    required this.cor,
  });
  final bool favorito;
  final VoidCallback onTap;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: favorito ? 'Tirar dos favoritos' : 'Favoritar',
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: Icon(
        favorito ? Icons.bookmark : Icons.bookmark_border,
        color: favorito ? cor : const Color(0xFF9E9E9E),
        size: 22,
      ),
      onPressed: onTap,
    );
  }
}

/// Favoritos salvos no aparelho, separados por funcao.
class FavoritosAudioEstudos {
  static String _chave(String escopo) => 'favoritos_audio_$escopo';

  static Future<Set<String>> carregar(String escopo) async {
    // Falha de leitura nunca trava folha nem tela: reserva
    // vazia e a conta completa depois.
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(_chave(escopo)) ?? const []).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// Liga ou desliga e devolve o conjunto novo.
  static Future<Set<String>> alternar(
    String escopo,
    String id,
    Set<String> atuais,
  ) async {
    final novo = {...atuais};
    if (!novo.remove(id)) novo.add(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_chave(escopo), novo.toList());
    return novo;
  }
}
