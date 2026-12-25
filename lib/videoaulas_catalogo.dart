import 'package:material_ui/material_ui.dart';

import 'r2_compartilhado.dart';

/// Catalogo de Videoaulas compartilhado entre a tela de
/// Videoaulas (deferred) e a Videoaula do artigo, na abertura,
/// sem arrastar a tela inteira para o pacote inicial. Extraido
/// de videoaulas.dart na leva deferred de 2026-12-23, mesmos
/// catalogos, areas e modelo de aula.
String textoVideoaulasCatalogo(Object? v) => v?.toString().trim() ?? '';
int inteiroVideoaulasCatalogo(Object? v) =>
    v is num ? v.toInt() : int.tryParse(textoVideoaulasCatalogo(v)) ?? 0;

String normalizarTextoVideoaulas(String s) {
  const mapa = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e',
    'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c'
  };
  var out = s.toLowerCase();
  mapa.forEach((k, v) => out = out.replaceAll(k, v));
  return out.trim();
}

class CatalogoVideoaulas {
  const CatalogoVideoaulas(this.id, this.titulo, this.descricao, this.tabela,
      this.cor, this.icone, this.temAreas);
  final String id, titulo, descricao, tabela;
  final Color cor;
  final IconData icone;
  final bool temAreas;
}

const catalogosVideoaulas = <CatalogoVideoaulas>[
  CatalogoVideoaulas(
      'iniciante',
      'Para Iniciantes',
      'Fundamentos do Direito explicados do zero',
      'videoaulas_iniciante',
      Color(0xFF2563EB),
      Icons.school_outlined,
      false),
  CatalogoVideoaulas(
      'areas',
      'Áreas do Direito',
      'Civil, Penal, Constitucional, Trabalho e mais',
      'videoaulas_areas_direito',
      Color(0xFFE61942),
      Icons.account_balance_outlined,
      true),
  CatalogoVideoaulas(
      'oab-primeira-fase',
      'OAB 1ª Fase',
      'Preparação completa para a prova objetiva',
      'videoaulas_oab_primeira_fase',
      Color(0xFF7C3AED),
      Icons.fact_check_outlined,
      true),
  CatalogoVideoaulas(
      'oab-segunda-fase',
      'OAB 2ª Fase',
      'Peças, técnicas e correções comentadas',
      'videoaulas_oab_segunda_fase',
      Color(0xFFD97706),
      Icons.edit_note_outlined,
      true),
];

class AreaVideoaulas {
  const AreaVideoaulas(this.nome, this.capa, this.cor, this.icone, this.termos);
  final String nome, capa;
  final Color cor;
  final IconData icone;
  final List<String> termos;
  String get capaUrl => capa.startsWith('assets/')
      ? capa
      : '$r2AudioaulasCompartilhado/capas/$capa';
}

