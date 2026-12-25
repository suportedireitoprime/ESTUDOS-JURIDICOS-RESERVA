// Locais Juridicos perto da pessoa, decisao de Mason em 2026-12-21:
// Google Places mesmo, com foto, endereco e rota, nas 20 categorias
// da primeira versao. Places API (New) Text Search Pro, mascara de
// campos enxuta, busca so no toque, cache de sessao, teto diario por
// aparelho para busca, foto e endereco do GPS, foto automatica so
// nos 3 mais perto e o resto no toque. Rota pelo link gratuito do
// Google Maps. Sem chave ou sem cota, abre a busca no Maps, sem
// inventar resultado. GPS so com autorizacao da pessoa, mostrando
// rua, cidade e estado dela, e busca manual por cidade e estado
// para os 27 estados quando ela nao quiser ou nao puder usar o GPS.
import 'dart:async';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'google_servicos.dart';

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0xFF444852);
const _muted = Color(0xFF9E9E9E);
const _vermelho = Color(0xFFE61942);

/// Mascara enxuta do Text Search Pro: nome, endereco, coordenadas,
/// cidade e estado, link do Maps e referencia de foto. Nada de campo
/// Enterprise, como telefone, horario e nota, que sobe o preco.
const placesFieldMaskLocais =
    'places.id,places.displayName,places.formattedAddress,'
    'places.addressComponents,places.location,places.googleMapsUri,'
    'places.photos,places.businessStatus';

/// Tetos diarios por aparelho, trava de gasto no cliente. A trava
/// global de verdade e a cota no Google Cloud, configurada uma vez.
const limiteBuscasLocaisDia = 20;
const limiteFotosLocaisDia = 30;
const limiteEnderecoGpsDia = 10;

bool travaGastoLocaisPermitido(int usadoHoje, int limite) =>
    usadoHoje < limite;

class CategoriaLocalJuridico {
  const CategoriaLocalJuridico(
      this.rotulo, this.busca, this.grupo, this.descricao, this.icone,
      {this.online = false});
  final String rotulo;
  final String busca;
  final String grupo;
  final String descricao;
  final IconData icone;
  final bool online;
}

/// As 20 categorias da primeira versao, do artefato Locais Juridicos.
const categoriasLocaisJuridicos = <CategoriaLocalJuridico>[
  CategoriaLocalJuridico('Delegacia comum', 'delegacia de polícia',
      'Emergência e polícia', 'Boletim de ocorrência e investigação.',
      Icons.local_police_outlined),
  CategoriaLocalJuridico('Delegacia de plantão', 'delegacia de plantão policial',
      'Emergência e polícia', 'Atende à noite e no fim de semana.',
      Icons.nightlight_outlined),
  CategoriaLocalJuridico('Delegacia da mulher', 'delegacia da mulher',
      'Emergência e polícia', 'Violência contra a mulher e medida protetiva.',
      Icons.shield_outlined),
  CategoriaLocalJuridico(
      'Batalhão da Polícia Militar',
      'batalhão de polícia militar',
      'Emergência e polícia',
      'Base da patrulha do bairro. Emergência é 190.',
      Icons.security_outlined),
  CategoriaLocalJuridico('Corpo de Bombeiros', 'Corpo de Bombeiros',
      'Emergência e polícia', 'Incêndio e resgate. Emergência é 193.',
      Icons.local_fire_department_outlined),
  CategoriaLocalJuridico(
      'Delegacia eletrônica',
      'delegacia eletrônica boletim de ocorrência online',
      'Emergência e polícia',
      'Boletim pela internet, sem sair de casa.',
      Icons.computer_outlined,
      online: true),
  CategoriaLocalJuridico('Fórum estadual', 'fórum de justiça', 'Justiça',
      'Audiência e processo estadual.', Icons.account_balance_outlined),
  CategoriaLocalJuridico('Juizado Especial Cível', 'juizado especial cível',
      'Justiça', 'Causa menor do dia a dia, mais simples.',
      Icons.balance_outlined),
  CategoriaLocalJuridico(
      'Justiça do Trabalho',
      'vara do trabalho Justiça do Trabalho',
      'Justiça',
      'Conflito entre trabalhador e empresa.',
      Icons.work_outline),
  CategoriaLocalJuridico('Cartório eleitoral', 'cartório eleitoral', 'Justiça',
      'Título de eleitor e votação.', Icons.how_to_vote_outlined),
  CategoriaLocalJuridico('CEJUSC e conciliação',
      'CEJUSC centro de conciliação', 'Justiça',
      'Acordo com conciliador, sem briga longa.', Icons.handshake_outlined),
  CategoriaLocalJuridico('Defensoria Pública', 'Defensoria Pública do estado',
      'Ajuda gratuita', 'Advogado de graça na Justiça estadual.',
      Icons.volunteer_activism_outlined),
  CategoriaLocalJuridico('Defensoria da União, DPU',
      'Defensoria Pública da União DPU', 'Ajuda gratuita',
      'Advogado de graça na Justiça Federal.', Icons.public_outlined),
  CategoriaLocalJuridico('Ministério Público',
      'Ministério Público estadual promotoria', 'Ajuda gratuita',
      'Denúncia e direito coletivo.', Icons.gavel_outlined),
  CategoriaLocalJuridico('Procon', 'Procon defesa do consumidor',
      'Ajuda gratuita', 'Defesa do consumidor sem custo.',
      Icons.shopping_bag_outlined),
  CategoriaLocalJuridico('Conselho Tutelar', 'Conselho Tutelar',
      'Ajuda gratuita', 'Protege criança e adolescente.',
      Icons.child_care_outlined),
  CategoriaLocalJuridico('Cartório de registro civil',
      'cartório de registro civil', 'Documentos',
      'Certidão de nascimento, casamento e óbito.',
      Icons.description_outlined),
  CategoriaLocalJuridico('DETRAN', 'DETRAN', 'Documentos',
      'CNH, veículo e multa.', Icons.directions_car_outlined),
  CategoriaLocalJuridico('INSS', 'agência do INSS Previdência Social',
      'Documentos', 'Aposentadoria e benefício.', Icons.elderly_outlined),
  CategoriaLocalJuridico('Biblioteca pública', 'biblioteca pública municipal',
      'Estudo', 'Livro e sala de estudo de graça.',
      Icons.local_library_outlined),
];

