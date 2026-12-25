import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:estudos_juridicos_flutter/google_lugares.dart';

void main() {
  test('20 categorias da primeira versao, sem repetir', () {
    expect(categoriasLocaisJuridicos, hasLength(20));
    expect(
        categoriasLocaisJuridicos.map((c) => c.rotulo).toSet(), hasLength(20));
    expect(estadosBrasil, hasLength(27));
    expect(numerosEmergenciaLocais.map((e) => e.$1),
        containsAll(['190', '193', '180', '100', '181']));
  });

  test('mascara enxuta Pro, sem campo Enterprise caro', () {
    expect(placesFieldMaskLocais, contains('places.photos'));
    expect(placesFieldMaskLocais, contains('places.formattedAddress'));
    for (final caro in [
      'rating',
      'regularOpeningHours',
      'currentOpeningHours',
      'nationalPhoneNumber',
      'websiteUri',
      'reviews',
    ]) {
      expect(placesFieldMaskLocais, isNot(contains(caro)));
    }
  });

  test('trava de gasto por aparelho', () {
    expect(travaGastoLocaisPermitido(0, limiteBuscasLocaisDia), isTrue);
    expect(travaGastoLocaisPermitido(limiteBuscasLocaisDia - 1,
        limiteBuscasLocaisDia), isTrue);
    expect(travaGastoLocaisPermitido(limiteBuscasLocaisDia,
        limiteBuscasLocaisDia), isFalse);
    expect(limiteFotosLocaisDia, greaterThan(0));
  });

  test('resposta Places vira lugar com foto, cidade, estado e ordem', () {
    final lugares = lugaresJuridicosDeRespostaPlaces({
      'places': [
        {
          'id': 'longe',
          'displayName': {'text': 'Delegacia Longe'},
          'formattedAddress': 'Rua B, 2, Campinas, SP',
          'location': {'latitude': -22.9, 'longitude': -47.06},
          'addressComponents': [
            {
              'longText': 'Campinas',
              'shortText': 'Campinas',
              'types': ['administrative_area_level_2']
            },
            {
              'longText': 'São Paulo',
              'shortText': 'SP',
              'types': ['administrative_area_level_1']
            },
          ],
          'photos': [
            {
              'name': 'places/longe/photos/abc',
              'authorAttributions': [
                {'displayName': 'Maria'}
              ],
            }
          ],
        },
        {
          'id': 'perto',
          'displayName': {'text': 'Delegacia Perto'},
          'formattedAddress': 'Rua A, 1, São Paulo, SP',
          'location': {'latitude': -23.55, 'longitude': -46.63},
        },
      ],
    }, -23.55, -46.63);
    expect(lugares.map((l) => l.id), ['perto', 'longe']);
    expect(lugares.last.cidade, 'Campinas');
    expect(lugares.last.estado, 'SP');
    expect(lugares.last.fotoAutor, 'Maria');
    expect(urlFotoLugarJuridico(lugares.last.fotoNome, 'CHAVE'),
        contains('/media?maxWidthPx=800'));
    expect(urlRotaLugarJuridico(lugares.last).query,
        contains('destination_place_id=longe'));
  });

  test('rua cidade estado da pessoa do Geocoding', () {
    final endereco = enderecoDaPessoaDeResposta({
      'results': [
        {
          'address_components': [
            {
              'long_name': 'Avenida Paulista',
              'short_name': 'Av. Paulista',
              'types': ['route']
            },
            {
              'long_name': '1000',
              'short_name': '1000',
              'types': ['street_number']
            },
            {
              'long_name': 'Bela Vista',
              'short_name': 'Bela Vista',
              'types': ['sublocality_level_1']
            },
            {
              'long_name': 'São Paulo',
              'short_name': 'São Paulo',
              'types': ['administrative_area_level_2']
            },
            {
              'long_name': 'São Paulo',
              'short_name': 'SP',
              'types': ['administrative_area_level_1']
            },
          ],
        },
      ],
    });
    expect(endereco.rua, 'Avenida Paulista, 1000, Bela Vista');
    expect(endereco.cidade, 'São Paulo');
    expect(endereco.estado, 'SP');
  });

  test('fonte usa Places novo, GPS autorizado e nada de Places antigo', () {
    final fonte = File('lib/google_lugares.dart').readAsStringSync();
    expect(fonte, contains('places:searchText'));
    expect(fonte, contains('X-Goog-FieldMask'));
    expect(fonte, contains('requestPermission'));
    expect(fonte, contains('openAppSettings'));
    expect(fonte, isNot(contains('nearbysearch')));
    expect(fonte, isNot(contains('place/photo')));
  });

  test('regra 524 portao GPS, juridico primeiro e filtro por grupo', () {
    expect(portaoLocaisLiberado(temGps: false, manualConfirmado: false),
        isFalse);
    expect(
        portaoLocaisLiberado(temGps: true, manualConfirmado: false), isTrue);
    expect(portaoLocaisLiberado(temGps: false, manualConfirmado: true),
        isTrue);
    expect(gruposLocaisJuridicos, hasLength(5));
    expect(classificarLugarJuridico('Fórum de Justiça da Comarca').grupo,
        'Justiça');
    expect(classificarLugarJuridico('Defensoria Pública do Estado').grupo,
        'Ajuda gratuita');
    expect(classificarLugarJuridico('Delegacia da Mulher').categoria,
        'Delegacia da mulher');
    expect(classificarLugarJuridico('Biblioteca Pública Municipal').grupo,
        'Estudo');
    LugarJuridico lugar(String id, double distancia, String grupo) =>
        LugarJuridico(
          id: id,
          nome: id,
          endereco: '',
          latitude: 0,
          longitude: 0,
          distanciaMetros: distancia,
          grupo: grupo,
        );
    final misturados = [
      lugar('forum', 900, 'Justiça'),
      lugar('delegacia', 300, 'Emergência e polícia'),
      lugar('biblioteca', 600, 'Estudo'),
    ];
    final ordenados = ordenarLugaresJuridicosPorDistancia(misturados);
    expect(ordenados.map((l) => l.id), ['delegacia', 'biblioteca', 'forum']);
    expect(filtrarLugaresJuridicosPorGrupo(ordenados, 'Todos'), hasLength(3));
    expect(
        filtrarLugaresJuridicosPorGrupo(ordenados, 'Justiça')
            .map((l) => l.id),
        ['forum']);
    final fonte = File('lib/google_lugares.dart').readAsStringSync();
    expect(fonte, contains('Ligue o GPS para ver o jurídico perto de você'));
    expect(fonte, contains('Jurídico perto de você'));
    expect(fonte, contains('Ver por categoria'));
    expect(fonte, contains('Atualizar localização'));
    expect(fonte, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });
}