/// Áreas com as capas oficiais do APP.PRIME, na ordem de estudo.
/// A capa é própria de cada área, nunca uma imagem genérica repetida.
const areasVideoaulas = <AreaVideoaulas>[
  AreaVideoaulas('Direito Penal', 'direito-penal.webp', Color(0xFFE61942), Icons.gavel_outlined, ['penal', 'crime', 'criminal']),
  AreaVideoaulas('Direito Civil', 'direito-civil.webp', Color(0xFF2563EB), Icons.home_outlined, ['direito civil', 'familia', 'sucessoes', 'personalidade', 'pessoa juridica', 'lindb', 'ausencia', 'domicilio', 'pessoa com deficiencia', 'negocio juridico', 'fato juridico', 'bens i', 'bens ii', 'bens iii']),
  AreaVideoaulas('Direito Constitucional', 'direito-constitucional.webp', Color(0xFF16A34A), Icons.account_balance_outlined, ['direito constitucional', 'constituicao federal e os direitos', 'controle de constitucionalidade']),
  AreaVideoaulas('Direito Administrativo', 'direito-administrativo.webp', Color(0xFF0891B2), Icons.apartment_outlined, ['direito administrativo', 'administracao publica', 'administradores publicos', 'licitacoes', 'improbidade administrativa', 'agentes publicos', 'servicos publicos', 'ato administrativo', 'estado, governo', 'regime juridico', 'organizacao administrativa', 'bens publicos', 'intervencao do estado', 'controle da administracao', 'responsabilidade civil do estado', 'lei geral de licitacoes', 'lei das estatais', 'corregedoria geral da justica', 'lei nº 10520', 'lei nº 12462']),
  AreaVideoaulas('Direito do Trabalho', 'direito-do-trabalho.webp', Color(0xFFF59E0B), Icons.work_outline, ['trabalho', 'trabalhista', 'clt']),
  AreaVideoaulas('Processual Civil', 'direito-processual-civil.webp', Color(0xFF7C3AED), Icons.description_outlined, ['processual civil', 'processo civil', 'cpc']),
  AreaVideoaulas('Processual Penal', 'direito-processual-penal.webp', Color(0xFFDC2626), Icons.shield_outlined, ['processual penal', 'processo penal', 'cpp']),
  AreaVideoaulas('Direito Tributário', 'direito-tributario.webp', Color(0xFFCA8A04), Icons.receipt_long_outlined, ['tributario', 'tributo', 'imposto']),
  AreaVideoaulas('Direito Empresarial', 'direito-empresarial.webp', Color(0xFF0F766E), Icons.business_center_outlined, ['empresarial', 'empresa', 'societario']),
  AreaVideoaulas('Direito Ambiental', 'direito-ambiental.webp', Color(0xFF15803D), Icons.park_outlined, ['direito ambiental', 'meio ambiente', 'patrimonio artificial', 'espacos territoriais', 'licenciamento e estudos ambientais', 'criminal ambiental', 'danos ambientais']),
  AreaVideoaulas('Direito Previdenciário', 'direito-previdenciario.webp', Color(0xFF0369A1), Icons.umbrella_outlined, ['previdenciario', 'previdencia', 'inss']),
  AreaVideoaulas('Processual do Trabalho', 'direito-processual-do-trabalho.webp', Color(0xFFB45309), Icons.balance_outlined, ['processual do trabalho', 'processo do trabalho']),
  AreaVideoaulas('Direito Financeiro', 'direito-financeiro.webp', Color(0xFF65A30D), Icons.payments_outlined, ['financeiro', 'financas']),
  AreaVideoaulas('Direito Internacional', 'direito-internacional-privado.webp', Color(0xFF0284C7), Icons.public_outlined, ['internacional']),
  AreaVideoaulas('Direito Urbanístico', 'direito-urbanistico.webp', Color(0xFF9333EA), Icons.location_city_outlined, ['urbanistico', 'cidade', 'estatuto da cidade']),
  AreaVideoaulas('Direitos Humanos', 'direitos-humanos.webp', Color(0xFFDB2777), Icons.favorite_border, ['direitos humanos', 'humanos']),
  AreaVideoaulas('Direito do Consumidor', 'assets/videoaulas/areas/direito-consumidor.webp', Color(0xFFEA580C), Icons.shopping_cart_outlined, ['consumidor', 'cdc']),
  AreaVideoaulas('Direito Eleitoral', 'assets/videoaulas/areas/direito-eleitoral.webp', Color(0xFF4F46E5), Icons.how_to_vote_outlined, ['eleitoral', 'eleicao', 'voto']),
  AreaVideoaulas('Criança e Adolescente', 'assets/videoaulas/areas/direito-crianca-adolescente.webp', Color(0xFFEC4899), Icons.school_outlined, ['crianca', 'adolescente', 'eca']),
  AreaVideoaulas('Direito Digital', 'assets/videoaulas/areas/direito-digital.webp', Color(0xFF0891B2), Icons.devices_outlined, ['digital', 'lgpd', 'tecnologia']),
  AreaVideoaulas('Filosofia do Direito', 'teoria-e-filosofia-do-direito.webp', Color(0xFF78716C), Icons.psychology_outlined, ['filosofia', 'teoria do direito', 'etica']),
  AreaVideoaulas('Português Jurídico', 'portugues.webp', Color(0xFF0D9488), Icons.menu_book_outlined, ['portugues']),
  AreaVideoaulas('Lei Penal Especial', 'lei-penal-especial.webp', Color(0xFF991B1B), Icons.menu_book_outlined, ['lei penal especial', 'penal especial']),
  AreaVideoaulas('Políticas Públicas', 'politicas-publicas.webp', Color(0xFF2563EB), Icons.groups_outlined, ['politicas publicas']),
  AreaVideoaulas('Formação Complementar', 'formacao-complementar.webp', Color(0xFF7C2D12), Icons.workspace_premium_outlined, ['formacao complementar']),
  AreaVideoaulas('Direito Desportivo', 'direito-desportivo.webp', Color(0xFF16A34A), Icons.sports_soccer_outlined, ['desportivo', 'esporte']),
];

class AulaVideo {
  AulaVideo({
    required this.catalogo,
    required this.id,
    required this.videoId,
    required this.titulo,
    required this.area,
    required this.ordem,
    required this.duracaoSegundos,
    required this.thumb,
    this.canal = '',
    String descricao = '',
  })  : descricao = descricao.trim().isEmpty
            ? gerarDescricaoAula(
                titulo: titulo, area: area, catalogo: catalogo)
            : descricao.trim(),
        buscaNormalizada = normalizarTextoVideoaulas('$titulo $area $canal');
  final String catalogo, id, videoId, titulo, area, thumb, canal, descricao;
  final String buscaNormalizada;
  final int ordem, duracaoSegundos;