const estadosBrasil = <String>[
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS',
  'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC',
  'SP', 'SE', 'TO',
];

const numerosEmergenciaLocais = <(String, String)>[
  ('190', 'Polícia Militar'),
  ('193', 'Bombeiros'),
  ('180', 'Central da Mulher'),
  ('100', 'Direitos Humanos'),
  ('181', 'Disque Denúncia'),
];

const gruposLocaisJuridicos = <String>[
  'Emergência e polícia',
  'Justiça',
  'Ajuda gratuita',
  'Documentos',
  'Estudo',
];

/// Portao da tela: a lista de lugares so abre com GPS autorizado ou
/// com a cidade manual confirmada, que e a saida de quem negou o GPS.
bool portaoLocaisLiberado({required bool temGps, required bool manualConfirmado}) =>
    temGps || manualConfirmado;

String _semAcento(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const para = 'aaaaaeeeeiiiiooooouuuuc';
  var saida = texto.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    saida = saida.replaceAll(de[i], para[i]);
  }
  return saida;
}

/// Grupo e categoria de um lugar pelo nome que o Google devolveu,
/// para a lista misturada perto de voce poder filtrar por categoria
/// sem gastar outra busca.
({String grupo, String categoria}) classificarLugarJuridico(String nome) {
  final n = _semAcento(nome);
  bool tem(List<String> termos) => termos.any(n.contains);
  if (tem(['delegacia da mulher', 'delegacia de defesa da mulher'])) {
    return (grupo: 'Emergência e polícia', categoria: 'Delegacia da mulher');
  }
  if (tem(['delegacia de plantao', 'plantao policial'])) {
    return (grupo: 'Emergência e polícia', categoria: 'Delegacia de plantão');
  }
  if (tem(['delegacia', 'distrito policial'])) {
    return (grupo: 'Emergência e polícia', categoria: 'Delegacia comum');
  }
  if (tem(['batalhao', 'policia militar'])) {
    return (
      grupo: 'Emergência e polícia',
      categoria: 'Batalhão da Polícia Militar'
    );
  }
  if (tem(['bombeiro'])) {
    return (grupo: 'Emergência e polícia', categoria: 'Corpo de Bombeiros');
  }
  if (tem(['juizado'])) {
    return (grupo: 'Justiça', categoria: 'Juizado Especial Cível');
  }
  if (tem(['vara do trabalho', 'justica do trabalho', 'tribunal regional do trabalho'])) {
    return (grupo: 'Justiça', categoria: 'Justiça do Trabalho');
  }
  if (tem(['cartorio eleitoral', 'zona eleitoral', 'justica eleitoral'])) {
    return (grupo: 'Justiça', categoria: 'Cartório eleitoral');
  }
  if (tem(['cejusc', 'conciliacao', 'mediacao'])) {
    return (grupo: 'Justiça', categoria: 'CEJUSC e conciliação');
  }
  if (tem(['defensoria publica da uniao', 'dpu'])) {
    return (grupo: 'Ajuda gratuita', categoria: 'Defensoria da União, DPU');
  }
  if (tem(['defensoria'])) {
    return (grupo: 'Ajuda gratuita', categoria: 'Defensoria Pública');
  }
  if (tem(['ministerio publico', 'promotoria'])) {
    return (grupo: 'Ajuda gratuita', categoria: 'Ministério Público');
  }
  if (tem(['procon'])) {
    return (grupo: 'Ajuda gratuita', categoria: 'Procon');
  }
  if (tem(['conselho tutelar'])) {
    return (grupo: 'Ajuda gratuita', categoria: 'Conselho Tutelar');
  }
  if (tem(['forum', 'tribunal de justica', 'vara civel', 'vara criminal', 'comarca'])) {
    return (grupo: 'Justiça', categoria: 'Fórum estadual');
  }
  if (tem(['detran'])) {
    return (grupo: 'Documentos', categoria: 'DETRAN');
  }
  if (tem(['inss', 'previdencia social'])) {
    return (grupo: 'Documentos', categoria: 'INSS');
  }
  if (tem(['cartorio', 'registro civil'])) {
    return (grupo: 'Documentos', categoria: 'Cartório de registro civil');
  }
  if (tem(['biblioteca'])) {
    return (grupo: 'Estudo', categoria: 'Biblioteca pública');
  }
  return (grupo: 'Justiça', categoria: 'Local jurídico');
}

