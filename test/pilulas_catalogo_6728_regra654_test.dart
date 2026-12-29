import 'package:estudos_juridicos_flutter/pilulas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('regra 663, catalogo completo das pilulas contado no banco', () {
    test('reserva conferida soma 20451 em 43 areas', () {
      expect(totalPilulasReservaCatalogo, 20451);
      expect(totalPilulasReservaPorArea.length, 43);
      expect(
        totalPilulasReservaPorArea.values.fold<int>(0, (a, b) => a + b),
        20451,
      );
      expect(totalPilulasReservaPorArea['civil'], 2592);
      expect(totalPilulasReservaPorArea['processo-penal'], 853);
    });

    test('artigo com letra mantem identificador e rotulo', () {
      final pilula = pilulaDisponivelDeLinhaCatalogo({
        'area_id': 'processo-penal',
        'artigo': '3-A',
        'numero': 3,
        'titulo': 'Estrutura acusatória do processo penal',
        'resumo': 'Resumo.',
        'cornell': [
          {'pergunta': 'Qual?', 'resposta': 'Acusatória.'},
        ],
        'duracao_segundos': 144.22,
        'audio_url':
            'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/'
            'pilulas/codigo-processo-penal/artigo-3-A.mp3',
      });
      expect(pilula.idArtigo, '3-A');
      expect(pilula.artigo, 'Art. 3-A');
      expect(pilula.duracao, '2 min 24 s');
      expect(pilula.audioUrl, endsWith('/artigo-3-A.mp3'));
      expect(pilula.cornell.single.pergunta, 'Qual?');
    });

    test('normalizacao de artigo aceita ordinal, espaco e milhar', () {
      expect(normalizarArtigoPilulas('1º'), '1');
      expect(normalizarArtigoPilulas('121 A'), '121-A');
      expect(normalizarArtigoPilulas('121a'), '121-A');
      expect(normalizarArtigoPilulas('1.000'), '1000');
    });

    test('catalogo registrado resolve letra sem confundir numero', () {
      registrarCatalogoPilulasCarregado('penal-teste-652', const [
        PilulaDisponivel(
          areaId: 'penal-teste-652',
          numero: 121,
          titulo: 'Homicídio',
          duracao: '2 min 00 s',
          audioUrl: 'https://exemplo/artigo-121.mp3',
          cornell: [],
          resumo: '',
        ),
        PilulaDisponivel(
          areaId: 'penal-teste-652',
          numero: 121,
          artigoId: '121-A',
          titulo: 'Feminicídio',
          duracao: '2 min 00 s',
          audioUrl: 'https://exemplo/artigo-121-a.mp3',
          cornell: [],
          resumo: '',
        ),
      ]);
      expect(
        pilulaDisponivelArtigoDe('penal-teste-652', '121')?.titulo,
        'Homicídio',
      );
      expect(
        pilulaDisponivelArtigoDe('penal-teste-652', '121 A')?.titulo,
        'Feminicídio',
      );
      expect(pilulasDaArea('penal-teste-652').length, 2);
    });

    test('Codigo Penal tem titulo das disposicoes finais 360 a 361', () {
      final penal = areasPilulas.firstWhere((a) => a.id == 'penal');
      expect(penal.titulos.last.inicio, 360);
      expect(penal.titulos.last.fim, 361);
    });
  });
}