  /// Descrição própria da aula. A coluna `descricao` da base antiga
  /// guarda o texto promocional do YouTube e nunca é exibida. Só
  /// `sobre_aula`, já gerada no APP.PRIME, pode ser aproveitada, e
  /// apenas depois de passar pela limpeza abaixo.
  static String descricaoPropriaLimpa(Object? valor) {
    var texto = textoVideoaulasCatalogo(valor).replaceAll(RegExp(r'\s+'), ' ');
    if (texto.isEmpty) return '';
    final baixo = normalizarTextoVideoaulas(texto);
    const promocionais = [
      'http://', 'https://', 'www.', 'inscreva', 'inscricoes',
      'inscricao', 'adquira', 'compre', 'membros', 'instagram',
      'telegram', 'whatsapp', 'cupom', 'desconto', 'link na descricao',
      'primeiros passos no direito: o metodo', 'videos exclusivos',
      'inclui resumos, mapa mental, flashcards e questoes comentadas',
    ];
    if (promocionais.any(baixo.contains)) return '';
    if (texto.length > 900) texto = '${texto.substring(0, 897).trim()}...';
    return texto;
  }

  static String gerarDescricaoAula({
    required String titulo,
    required String area,
    required String catalogo,
  }) {
    var tema = titulo.trim();
    for (final separador in const [' | ', ' – ', ' — ', ' - ']) {
      final pos = tema.indexOf(separador);
      if (pos > 12) {
        tema = tema.substring(0, pos).trim();
        break;
      }
    }
    tema = tema.replaceAll(RegExp(r'[.!?]+$'), '');
    if (tema.isEmpty) tema = 'o tema desta aula';
    final areaNome = area.trim().isEmpty ? 'Direito' : area.trim();
    final abertura = catalogo == 'iniciante'
        ? 'Nesta aula introdutória de $areaNome, você estuda $tema em linguagem direta, sem pressupor base anterior.'
        : 'Nesta aula de $areaNome, você estuda $tema com foco no que precisa ser compreendido e aplicado.';
    return '$abertura O conteúdo organiza o conceito, os elementos '
        'essenciais e a aplicação prática do tema, para revisar com '
        'segurança e ligar a teoria aos casos e às questões.';
  }
  String get chave => '$catalogo:$videoId';
  CatalogoVideoaulas get catalogoInfo =>
      catalogosVideoaulas.firstWhere((c) => c.id == catalogo,
          orElse: () => catalogosVideoaulas.first);
  String get duracao {
    if (duracaoSegundos <= 0) return '';
    final h = duracaoSegundos ~/ 3600;
    final m = (duracaoSegundos % 3600) ~/ 60;
    final s = duracaoSegundos % 60;
    return h > 0
        ? '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}'
        : '$m:${s.toString().padLeft(2, '0')}';
  }

  factory AulaVideo.fromJson(String catalogo, Map<String, dynamic> j) {
    final videoId = textoVideoaulasCatalogo(j['video_id']);
    var thumb = textoVideoaulasCatalogo(j['thumb']).isNotEmpty
        ? textoVideoaulasCatalogo(j['thumb'])
        : textoVideoaulasCatalogo(j['thumbnail']);
    if (thumb.isEmpty && videoId.isNotEmpty) {
      thumb = 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';
    }
    return AulaVideo(
      catalogo: textoVideoaulasCatalogo(j['catalogo']).isEmpty ? catalogo : textoVideoaulasCatalogo(j['catalogo']),
      id: textoVideoaulasCatalogo(j['id']).isEmpty ? videoId : textoVideoaulasCatalogo(j['id']),
      videoId: videoId,
      titulo: textoVideoaulasCatalogo(j['titulo']),
      area: textoVideoaulasCatalogo(j['area']).isEmpty ? 'Fundamentos do Direito' : textoVideoaulasCatalogo(j['area']),
      ordem: inteiroVideoaulasCatalogo(j['ordem'] ?? j['numero']),
      duracaoSegundos: inteiroVideoaulasCatalogo(j['duracao_segundos'] ?? j['duracao_seg']),
      thumb: thumb,
      canal: textoVideoaulasCatalogo(j['canal']),
      // Nunca usar j['descricao']: é a descrição do YouTube.
      descricao: descricaoPropriaLimpa(j['sobre_aula']),
    );
  }
}