List<LugarJuridico> ordenarLugaresJuridicosPorDistancia(
    List<LugarJuridico> lugares) {
  final ordenados = [...lugares];
  ordenados.sort((a, b) => a.distanciaMetros.compareTo(b.distanciaMetros));
  return ordenados;
}

List<LugarJuridico> filtrarLugaresJuridicosPorGrupo(
    List<LugarJuridico> lugares, String grupo) {
  if (grupo == 'Todos') return lugares;
  return lugares.where((l) => l.grupo == grupo).toList();
}

class LugarJuridico {
  const LugarJuridico({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.latitude,
    required this.longitude,
    required this.distanciaMetros,
    this.cidade = '',
    this.estado = '',
    this.googleMapsUri = '',
    this.fotoNome = '',
    this.fotoAutor = '',
    this.categoria = '',
    this.grupo = '',
    this.situacao = '',
  });
  final String id;
  final String nome;
  final String endereco;
  final double latitude;
  final double longitude;
  final double distanciaMetros;
  final String cidade;
  final String estado;
  final String googleMapsUri;
  final String fotoNome;
  final String fotoAutor;
  final String categoria;
  final String grupo;
  final String situacao;

  String get situacaoRotulo => switch (situacao) {
        'OPERATIONAL' => 'Funcionando',
        'CLOSED_TEMPORARILY' => 'Fechado temporariamente',
        'CLOSED_PERMANENTLY' => 'Fechado',
        _ => '',
      };

  String get distancia => distanciaMetros < 0
      ? ''
      : distanciaMetros < 1000
          ? '${distanciaMetros.round()} m de você'
          : '${(distanciaMetros / 1000).toStringAsFixed(1).replaceAll('.', ',')} km de você';
}

double distanciaLocaisMetros(
    double lat1, double lon1, double lat2, double lon2) {
  const raio = 6371000.0;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLon = (lon2 - lon1) * math.pi / 180;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return raio * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

String _componente(List<dynamic> componentes, String tipo,
    {bool curto = false}) {
  for (final c in componentes.whereType<Map>()) {
    final tipos = (c['types'] as List? ?? const []).map((e) => '$e');
    if (tipos.contains(tipo)) {
      return '${c[curto ? 'shortText' : 'longText'] ?? c[curto ? 'short_name' : 'long_name'] ?? ''}';
    }
  }
  return '';
}

/// Le a resposta do Text Search (New), ordenando do mais perto.
List<LugarJuridico> lugaresJuridicosDeRespostaPlaces(
    Map<String, dynamic> dados, double? lat, double? lon,
    {String categoria = '', String grupo = ''}) {
  final lugares = <LugarJuridico>[];
  for (final item
      in (dados['places'] as List? ?? const []).whereType<Map>()) {
    final local = (item['location'] as Map?) ?? const {};
    final plat = (local['latitude'] as num?)?.toDouble();
    final plon = (local['longitude'] as num?)?.toDouble();
    if (plat == null || plon == null) continue;
    final componentes =
        (item['addressComponents'] as List? ?? const []).cast<dynamic>();
    final fotos = (item['photos'] as List? ?? const []).whereType<Map>();
    final foto = fotos.isEmpty ? const {} : fotos.first;
    final autores =
        (foto['authorAttributions'] as List? ?? const []).whereType<Map>();
    final nomeLugar = '${(item['displayName'] as Map?)?['text'] ?? 'Local'}';
    final classe = classificarLugarJuridico(nomeLugar);
    lugares.add(LugarJuridico(
      id: '${item['id'] ?? ''}',
      nome: nomeLugar,
      endereco: '${item['formattedAddress'] ?? ''}',
      latitude: plat,
      longitude: plon,
      distanciaMetros: (lat == null || lon == null)
          ? -1
          : distanciaLocaisMetros(lat, lon, plat, plon),
      cidade: _componente(componentes, 'administrative_area_level_2'),
      estado: _componente(componentes, 'administrative_area_level_1',
          curto: true),
      googleMapsUri: '${item['googleMapsUri'] ?? ''}',
      fotoNome: '${foto['name'] ?? ''}',
      fotoAutor:
          autores.isEmpty ? '' : '${autores.first['displayName'] ?? ''}',
      categoria: categoria.isEmpty ? classe.categoria : categoria,
      grupo: grupo.isEmpty ? classe.grupo : grupo,
      situacao: '${item['businessStatus'] ?? ''}',
    ));
  }
  if (lat != null && lon != null) {
    return ordenarLugaresJuridicosPorDistancia(lugares);
  }
  return lugares;
}

/// Rua, cidade e estado da pessoa, da resposta do Geocoding.
({String rua, String cidade, String estado}) enderecoDaPessoaDeResposta(
    Map<String, dynamic> dados) {
  final resultados =
      (dados['results'] as List? ?? const []).whereType<Map>();
  if (resultados.isEmpty) return (rua: '', cidade: '', estado: '');
  final componentes =
      (resultados.first['address_components'] as List? ?? const [])
          .cast<dynamic>();
  final rua = _componente(componentes, 'route');
  final numero = _componente(componentes, 'street_number');
  final bairro = _componente(componentes, 'sublocality_level_1');
  return (
    rua: [
      if (rua.isNotEmpty) numero.isEmpty ? rua : '$rua, $numero',
      if (bairro.isNotEmpty) bairro,
    ].join(', '),
    cidade: _componente(componentes, 'administrative_area_level_2'),
    estado: _componente(componentes, 'administrative_area_level_1',
        curto: true),
  );
}

String urlFotoLugarJuridico(String fotoNome, String chave,
        {int largura = 800}) =>
    'https://places.googleapis.com/v1/$fotoNome/media'
    '?maxWidthPx=$largura&key=$chave';

Uri urlRotaLugarJuridico(LugarJuridico lugar) =>
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${lugar.latitude},${lugar.longitude}',
      if (lugar.id.isNotEmpty) 'destination_place_id': lugar.id,
      'travelmode': 'driving',
    });

