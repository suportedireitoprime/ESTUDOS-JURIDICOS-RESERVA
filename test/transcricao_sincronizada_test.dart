import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/sumula_vinculante_14_audio.dart';
import 'package:estudos_juridicos_flutter/transcricao_sincronizada.dart';

void main() {
  test('transcricao SV14 cobre o audio inteiro, frase a frase', () {
    expect(transcricaoSv14Estudos.length, 59);
    expect(transcricaoSv14Estudos.first.inicio, 0);
    expect(
      transcricaoSv14Estudos.last.fim,
      closeTo(duracaoAudioaulaSv14Segundos, 0.2),
    );
    for (var i = 1; i < transcricaoSv14Estudos.length; i++) {
      // Tempos medidos na narracao: pausa real entre frases,
      // nunca sobreposicao nem buraco grande.
      final pausa =
          transcricaoSv14Estudos[i].inicio - transcricaoSv14Estudos[i - 1].fim;
      expect(pausa, greaterThanOrEqualTo(0));
      expect(pausa, lessThan(1.5));
    }
    expect(transcricaoSv14Estudos.map((f) => f.paragrafo).toSet().length, 10);
  });

  test('SV14 tem audio oficial no R2, play nunca abre mudo', () {
    expect(
      audioUrlAudioaulaSv14,
      contains('audioaulas/sumulas/sv-14-droll-barge.mp3'),
    );
    expect(audioUrlAudioaulaSv14, startsWith('https://'));
  });

  test('frase atual acompanha a posicao da narracao', () {
    expect(fraseAtualTranscricao(transcricaoSv14Estudos, 0.5), 0);
    expect(fraseAtualTranscricao(transcricaoSv14Estudos, 3), 1);
    expect(
      fraseAtualTranscricao(
        transcricaoSv14Estudos,
        duracaoAudioaulaSv14Segundos,
      ),
      58,
    );
  });

  test('frase atual em lista longa, pausa e antes da primeira', () {
    final frases = [
      for (var i = 0; i < 2000; i++)
        FraseTranscricaoEstudos(
          inicio: i * 3.0,
          fim: i * 3.0 + 2,
          texto: 'frase $i',
          paragrafo: i ~/ 10,
        ),
    ];
    expect(fraseAtualTranscricao(frases, -1), -1);
    expect(fraseAtualTranscricao(frases, 0), 0);
    // Pausa entre frases mantem a ultima falada.
    expect(fraseAtualTranscricao(frases, 2.5), 0);
    expect(fraseAtualTranscricao(frases, 3000), 1000);
    expect(fraseAtualTranscricao(frases, 99999), 1999);
    expect(fraseAtualTranscricao(const [], 10), -1);
  });

  testWidgets('tela mostra texto corrido em paragrafos, nao cenas', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaAudioaulaTranscricaoEstudos(
          titulo: 'Súmula Vinculante 14',
          subtitulo: 'Audioaula com transcrição, voz Droll Barge',
          frases: transcricaoSv14Estudos,
          tabelas: tabelasSv14Estudos,
          duracaoSegundos: duracaoAudioaulaSv14Segundos,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('transcricao-sincronizada')), findsOneWidget);
    expect(find.byKey(const Key('transcricao-texto-corrido')), findsOneWidget);
    expect(find.byKey(const Key('audioaula-transcricao-play')), findsOneWidget);
    expect(
      find.textContaining('A Ágora apresenta', findRichText: true),
      findsOneWidget,
    );
    // Sem palco de cenas, sem botoes de cena, sem contador.
    expect(find.byKey(const Key('transcricao-palco-cenas')), findsNothing);
    expect(find.byKey(const Key('transcricao-voltar-cena')), findsNothing);
    expect(find.textContaining('Cena 1 de'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('formato artigo: titulo, topicos, citacao e tabelas', () {
    int conta(FormatoFraseTranscricao f) =>
        transcricaoSv14Estudos.where((e) => e.formato == f).length;
    expect(conta(FormatoFraseTranscricao.titulo), 10);
    expect(conta(FormatoFraseTranscricao.topico), 3);
    expect(conta(FormatoFraseTranscricao.citacao), 1);
    expect(tabelasSv14Estudos.keys, containsAll(<int>[4, 6, 9]));
  });

  testWidgets('tocar na frase pula o audio para ela', (tester) async {
    final posicao = ValueNotifier<double>(0);
    addTearDown(posicao.dispose);
    FraseTranscricaoEstudos? pulouPara;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 560,
            child: TranscricaoSincronizadaEstudos(
              frases: transcricaoSv14Estudos,
              tabelas: tabelasSv14Estudos,
              segundos: posicao,
              aoTocarFrase: (frase) => pulouPara = frase,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Tocar no comeco do paragrafo, onde a primeira frase
    // mora: o centro do RichText cai em outra frase ou no
    // vazio entre linhas e o reconhecedor nao dispara.
    final inicioFrase = tester.getTopLeft(
        find.textContaining('A Ágora apresenta', findRichText: true));
    await tester.tapAt(inicioFrase + const Offset(24, 12));
    await tester.pump();
    expect(pulouPara, transcricaoSv14Estudos.first);
    expect(tester.takeException(), isNull);
  });

  testWidgets('destaque anda com a posicao', (tester) async {
    final posicao = ValueNotifier<double>(0);
    addTearDown(posicao.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TranscricaoSincronizadaEstudos(
            frases: transcricaoSv14Estudos,
            tabelas: tabelasSv14Estudos,
            segundos: posicao,
          ),
        ),
      ),
    );
    await tester.pump();
    posicao.value = 115; // frase da fronteira, cena dela
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull);
  });
}
