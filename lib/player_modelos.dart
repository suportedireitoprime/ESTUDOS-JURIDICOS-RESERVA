import 'package:material_ui/material_ui.dart';

// Modelo leve do estudo do player usado na abertura, separado
// de player_transcricao.dart na leva deferred de 2026-12-23.

/// Termo da sumula explicado para a pessoa, aba Termos do
/// player, ordem de Mason em 2026-12-23.
class TermoEstudoPlayerEstudos {
  const TermoEstudoPlayerEstudos({required this.termo, required this.explicacao});
  final String termo;
  final String explicacao;
}

/// Estudo da audioaula abaixo do player: ideia central, resumo
/// Cornell, formula de fechamento e termos, derivado do roteiro
/// ja narrado e gravado no banco. Ordem de Mason em 2026-12-23.
class EstudoAudioPlayerEstudos {
  const EstudoAudioPlayerEstudos({
    this.ideiaTitulo = '',
    this.ideiaCentral = '',
    this.ideiaComplemento = '',
    this.cornellPerguntas = const [],
    this.cornellAnotacoes = const [],
    this.cornellSintese = '',
    this.formulaFrase = '',
    this.formulaExplicacao = '',
    this.formulaPassos = const [],
    this.termos = const [],
    this.exemploTitulo = '',
    this.exemploTexto = '',
  });
  final String ideiaTitulo;
  final String ideiaCentral;
  final String ideiaComplemento;
  final List<String> cornellPerguntas;
  final List<String> cornellAnotacoes;
  final String cornellSintese;
  final String formulaFrase;
  final String formulaExplicacao;
  final List<String> formulaPassos;
  final List<TermoEstudoPlayerEstudos> termos;

  /// Exemplo pratico do artigo, o mesmo do Vade Mecum, ordem
  /// de Mason em 2026-12-23 na Lei Seca CP 1 a 5. Vazio nas
  /// sumulas, que seguem com seis abas.
  final String exemploTitulo;
  final String exemploTexto;

  bool get vazio =>
      ideiaCentral.trim().isEmpty &&
      cornellPerguntas.isEmpty &&
      formulaFrase.trim().isEmpty &&
      termos.isEmpty;
}

/// Chavinha da transcricao na mesma linha da velocidade,
/// lado direito, ordem de Mason em 2026-12-23: transcricao
/// nao aparece no menu de alternancia, ligar mostra so a
/// transcricao embaixo, desligar volta para as abas.
/// Estado claro, ligado na cor da funcao, desligado apagado.
class ChavinhaTranscricaoPlayerEstudos extends StatelessWidget {
  const ChavinhaTranscricaoPlayerEstudos({
    super.key,
    required this.ligada,
    required this.cor,
    required this.aoMudar,
  });
  final bool ligada;
  final Color cor;
  final ValueChanged<bool> aoMudar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ligada
          ? cor.withValues(alpha: .92)
          : Colors.black.withValues(alpha: .28),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: const Key('player-chavinha-transcricao'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => aoMudar(!ligada),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: ligada
                  ? Colors.white.withValues(alpha: .55)
                  : Colors.white.withValues(alpha: .3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.subtitles_outlined,
                size: 18,
                color: ligada ? Colors.white : Colors.white70,
              ),
              const SizedBox(width: 7),
              Text(
                'Transcrição',
                style: TextStyle(
                  color: ligada ? Colors.white : Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(width: 4),
              Switch(
                key: const Key('player-chavinha-transcricao-switch'),
                value: ligada,
                activeThumbColor: Colors.white,
                activeTrackColor: Colors.black.withValues(alpha: .35),
                inactiveThumbColor: Colors.white70,
                inactiveTrackColor: Colors.white.withValues(alpha: .18),
                onChanged: aoMudar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