class TelaLugaresPertoEstudos extends StatefulWidget {
  const TelaLugaresPertoEstudos({super.key});

  @override
  State<TelaLugaresPertoEstudos> createState() =>
      _TelaLugaresPertoEstudosState();
}

class _TelaLugaresPertoEstudosState extends State<TelaLugaresPertoEstudos> {
  CategoriaLocalJuridico? _categoria;
  Position? _posicao;
  String _rua = '';
  String _cidadePessoa = '';
  String _estadoPessoa = '';
  List<LugarJuridico> _lugares = const [];
  bool _carregando = false;
  bool _gpsNegado = false;
  bool _gpsDesligado = false;
  bool _gpsErro = false;
  bool _mostrarManual = false;
  bool _manualConfirmado = false;
  bool _pertoDeVoce = false;
  String _grupoFiltro = 'Todos';
  String _estado = 'Ligue e autorize o GPS para ver o jurídico perto de você.';
  final _cidadeManual = TextEditingController();
  String? _ufManual;
  static final _cache = <String, List<LugarJuridico>>{};
  final _fotosLiberadas = <String>{};

  bool get _liberado => portaoLocaisLiberado(
      temGps: _posicao != null, manualConfirmado: _manualConfirmado);

  @override
  void initState() {
    super.initState();
    unawaited(_conferirGpsJaAutorizado());
  }

  /// Quem ja autorizou antes nao ve o portao de novo: entra direto
  /// na lista perto de voce. Quem nunca autorizou ve o pedido.
  Future<void> _conferirGpsJaAutorizado() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      final permissao = await Geolocator.checkPermission();
      if (permissao == LocationPermission.whileInUse ||
          permissao == LocationPermission.always) {
        await _usarGps();
      } else if (permissao == LocationPermission.deniedForever && mounted) {
        setState(() => _gpsNegado = true);
      }
    } catch (_) {
      // Sem prova de autorizacao, o portao continua na tela.
    }
  }

  @override
  void dispose() {
    _cidadeManual.dispose();
    super.dispose();
  }

  Future<bool> _consumirCota(String tipo, int limite) async {
    final prefs = await SharedPreferences.getInstance();
    final hoje = DateTime.now();
    final chave = 'locais_${tipo}_${hoje.year}_${hoje.month}_${hoje.day}';
    final usado = prefs.getInt(chave) ?? 0;
    if (!travaGastoLocaisPermitido(usado, limite)) return false;
    await prefs.setInt(chave, usado + 1);
    return true;
  }

  Future<void> _usarGps() async {
    setState(() {
      _carregando = true;
      _gpsNegado = false;
      _gpsDesligado = false;
      _gpsErro = false;
      _estado = 'Pedindo autorização do GPS...';
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!mounted) return;
        setState(() {
          _carregando = false;
          _gpsDesligado = true;
          _estado =
              'O GPS do aparelho está desligado. Ligue o GPS e toque em tentar de novo.';
        });
        return;
      }
      var permissao = await Geolocator.checkPermission();
      if (permissao == LocationPermission.denied) {
        permissao = await Geolocator.requestPermission();
      }
      if (permissao == LocationPermission.denied ||
          permissao == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _carregando = false;
          _gpsNegado = true;
          _estado = 'GPS não autorizado. Siga o passo a passo abaixo.';
        });
        return;
      }
      final posicao = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (!mounted) return;
      setState(() {
        _posicao = posicao;
        _manualConfirmado = false;
        _estado = 'GPS ligado. Procurando o jurídico perto de você...';
      });
      unawaited(_enderecoDaPessoa(posicao));
      await _buscarPertoJuridico();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _gpsErro = true;
        _estado = 'Não foi possível pegar o GPS agora. Toque em tentar de novo.';
      });
    }
  }

  Future<void> _enderecoDaPessoa(Position posicao) async {
    if (googleMapsApiKey.isEmpty) return;
    if (!await _consumirCota('endereco', limiteEnderecoGpsDia)) return;
    try {
      final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
        'latlng': '${posicao.latitude},${posicao.longitude}',
        'language': 'pt-BR',
        'key': googleMapsApiKey,
      });
      final resposta = await http.get(uri).timeout(const Duration(seconds: 10));
      final dados = jsonDecode(resposta.body) as Map<String, dynamic>;
      final endereco = enderecoDaPessoaDeResposta(dados);
      if (!mounted) return;
      setState(() {
        _rua = endereco.rua;
        _cidadePessoa = endereco.cidade;
        _estadoPessoa = endereco.estado;
      });
    } catch (_) {
      // Sem rua na tela, a busca por perto continua valendo.
    }
  }

  String get _chaveCache {
    final p = _posicao;
    final onde = p != null
        ? '${p.latitude.toStringAsFixed(2)},${p.longitude.toStringAsFixed(2)}'
        : '${_cidadeManual.text.trim().toLowerCase()}/${_ufManual ?? ''}';
    return '${_categoria?.rotulo}|$onde';
  }

  Future<List<LugarJuridico>> _chamarPlaces(String consulta,
      {Position? posicao,
      int pageSize = 10,
      String categoria = '',
      String grupo = ''}) async {
    final resposta = await http
        .post(
          Uri.parse('https://places.googleapis.com/v1/places:searchText'),
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': googleMapsApiKey,
            'X-Goog-FieldMask': placesFieldMaskLocais,
          },
          body: jsonEncode({
            'textQuery': consulta,
            'languageCode': 'pt-BR',
            'regionCode': 'BR',
            'pageSize': pageSize,
            'rankPreference': posicao != null ? 'DISTANCE' : 'RELEVANCE',
            if (posicao != null)
              'locationBias': {
                'circle': {
                  'center': {
                    'latitude': posicao.latitude,
                    'longitude': posicao.longitude,
                  },
                  'radius': 20000.0,
                },
              },
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (resposta.statusCode != 200) {
      throw StateError('Places respondeu ${resposta.statusCode}');
    }
    final dados = jsonDecode(resposta.body) as Map<String, dynamic>;
    return lugaresJuridicosDeRespostaPlaces(
        dados, posicao?.latitude, posicao?.longitude,
        categoria: categoria, grupo: grupo);
  }

  Future<void> _liberarFotosIniciais(List<LugarJuridico> lugares) async {
    for (final lugar in lugares.take(3)) {
      if (lugar.fotoNome.isNotEmpty &&
          await _consumirCota('foto', limiteFotosLocaisDia)) {
        _fotosLiberadas.add(lugar.id);
      }
    }
  }

  /// Juridico primeiro: todos os tipos misturados, do mais perto
  /// para o mais longe, em 4 buscas agrupadas contadas na trava do
  /// dia e guardadas no cache da sessao. Depois a pessoa filtra
  /// por grupo nos chips, sem gastar outra busca.
  Future<void> _buscarPertoJuridico() async {
    final posicao = _posicao;
    final cidade = _cidadeManual.text.trim();
    final manual = posicao == null && _manualConfirmado;
    if (posicao == null && !manual) return;
    final onde = posicao != null
        ? '${posicao.latitude.toStringAsFixed(2)},${posicao.longitude.toStringAsFixed(2)}'
        : '${cidade.toLowerCase()}/${_ufManual ?? ''}';
    final chave = 'perto|$onde';
    setState(() {
      _categoria = null;
      _pertoDeVoce = true;
      _grupoFiltro = 'Todos';
      _carregando = true;
    });
    final emCache = _cache[chave];
    if (emCache != null) {
      setState(() {
        _lugares = emCache;
        _carregando = false;
        _estado = _resumo(emCache);
      });
      return;
    }
    if (googleMapsApiKey.isEmpty) {
      setState(() {
        _lugares = const [];
        _carregando = false;
        _estado =
            'Toque numa categoria abaixo e depois em Abrir no Google Maps para ver com foto, endereço e rota.';
      });
      return;
    }
    const consultas = <String>[
      'delegacia de polícia',
      'fórum de justiça juizado especial',
      'defensoria pública ministério público procon',
      'cartório biblioteca pública agência do INSS DETRAN',
    ];
    final achados = <String, LugarJuridico>{};
    var buscou = false;
    try {
      for (final base in consultas) {
        if (!await _consumirCota('busca', limiteBuscasLocaisDia)) break;
        buscou = true;
        final consulta =
            manual ? '$base em $cidade, $_ufManual' : base;
        final lugares = await _chamarPlaces(consulta,
            posicao: posicao, pageSize: 8);
        for (final lugar in lugares) {
          achados[lugar.id.isEmpty ? lugar.nome : lugar.id] = lugar;
        }
      }
      if (!mounted) return;
      if (!buscou) {
        setState(() {
          _carregando = false;
          _estado =
              'Limite de buscas de hoje neste aparelho atingido, para não gerar gasto. Use Abrir no Google Maps, que é grátis.';
        });
        return;
      }
      var lugares = achados.values.toList();
      if (posicao != null) {
        lugares = ordenarLugaresJuridicosPorDistancia(lugares);
      }
      lugares = lugares.take(20).toList();
      _cache[chave] = lugares;
      await _liberarFotosIniciais(lugares);
      if (!mounted) return;
      setState(() {
        _lugares = lugares;
        _carregando = false;
        _estado = _resumo(lugares);
      });
      unawaited(ServicosGoogleEstudos.registrarEvento(
          'lugares_perto', {'categoria': 'juridico_perto'}));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _estado =
            'Não foi possível buscar agora. Toque numa categoria ou em Abrir no Google Maps.';
      });
    }
  }

  Future<void> _atualizarLocalizacao() async {
    _cache.removeWhere((chave, _) => chave.startsWith('perto|'));
    await _usarGps();
  }

  Future<void> _buscar(CategoriaLocalJuridico categoria) async {
    final cidade = _cidadeManual.text.trim();
    final manual = _posicao == null && cidade.isNotEmpty && _ufManual != null;
    if (_posicao == null && !manual && !categoria.online) {
      setState(() {
        _categoria = categoria;
        _estado =
            'Primeiro use o GPS ou escolha cidade e estado. Aí eu mostro ${categoria.rotulo.toLowerCase()} perto.';
      });
      return;
    }
    setState(() {
      _categoria = categoria;
      _pertoDeVoce = false;
      _grupoFiltro = 'Todos';
      _carregando = true;
      _estado = 'Procurando ${categoria.rotulo.toLowerCase()}...';
    });
    final emCache = _cache[_chaveCache];
    if (emCache != null) {
      setState(() {
        _lugares = emCache;
        _carregando = false;
        _estado = _resumo(emCache);
      });
      return;
    }
    if (googleMapsApiKey.isEmpty) {
      setState(() {
        _lugares = const [];
        _carregando = false;
        _estado =
            'Toque em Abrir no Google Maps para ver ${categoria.rotulo.toLowerCase()} com foto, endereço e rota.';
      });
      return;
    }
    if (!await _consumirCota('busca', limiteBuscasLocaisDia)) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _estado =
            'Limite de buscas de hoje neste aparelho atingido, para não gerar gasto. Use Abrir no Google Maps, que é grátis.';
      });
      return;
    }
    try {
      final posicao = _posicao;
      final consulta = manual
          ? '${categoria.busca} em $cidade, $_ufManual'
          : categoria.busca;
      final lugares = await _chamarPlaces(consulta,
          posicao: posicao,
          categoria: categoria.rotulo,
          grupo: categoria.grupo);
      if (!mounted) return;
      _cache[_chaveCache] = lugares;
      await _liberarFotosIniciais(lugares);
      if (!mounted) return;
      setState(() {
        _lugares = lugares;
        _carregando = false;
        _estado = _resumo(lugares);
      });
      unawaited(ServicosGoogleEstudos.registrarEvento(
          'lugares_perto', {'categoria': categoria.rotulo}));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _estado =
            'Não foi possível buscar agora. Toque em Abrir no Google Maps para ver no mapa.';
      });
    }
  }

  String _resumo(List<LugarJuridico> lugares) => lugares.isEmpty
      ? 'Nenhum resultado nesta categoria por aqui.'
      : '${lugares.length} lugares, do mais perto para o mais longe.';

  List<LugarJuridico> get _visiveis =>
      filtrarLugaresJuridicosPorGrupo(_lugares, _grupoFiltro);

  Future<void> _abrirMaps([LugarJuridico? lugar]) async {
    final categoria = _categoria;
    final cidade = _cidadeManual.text.trim();
    final destino = lugar != null
        ? urlRotaLugarJuridico(lugar)
        : Uri.https('www.google.com', '/maps/search/', {
            'api': '1',
            'query': categoria == null
                ? 'locais jurídicos perto de mim'
                : _posicao != null
                    ? '${categoria.busca} perto de ${_posicao!.latitude},${_posicao!.longitude}'
                    : cidade.isNotEmpty && _ufManual != null
                        ? '${categoria.busca} em $cidade, $_ufManual'
                        : '${categoria.busca} perto de mim',
          });
    await launchUrl(destino, mode: LaunchMode.externalApplication);
  }

  Future<void> _liberarFoto(LugarJuridico lugar) async {
    if (_fotosLiberadas.contains(lugar.id)) return;
    if (!await _consumirCota('foto', limiteFotosLocaisDia)) {
      if (!mounted) return;
      setState(() => _estado =
          'Limite de fotos de hoje neste aparelho atingido, para não gerar gasto. A rota continua grátis.');
      return;
    }
    if (!mounted) return;
    setState(() => _fotosLiberadas.add(lugar.id));
  }

  Widget _portaoGps() {
    return Material(
      color: _card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: _borda)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Center(
            child: CircleAvatar(
              radius: 34,
              backgroundColor: _vermelho,
              child: Icon(Icons.my_location, color: Colors.white, size: 34),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Ligue o GPS para ver o jurídico perto de você',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Delegacia, fórum, defensoria, cartório e biblioteca, do mais perto para o mais longe. O GPS é usado só nesta tela, só com o aplicativo em uso, para mostrar o mais perto. Nada é guardado e nada fica rastreando em segundo plano.',
            style: TextStyle(color: _muted, fontSize: 15),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(_estado,
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          ),
          if (_gpsNegado) ...[
            const SizedBox(height: 12),
            const Text(
              'Passo a passo para liberar:\n1. Toque em Autorizar nas configurações.\n2. Toque em Permissões.\n3. Toque em Localização.\n4. Escolha Permitir só com o aplicativo em uso.\n5. Volte aqui e toque em Tentar de novo.',
              style: TextStyle(color: _muted, fontSize: 15),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _carregando ? null : () => unawaited(_usarGps()),
              style: FilledButton.styleFrom(
                  backgroundColor: _vermelho,
                  padding: const EdgeInsets.symmetric(vertical: 18)),
              icon: const Icon(Icons.my_location),
              label: Text(_gpsNegado || _gpsDesligado || _gpsErro
                  ? 'Tentar de novo'
                  : 'Ligar e autorizar o GPS'),
            ),
          ),
          if (_carregando) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator(color: _vermelho)),
          ],
          if (_gpsNegado)
            TextButton(
              onPressed: () => Geolocator.openAppSettings(),
              child: const Text('Autorizar nas configurações'),
            ),
          if (_gpsDesligado)
            TextButton(
              onPressed: () => Geolocator.openLocationSettings(),
              child: const Text('Ligar o GPS nas configurações'),
            ),
          if ((_gpsNegado || _gpsDesligado || _gpsErro) && !_mostrarManual)
            TextButton(
              onPressed: () => setState(() => _mostrarManual = true),
              child: const Text('Não consigo usar o GPS, buscar por cidade'),
            ),
          if (_mostrarManual) ...[
            const SizedBox(height: 8),
            const Text('Buscar por cidade',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w400)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _cidadeManual,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Digite sua cidade',
                    labelStyle: TextStyle(color: _muted),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<String>(
                value: _ufManual,
                hint: const Text('Estado', style: TextStyle(color: _muted)),
                dropdownColor: _card,
                style: const TextStyle(color: Colors.white),
                items: [
                  for (final uf in estadosBrasil)
                    DropdownMenuItem(value: uf, child: Text(uf)),
                ],
                onChanged: (uf) => setState(() => _ufManual = uf),
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _cidadeManual.text.trim().isEmpty || _ufManual == null
                    ? null
                    : () {
                        setState(() => _manualConfirmado = true);
                        unawaited(_buscarPertoJuridico());
                      },
                style: FilledButton.styleFrom(backgroundColor: _vermelho),
                child: const Text('Ver lugares nesta cidade'),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _cartaoOndeEstou() {
    final posicao = _posicao;
    return Material(
      color: _card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _borda)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.my_location, color: _vermelho),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                posicao != null
                    ? 'GPS ligado, você está aqui'
                    : 'Lugares em ${_cidadeManual.text.trim()}, ${_ufManual ?? ''}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w400),
              ),
            ),
          ]),
          if (posicao != null) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (_rua.isNotEmpty) _rua,
                if (_cidadePessoa.isNotEmpty)
                  _estadoPessoa.isEmpty
                      ? _cidadePessoa
                      : '$_cidadePessoa, $_estadoPessoa',
                if (_rua.isEmpty && _cidadePessoa.isEmpty)
                  'Mostrando do mais perto para o mais longe.',
              ].join('\n'),
              style: const TextStyle(color: _muted),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed:
                  _carregando ? null : () => unawaited(_atualizarLocalizacao()),
              icon: const Icon(Icons.refresh),
              label: const Text('Atualizar localização'),
            ),
          ] else
            TextButton(
              onPressed: () => setState(() {
                _manualConfirmado = false;
                _mostrarManual = true;
                _lugares = const [];
              }),
              child: const Text('Trocar de cidade ou usar o GPS'),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ServicosGoogleEstudos.funcaoAtiva('lugares_perto')) {
      return const TelaFuncaoDesligadaGoogle(nome: 'Locais Jurídicos');
    }
    final posicao = _posicao;
    final grupos = <String, List<CategoriaLocalJuridico>>{};
    for (final c in categoriasLocaisJuridicos) {
      grupos.putIfAbsent(c.grupo, () => []).add(c);
    }
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth:
            Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: const Text('Locais Jurídicos'),
      ),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                const Text(
                  'Delegacia, fórum, biblioteca e mais, perto de você, com foto, endereço e rota.',
                  style: TextStyle(color: Colors.white, fontSize: 17),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final (numero, nome) in numerosEmergenciaLocais)
                    ActionChip(
                      avatar: const Icon(Icons.call, size: 16),
                      label: Text('$numero $nome'),
                      onPressed: () => launchUrl(Uri.parse('tel:$numero')),
                    ),
                ]),
                const SizedBox(height: 16),
                if (!_liberado) _portaoGps(),
                if (_liberado) ...[
                  _cartaoOndeEstou(),
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(_estado,
                        style: const TextStyle(color: _muted, fontSize: 15)),
                  ),
                  if (_carregando) ...[
                    const SizedBox(height: 20),
                    const Center(
                        child: CircularProgressIndicator(color: _vermelho)),
                  ],
                  if (_lugares.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      _pertoDeVoce
                          ? 'Jurídico perto de você'
                          : (_categoria?.rotulo ?? 'Lugares perto de você'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: [
                        for (final grupo in ['Todos', ...gruposLocaisJuridicos])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(grupo),
                              selected: _grupoFiltro == grupo,
                              selectedColor: _vermelho,
                              onSelected: (_) => setState(() =>
                                  _grupoFiltro =
                                      _grupoFiltro == grupo ? 'Todos' : grupo),
                            ),
                          ),
                      ]),
                    ),
                    if (_visiveis.isEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Nenhum lugar deste grupo nesta lista. Toque em Todos ou escolha uma categoria abaixo.',
                        style: TextStyle(color: _muted, fontSize: 15),
                      ),
                    ],
                    if (!kIsWeb &&
                        googleMapsApiKey.isNotEmpty &&
                        posicao != null &&
                        _visiveis.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 300,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target:
                                  LatLng(posicao.latitude, posicao.longitude),
                              zoom: 13,
                            ),
                            myLocationEnabled: true,
                            myLocationButtonEnabled: true,
                            markers: {
                              for (var i = 0; i < _visiveis.length; i++)
                                Marker(
                                  markerId: MarkerId('lugar-$i'),
                                  position: LatLng(_visiveis[i].latitude,
                                      _visiveis[i].longitude),
                                  infoWindow: InfoWindow(
                                      title: _visiveis[i].nome,
                                      snippet: _visiveis[i].distancia),
                                  onTap: () =>
                                      unawaited(_abrirMaps(_visiveis[i])),
                                ),
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    for (var i = 0; i < _visiveis.length; i++) ...[
                      _cartaoLugar(_visiveis[i]),
                      const SizedBox(height: 12),
                    ],
                  ],
                  const SizedBox(height: 12),
                  const Text('Ver por categoria',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  for (final grupo in grupos.entries) ...[
                    const SizedBox(height: 20),
                    Text(grupo.key,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    LayoutBuilder(builder: (context, caixa) {
                      final colunas = caixa.maxWidth >= 640 ? 3 : 2;
                      final largura =
                          (caixa.maxWidth - (colunas - 1) * 10) / colunas;
                      return Wrap(spacing: 10, runSpacing: 10, children: [
                        for (final categoria in grupo.value)
                          SizedBox(
                            width: largura,
                            child: Material(
                              color: categoria == _categoria
                                  ? _vermelho
                                  : _card,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(color: _borda)),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => unawaited(_buscar(categoria)),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(categoria.icone,
                                            color: Colors.white, size: 26),
                                        const SizedBox(height: 8),
                                        Text(categoria.rotulo,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w400)),
                                        const SizedBox(height: 4),
                                        Text(categoria.descricao,
                                            style: const TextStyle(
                                                color: Color(0xFFD6D6D6),
                                                fontSize: 12.5)),
                                      ]),
                                ),
                              ),
                            ),
                          ),
                      ]);
                    }),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => unawaited(_abrirMaps()),
                    style: FilledButton.styleFrom(
                        backgroundColor: _vermelho,
                        padding: const EdgeInsets.symmetric(vertical: 16)),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Abrir no Google Maps'),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Foto, endereço e lugares pelo Google. A rota abre no Google Maps.',
                    style: TextStyle(color: _muted, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cartaoLugar(LugarJuridico lugar) {
    final mostrarFoto = lugar.fotoNome.isNotEmpty &&
        googleMapsApiKey.isNotEmpty &&
        _fotosLiberadas.contains(lugar.id);
    return Material(
      color: _card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _borda)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (mostrarFoto) ...[
          Image.network(
            urlFotoLugarJuridico(lugar.fotoNome, googleMapsApiKey),
            height: 190,
            width: double.infinity,
            fit: BoxFit.cover,
            cacheWidth: 800,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          if (lugar.fotoAutor.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: Text('Foto: ${lugar.fotoAutor} pelo Google',
                  style: const TextStyle(color: _muted, fontSize: 11.5)),
            ),
        ] else if (lugar.fotoNome.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: OutlinedButton.icon(
              onPressed: () => unawaited(_liberarFoto(lugar)),
              icon: const Icon(Icons.photo_outlined),
              label: const Text('Ver foto do lugar'),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(lugar.nome,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              [
                if (lugar.categoria.isNotEmpty) lugar.categoria,
                if (lugar.distancia.isNotEmpty) lugar.distancia,
                if (lugar.situacaoRotulo.isNotEmpty) lugar.situacaoRotulo,
              ].join('  •  '),
              style: const TextStyle(
                  color: _vermelho, fontWeight: FontWeight.w400),
            ),
            const SizedBox(height: 4),
            Text(
              [
                lugar.endereco,
                if (lugar.cidade.isNotEmpty)
                  lugar.estado.isEmpty
                      ? lugar.cidade
                      : '${lugar.cidade}, ${lugar.estado}',
              ].where((e) => e.isNotEmpty).join('\n'),
              style: const TextStyle(color: _muted),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => unawaited(_abrirMaps(lugar)),
                  style:
                      FilledButton.styleFrom(backgroundColor: _vermelho),
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text('Rota'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => launchUrl(
                      Uri.parse(lugar.googleMapsUri.isEmpty
                          ? urlRotaLugarJuridico(lugar).toString()
                          : lugar.googleMapsUri),
                      mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.place_outlined),
                  label: const Text('Ver no Maps'),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}
