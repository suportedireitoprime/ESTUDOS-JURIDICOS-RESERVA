// Jurisprudencia do Vade Mecum. Sumulas vivem na base unica
// public.sumulas do Supabase Estudos, com tribunal, tipo, situacao,
// fonte oficial e artigos relacionados. A lista pagina no servidor,
// sem corte escondido, e a busca tambem roda no servidor.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'motion_navegacao_estudos.dart';
import 'auth_config.dart';
import 'capa_lei.dart';
import 'design_vacatio.dart' show alturaPainelImagemEstudos;
import 'rolagem_fluida.dart'
    show
        AcoesFlutuantesVoltarPesquisarEstudos,
        BotaoVoltarTopoEstudos,
        subirEFocarBuscaEstudos;
import 'resumos_contagem_estudos.dart';
import 'rotas_deferred.dart';
import 'tema_estudos.dart'
    show
        leadingBotaoVoltarEstudos,
        larguraLeadingBotaoVoltarEstudos,
        BotaoVoltarEstudos,
        alturaCabecalhoFixoEstudos,
        corBordaLista,
        corSuperficieLista,
        iconeCabecalhoEstudos;

const _verde = Color(0xFF10B981);
const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);
const _paginaSumulas = 50;

String _txt(Object? v) => v?.toString().trim() ?? '';
int? _intOuNulo(Object? v) => v is num ? v.toInt() : int.tryParse(_txt(v));

/// Rotulo humano da situacao gravada na base unica.
String rotuloSituacaoSumula(String situacao) => switch (situacao) {
  'vigente' => 'Vigente',
  'cancelada' => 'Cancelada',
  'alterada' => 'Alterada e vigente',
  'superada' => 'Superada',
  'parcialmente_cancelada' => 'Parte cancelada',
  'pendente_publicacao' => 'Pendente de publicação',
  _ => situacao.isEmpty ? 'Sem situação' : situacao,
};

Color _corSituacao(String situacao) => switch (situacao) {
  'vigente' => const Color(0xFF34D399),
  'cancelada' => const Color(0xFFF87171),
  'alterada' => const Color(0xFFFBBF24),
  'superada' => const Color(0xFFFB923C),
  'parcialmente_cancelada' => const Color(0xFFFACC15),
  'pendente_publicacao' => const Color(0xFF38BDF8),
  _ => _muted,
};

/// Uma sumula da base unica, incluindo proposta vinculante ainda
/// sem numero final, caso da PSV 150.
class SumulaEstudos {
  const SumulaEstudos({
    required this.tribunal,
    required this.tipo,
    required this.numero,
    required this.numeroProposta,
    required this.titulo,
    required this.enunciado,
    required this.situacao,
    required this.observacao,
    required this.dataPublicacao,
    required this.referencia,
    required this.fonteUrl,
    required this.orgao,
    required this.ramo,
    required this.artigosRelacionados,
  });

  factory SumulaEstudos.fromMap(Map<String, dynamic> r) {
    final artigos = r['artigos_relacionados'];
    return SumulaEstudos(
      tribunal: _txt(r['tribunal']),
      tipo: _txt(r['tipo']).isEmpty ? 'sumula' : _txt(r['tipo']),
      numero: _intOuNulo(r['numero']),
      numeroProposta: _intOuNulo(r['numero_proposta']),
      titulo: _txt(r['titulo']),
      enunciado: _txt(r['enunciado']),
      situacao: _txt(r['situacao']).isEmpty ? 'vigente' : _txt(r['situacao']),
      observacao: _txt(r['observacao']),
      dataPublicacao: _txt(r['data_publicacao']),
      referencia: _txt(r['referencia']),
      fonteUrl: _txt(r['fonte_url']),
      orgao: _txt(r['orgao']),
      ramo: _txt(r['ramo']),
      artigosRelacionados: artigos is List
          ? artigos.map(_txt).where((a) => a.isNotEmpty).toList()
          : const [],
    );
  }

  final String tribunal;
  final String tipo;
  final int? numero;
  final int? numeroProposta;
  final String titulo;
  final String enunciado;
  final String situacao;
  final String observacao;
  final String dataPublicacao;
  final String referencia;
  final String fonteUrl;
  final String orgao;
  final String ramo;
  final List<String> artigosRelacionados;

  String get rotulo => switch (tipo) {
    'vinculante' => 'Súmula Vinculante ${numero ?? ''}'.trim(),
    'proposta_vinculante' =>
      'PSV ${numeroProposta ?? ''}, proposta aprovada'.trim(),
    _ => 'Súmula ${numero ?? ''} do $tribunal'.trim(),
  };

  String get meta => [
    rotuloSituacaoSumula(situacao),
    if (ramo.isNotEmpty) ramo,
    if (orgao.isNotEmpty) orgao,
  ].join(' · ');
}

class _Item {
  const _Item(this.titulo, this.corpo, this.meta);
  final String titulo;
  final String corpo;
  final String meta;
}

class _Colecao {
  const _Colecao(
    this.id,
    this.label,
    this.desc,
    this.tag,
    this.icone, {
    this.tribunal,
    this.tipos = const [],
    this.nomeCompleto = '',
    this.sigla = '',
    this.capaId = 'default',
    this.quantidade = 0,
    this.comAudio,
    this.cor = _verde,
  });
  final String id;
  final String label;
  final String desc;
  final String tag;
  final IconData icone;
  final String? tribunal;
  final List<String> tipos;
  final String nomeCompleto;
  final String sigla;
  final String capaId;

  /// Total da colecao. Reserva datada de 2026-12-22 ate a RPC
  /// sumulas_resumo_tribunais responder, a mesma contagem das
  /// Sumulas em audio, sem numero duplicado divergindo.
  final int quantidade;

  /// Sumulas com audio, da mesma RPC. Null sem resposta dela.
  final int? comAudio;
  final Color cor;
  bool get ehSumulas => id.startsWith('SUMULAS');

  _Colecao comResumo({required int total, required int comAudio}) => _Colecao(
    id,
    label,
    desc,
    tag,
    icone,
    tribunal: tribunal,
    tipos: tipos,
    nomeCompleto: nomeCompleto,
    sigla: sigla,
    capaId: capaId,
    quantidade: total,
    comAudio: comAudio,
    cor: cor,
  );
}

// Colecoes do Vade Mecum, organizadas por tribunal e tipo.
// Quantidade de sumulas e reserva datada de 2026-12-22, a RPC
// sumulas_resumo_tribunais substitui ao responder.
const _colecoes = <_Colecao>[
  // Ordem de importancia pedida por Mason em 2026-12-23:
  // Vinculantes, STF, STJ, TST, TSE e STM. A primeira tela so
  // lista estas categorias, sem alternancia e sem Todas.
  _Colecao(
    'SUMULAS_VINCULANTES',
    'Vinculantes',
    'Vinculantes para todo o Judiciário e Administração Pública',
    'STF · VINCULANTE',
    Icons.shield_outlined,
    tribunal: 'STF',
    tipos: ['vinculante', 'proposta_vinculante'],
    nomeCompleto: 'Súmulas Vinculantes',
    sigla: 'SV',
    capaId: 'cf88',
    quantidade: 64,
    cor: Color(0xFFE61942),
  ),
  _Colecao(
    'SUMULAS_STF',
    'STF',
    'Supremo Tribunal Federal, jurisprudência constitucional',
    'STF',
    Icons.account_balance_outlined,
    tribunal: 'STF',
    tipos: ['sumula'],
    nomeCompleto: 'Súmulas do STF',
    sigla: 'STF',
    capaId: 'cf88',
    quantidade: 736,
    cor: Color(0xFF10B981),
  ),
  _Colecao(
    'SUMULAS_STJ',
    'STJ',
    'Superior Tribunal de Justiça, uniformização infraconstitucional',
    'STJ',
    Icons.balance_outlined,
    tribunal: 'STJ',
    tipos: ['sumula'],
    nomeCompleto: 'Súmulas do STJ',
    sigla: 'STJ',
    capaId: 'cpc',
    quantidade: 676,
    cor: Color(0xFF2563EB),
  ),
  _Colecao(
    'SUMULAS_TST',
    'TST',
    'Tribunal Superior do Trabalho, Direito e Processo do Trabalho',
    'TST',
    Icons.work_outline,
    tribunal: 'TST',
    tipos: ['sumula'],
    nomeCompleto: 'Súmulas do TST',
    sigla: 'TST',
    capaId: 'clt',
    quantidade: 463,
    cor: Color(0xFFF97316),
  ),
  _Colecao(
    'SUMULAS_TSE',
    'TSE',
    'Tribunal Superior Eleitoral, Direito Eleitoral',
    'TSE',
    Icons.how_to_vote_outlined,
    tribunal: 'TSE',
    tipos: ['sumula'],
    nomeCompleto: 'Súmulas do TSE',
    sigla: 'TSE',
    capaId: 'ce',
    quantidade: 73,
    cor: Color(0xFF14B8A6),
  ),
  _Colecao(
    'SUMULAS_STM',
    'STM',
    'Superior Tribunal Militar, Direito Penal e Processual Militar',
    'STM',
    Icons.military_tech_outlined,
    tribunal: 'STM',
    tipos: ['sumula'],
    nomeCompleto: 'Súmulas do STM',
    sigla: 'STM',
    capaId: 'cpm',
    quantidade: 18,
    cor: Color(0xFF84CC16),
  ),
  _Colecao(
    'PRONTAS_STF',
    'Jurisprudências prontas, STF',
    'Coletâneas temáticas do Supremo Tribunal Federal',
    'STF · PRONTAS',
    Icons.gavel_outlined,
  ),
  _Colecao(
    'PRONTAS_STJ',
    'Jurisprudências prontas, STJ',
    'Coletâneas temáticas do Superior Tribunal de Justiça',
    'STJ · PRONTAS',
    Icons.gavel_outlined,
  ),
  _Colecao(
    'INFORMATIVOS_STJ',
    'Informativos do STJ',
    'Boletins periódicos com os principais julgados do STJ',
    'STJ · INFORMATIVOS',
    Icons.description_outlined,
  ),
  _Colecao(
    'INFORMATIVOS_STF',
    'Informativos do STF',
    'Boletins periódicos com os principais julgados do STF',
    'STF · INFORMATIVOS',
    Icons.description_outlined,
  ),
  _Colecao(
    'TESES_STJ',
    'Jurisprudência em Teses, STJ',
    'Teses consolidadas do STJ organizadas por edição e ramo do direito',
    'STJ · TESES',
    Icons.checklist_outlined,
  ),
  _Colecao(
    'TESES_STF',
    'Jurisprudência em Teses, STF',
    'Teses consolidadas do STF organizadas por edição e ramo do direito',
    'STF · TESES',
    Icons.checklist_outlined,
  ),
];

/// Colecoes com total e com audio da RPC
/// sumulas_resumo_tribunais. Sem linha na RPC, reserva datada.
List<_Colecao> _colecoesComResumo(
  Map<String, ResumoSumulasTribunalEstudos> resumo,
) => [
  for (final colecao in _colecoes)
    if (colecao.ehSumulas && colecao.tribunal != null)
      if (somarResumoSumulas(
            resumo,
            tribunal: colecao.tribunal!,
            tipos: colecao.tipos,
          )
          case final soma?)
        colecao.comResumo(total: soma.total, comAudio: soma.comAudio)
      else
        colecao
    else
      colecao,
];

/// Quantidade real de colecoes que o card Sumulas do Explorar
/// Catalogo mostra embaixo do titulo.
final quantidadeColecoesJurisprudencia = _colecoes.length;

/// Colecoes de sumulas visiveis no Vade Mecum, para teste e busca.
List<String> get rotulosColecoesSumulasEstudos =>
    _colecoes.where((c) => c.ehSumulas).map((c) => c.label).toList();

bool get _semSupabase => supabaseAnonKeyVacatio.isEmpty;

dynamic _filtroSumulas(
  dynamic query, {
  required _Colecao colecao,
  required String busca,
  required String situacao,
  required String tipo,
  required String tribunal,
  required String ramo,
}) {
  var q = query;
  final tribunalFinal = colecao.tribunal ?? tribunal;
  if (tribunalFinal.isNotEmpty) q = q.eq('tribunal', tribunalFinal);
  final tipos = tipo.isNotEmpty ? [tipo] : colecao.tipos;
  if (tipos.length == 1) {
    q = q.eq('tipo', tipos.first);
  } else if (tipos.length > 1) {
    q = q.inFilter('tipo', tipos);
  }
  if (situacao.isNotEmpty) q = q.eq('situacao', situacao);
  if (ramo.isNotEmpty) q = q.eq('ramo', ramo);
  final termo = busca.trim();
  if (termo.isNotEmpty) {
    final numero = int.tryParse(termo);
    if (numero != null) {
      q = q.or('numero.eq.$numero,numero_proposta.eq.$numero');
    } else {
      final seguro = termo
          .replaceAll('%', ' ')
          .replaceAll(',', ' ')
          .replaceAll('(', ' ')
          .replaceAll(')', ' ')
          .replaceAll('*', ' ')
          .trim();
      if (seguro.isNotEmpty) {
        q = q.or(
          'enunciado.ilike.%$seguro%,titulo.ilike.%$seguro%,'
          'ramo.ilike.%$seguro%,referencia.ilike.%$seguro%,'
          'observacao.ilike.%$seguro%,orgao.ilike.%$seguro%',
        );
      }
    }
  }
  return q;
}

Future<({List<SumulaEstudos> itens, int total})> _carregarPaginaSumulas({
  required _Colecao colecao,
  required int inicio,
  required String busca,
  required String situacao,
  required String tipo,
  required String tribunal,
  required String ramo,
}) async {
  if (_semSupabase) return (itens: <SumulaEstudos>[], total: 0);
  final db = Supabase.instance.client;
  final contagem = await _filtroSumulas(
    db.from('sumulas').select('id'),
    colecao: colecao,
    busca: busca,
    situacao: situacao,
    tipo: tipo,
    tribunal: tribunal,
    ramo: ramo,
  ).count(CountOption.exact).timeout(const Duration(seconds: 15));
  final data =
      await _filtroSumulas(
            db
                .from('sumulas')
                .select(
                  'tribunal,tipo,numero,numero_proposta,titulo,enunciado,situacao,'
                  'observacao,data_publicacao,referencia,fonte_url,orgao,ramo,'
                  'artigos_relacionados',
                ),
            colecao: colecao,
            busca: busca,
            situacao: situacao,
            tipo: tipo,
            tribunal: tribunal,
            ramo: ramo,
          )
          .order('tribunal', ascending: true)
          .order('tipo', ascending: true)
          .order('numero', ascending: true, nullsFirst: false)
          .order('numero_proposta', ascending: true, nullsFirst: false)
          .range(inicio, inicio + _paginaSumulas - 1)
          .timeout(const Duration(seconds: 15));
  final itens = (data as List)
      .cast<Map<String, dynamic>>()
      .map(SumulaEstudos.fromMap)
      .toList();
  return (itens: itens, total: contagem.count as int);
}

final _ramosColecaoCache = <String, List<String>>{};
final _ramosColecaoCacheEm = <String, DateTime>{};

Future<List<String>> _ramosDaColecao(_Colecao colecao) async {
  if (_semSupabase) return const [];
  // Ramos da colecao em cache de sessao com prazo: montar o
  // filtro varria a colecao inteira a cada abertura.
  final emCache = _ramosColecaoCache[colecao.id];
  final cacheEm = _ramosColecaoCacheEm[colecao.id];
  if (emCache != null &&
      cacheEm != null &&
      DateTime.now().difference(cacheEm) < const Duration(minutes: 30)) {
    return emCache;
  }
  final db = Supabase.instance.client;
  final ramos = <String>{};
  const passo = 1000;
  for (var inicio = 0; ; inicio += passo) {
    final data = await _filtroSumulas(
      db.from('sumulas').select('ramo'),
      colecao: colecao,
      busca: '',
      situacao: '',
      tipo: '',
      tribunal: '',
      ramo: '',
    ).range(inicio, inicio + passo - 1).timeout(const Duration(seconds: 15));
    final lote = (data as List).cast<Map<String, dynamic>>();
    for (final r in lote) {
      final ramo = _txt(r['ramo']);
      if (ramo.isNotEmpty) ramos.add(ramo);
    }
    if (lote.length < passo) break;
  }
  final lista = ramos.toList()..sort();
  _ramosColecaoCache[colecao.id] = lista;
  _ramosColecaoCacheEm[colecao.id] = DateTime.now();
  return lista;
}

/// Colecoes antigas de prontas, informativos e teses, paginando
/// ate acabar em vez de cortar em 300 ou 400.
final _colecaoCache = <String, List<_Item>>{};
final _colecaoCacheEm = <String, DateTime>{};

Future<List<_Item>> _carregarColecao(String id) async {
  if (_semSupabase) return [];
  final emCache = _colecaoCache[id];
  final cacheEm = _colecaoCacheEm[id];
  if (emCache != null &&
      cacheEm != null &&
      DateTime.now().difference(cacheEm) < const Duration(minutes: 10)) {
    return emCache;
  }
  final itens = await _carregarColecaoRede(id);
  _colecaoCache[id] = itens;
  _colecaoCacheEm[id] = DateTime.now();
  return itens;
}

Future<List<_Item>> _carregarColecaoRede(String id) async {
  final db = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> todas(
    String tabela,
    String colunas, {
    String? campoEq,
    String? valorEq,
    required String ordem,
    bool ascendente = true,
  }) async {
    final linhas = <Map<String, dynamic>>[];
    const passo = 400;
    for (var inicio = 0; ; inicio += passo) {
      var q = db.from(tabela).select(colunas);
      if (campoEq != null && valorEq != null) q = q.eq(campoEq, valorEq);
      final data = await q
          .order(ordem, ascending: ascendente)
          .range(inicio, inicio + passo - 1)
          .timeout(const Duration(seconds: 15));
      final lote = (data as List).cast<Map<String, dynamic>>();
      linhas.addAll(lote);
      if (lote.length < passo) break;
    }
    return linhas;
  }

  switch (id) {
    case 'PRONTAS_STF':
    case 'PRONTAS_STJ':
      final tribunal = id.endsWith('STF') ? 'STF' : 'STJ';
      final rows = await todas(
        'jurisprudencia_prontas',
        'titulo, ramo, assunto, query_url',
        campoEq: 'tribunal',
        valorEq: tribunal,
        ordem: 'ramo',
      );
      return rows
          .map(
            (r) => _Item(
              _txt(r['titulo']),
              _txt(r['assunto']).isEmpty ? _txt(r['ramo']) : _txt(r['assunto']),
              _txt(r['ramo']),
            ),
          )
          .toList();
    case 'INFORMATIVOS_STF':
    case 'INFORMATIVOS_STJ':
      final tabela = id.endsWith('STF')
          ? 'informativos_stf'
          : 'informativos_stj';
      final rows = await todas(
        tabela,
        // Sem inteiro_teor: texto integral de todos os
        // informativos so para subtitulo da lista.
        'edicao, processo, tema, ramo_direito, destaque',
        ordem: 'edicao',
        ascendente: false,
      );
      return rows
          .map(
            (r) => _Item(
              _txt(r['tema']).isEmpty
                  ? 'Informativo ${r['edicao']}'
                  : _txt(r['tema']),
              _txt(r['destaque']).isEmpty
                  ? _txt(r['processo'])
                  : _txt(r['destaque']),
              'Edição ${r['edicao']} · ${_txt(r['ramo_direito'])}',
            ),
          )
          .toList();
    case 'TESES_STF':
    case 'TESES_STJ':
      final tribunal = id.endsWith('STF') ? 'STF' : 'STJ';
      final rows = await todas(
        'jurisprudencia_teses_edicoes',
        'edicao, titulo, ramo, total_teses',
        campoEq: 'tribunal',
        valorEq: tribunal,
        ordem: 'edicao',
        ascendente: false,
      );
      return rows
          .map(
            (r) => _Item(
              'Edição ${r['edicao']}, ${_txt(r['titulo'])}',
              '${r['total_teses'] ?? 0} teses consolidadas nesta edição.',
              _txt(r['ramo']),
            ),
          )
          .toList();
  }
  return [];
}

/// Abre uma colecao de jurisprudencia pelo destino certo dela.
void _abrirColecaoJurisprudencia(
  BuildContext context,
  _Colecao c, {
  String busca = '',
}) {
  final Widget tela = switch (c.id) {
    'PRONTAS_STF' => const TelaPesquisasProntasListaDeferred(tribunal: 'STF'),
    'PRONTAS_STJ' => const TelaPesquisasProntasListaDeferred(tribunal: 'STJ'),
    'TESES_STF' => const TelaTesesTribunalDeferred(tribunal: 'STF'),
    'TESES_STJ' => const TelaTesesTribunalDeferred(tribunal: 'STJ'),
    _ when c.ehSumulas => _TelaSumulas(c, buscaInicial: busca),
    _ => _TelaColecao(c, buscaInicial: busca),
  };
  Navigator.push(context, MaterialPageRoute(builder: (_) => tela));
}

/// Folha das demais colecoes, linhas simples iguais a lista de
/// artigos, sem cartao grande nem selo empilhado.
void _abrirMaisColecoes(BuildContext context) {
  final outras = _colecoes.where((c) => !c.ehSumulas).toList();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF2E3036),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (contexto) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      maxChildSize: .96,
      builder: (contexto, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .35),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.gavel_outlined, color: _verde, size: 24),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Mais coleções',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: () => Navigator.of(contexto).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final c in outras)
            _linhaColecaoSimples(c, () {
              Navigator.of(contexto).pop();
              _abrirColecaoJurisprudencia(context, c);
            }),
        ],
      ),
    ),
  );
}

/// Linha simples de colecao, mesmo desenho da linha de artigo:
/// selo quadrado a esquerda, titulo e descricao, seta a direita.
Widget _linhaColecaoSimples(_Colecao c, VoidCallback aoTocar) => Container(
  constraints: const BoxConstraints(minHeight: 84),
  margin: const EdgeInsets.only(bottom: 8),
  decoration: BoxDecoration(
    color: corSuperficieLista.withValues(alpha: .7),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: Colors.white.withValues(alpha: .12)),
  ),
  child: InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: aoTocar,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          // Regra 387: icone da lista sem fundo atras, so a cor.
          SizedBox(
            width: 48,
            height: 48,
            child: Icon(c.icone, size: 26, color: c.cor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  c.quantidade > 0
                      ? c.comAudio == null
                            ? '${c.quantidade} súmulas · ${c.desc}'
                            : '${c.quantidade} súmulas · '
                                  '${c.comAudio} com áudio · ${c.desc}'
                      : c.desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, color: _muted),
        ],
      ),
    ),
  ),
);

/// Categorias de sumulas na ordem de importancia de Mason:
/// Vinculantes, STF, STJ, TST, TSE e STM. Sem alternancia e
/// sem Todas: tocar numa categoria abre direto a tela dela,
/// como uma lei aberta, com painel de foto e a lista embaixo.
class _CategoriasSumulas extends StatefulWidget {
  const _CategoriasSumulas({this.rolagem, this.aoAbrir});
  final ScrollController? rolagem;
  final void Function(_Colecao)? aoAbrir;

  @override
  State<_CategoriasSumulas> createState() => _CategoriasSumulasState();
}

class _CategoriasSumulasState extends State<_CategoriasSumulas> {
  List<_Colecao> _lista = _colecoes;

  @override
  void initState() {
    super.initState();
    carregarResumoSumulasTribunais().then((resumo) {
      if (!mounted || resumo.isEmpty) return;
      setState(() => _lista = _colecoesComResumo(resumo));
    });
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    return ListView(
      controller: widget.rolagem,
      padding: EdgeInsets.fromLTRB(margem, 12, margem, 32),
      children: [
        for (final c in _lista.where((c) => c.ehSumulas))
          _linhaColecaoSimples(
            c,
            () => widget.aoAbrir != null
                ? widget.aoAbrir!(c)
                : _abrirColecaoJurisprudencia(context, c),
          ),
      ],
    );
  }
}

/// Sumulas do Vade Mecum em folha de baixo para cima so com as
/// categorias, ordem de Mason em 2026-12-23.
Future<void> abrirSumulasFolhaEstudos(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF2E3036),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (contexto) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .72,
      maxChildSize: .96,
      minChildSize: .5,
      builder: (contexto, controller) => SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
              child: Row(
                children: [
                  const Icon(Icons.gavel_outlined, color: _verde, size: 24),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Súmulas',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Vinculantes, STF, STJ, TST, TSE e STM',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: _muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Mais coleções',
                    onPressed: () => _abrirMaisColecoes(contexto),
                    icon: const Icon(Icons.more_vert, color: Colors.white),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(contexto).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _CategoriasSumulas(
                rolagem: controller,
                aoAbrir: (c) {
                  Navigator.of(contexto).pop();
                  _abrirColecaoJurisprudencia(context, c);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Pagina das Sumulas: so as categorias, na ordem de
/// importancia, cada uma abrindo como uma lei.
class TelaJurisprudencia extends StatelessWidget {
  const TelaJurisprudencia({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _fundo,
    appBar: AppBar(
      leadingWidth: Navigator.canPop(context)
          ? larguraLeadingBotaoVoltarEstudos
          : null,
      leading: Navigator.canPop(context)
          ? leadingBotaoVoltarEstudos(
              onPressed: () => Navigator.maybePop(context),
            )
          : null,
      toolbarHeight: alturaCabecalhoFixoEstudos,
      backgroundColor: _fundo,
      iconTheme: const IconThemeData(
        color: Colors.white,
        size: iconeCabecalhoEstudos,
      ),
      title: const Text(
        'Súmulas',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Mais coleções',
          onPressed: () => _abrirMaisColecoes(context),
          icon: const Icon(Icons.more_vert, color: Colors.white),
        ),
      ],
    ),
    body: const _CategoriasSumulas(),
  );
}

/// Painel da categoria igual ao painel da lei aberta, como o
/// Codigo Penal: foto de capa, veu na cor da categoria, sigla
/// grande, nome e descricao, altura 250 e cantos de 32.
class _PainelCategoriaSumulas extends StatelessWidget {
  const _PainelCategoriaSumulas(this.colecao);
  final _Colecao colecao;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Container(
      height: alturaPainelImagemEstudos(context),
      decoration: const BoxDecoration(
        color: Color(0xFF050505),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CapaLeiVacatio(leiId: colecao.capaId, desktop: desktop),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color.lerp(
                      colecao.cor,
                      Colors.black,
                      .62,
                    )!.withValues(alpha: .94),
                    Color.lerp(
                      colecao.cor,
                      Colors.black,
                      .42,
                    )!.withValues(alpha: .74),
                    colecao.cor.withValues(alpha: .30),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 120,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colecao.cor.withValues(alpha: 0),
                    colecao.cor.withValues(alpha: .88),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BotaoVoltarEstudos(
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 260,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          colecao.sigla.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 36,
                            height: 1,
                            letterSpacing: 3,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          colecao.nomeCompleto.toUpperCase(),
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.25,
                            letterSpacing: .6,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: .9),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          colecao.comAudio == null
                              ? '${colecao.quantidade} súmulas · ${colecao.desc}'
                              : '${colecao.quantidade} súmulas · '
                                    '${colecao.comAudio} com áudio · '
                                    '${colecao.desc}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            color: Colors.white.withValues(alpha: .8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Categoria aberta como uma lei: painel com foto em cima e a
/// lista das sumulas dela embaixo, com busca e filtros.
class _TelaSumulas extends StatelessWidget {
  const _TelaSumulas(this.colecao, {this.buscaInicial = ''});
  final _Colecao colecao;
  final String buscaInicial;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _fundo,
    body: _ListaSumulasPadrao(
      colecao: colecao,
      buscaInicial: buscaInicial,
      painel: _PainelCategoriaSumulas(colecao),
    ),
  );
}

/// Lista padrao das sumulas da categoria aberta, igual a lista
/// de artigos da lei aberta: painel com foto rolando junto,
/// busca, contagem e linhas com selo de numero a esquerda.
class _ListaSumulasPadrao extends StatefulWidget {
  const _ListaSumulasPadrao({
    required this.colecao,
    this.buscaInicial = '',
    this.painel,
  });
  final _Colecao colecao;
  final String buscaInicial;
  final Widget? painel;
  @override
  State<_ListaSumulasPadrao> createState() => _ListaSumulasPadraoState();
}

class _ListaSumulasPadraoState extends State<_ListaSumulasPadrao> {
  final ScrollController _rolagem = ScrollController();
  late final TextEditingController _buscaCtrl = TextEditingController(
    text: widget.buscaInicial,
  );
  final FocusNode _buscaFoco = FocusNode();
  Timer? _debounce;
  List<SumulaEstudos> _itens = [];
  List<String> _ramos = [];
  int _total = 0;
  bool _carregando = true;
  bool _carregandoMais = false;
  Object? _erro;
  int _geracao = 0;
  String _situacao = '';
  String _ramo = '';

  bool get _temMais => _itens.length < _total;
  bool get _filtroAtivo =>
      _buscaCtrl.text.trim().isNotEmpty ||
      _situacao.isNotEmpty ||
      _ramo.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      if (_rolagem.position.extentAfter < 700) _mais();
    });
    _recarregar();
    _carregarRamos();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _rolagem.dispose();
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    super.dispose();
  }

  Future<void> _carregarRamos() async {
    try {
      final ramos = await _ramosDaColecao(widget.colecao);
      if (mounted) setState(() => _ramos = ramos);
    } catch (_) {
      // Filtro de ramo some sem derrubar a lista principal.
    }
  }

  Future<void> _recarregar() async {
    final geracao = ++_geracao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final pagina = await _carregarPaginaSumulas(
        colecao: widget.colecao,
        inicio: 0,
        busca: _buscaCtrl.text,
        situacao: _situacao,
        tipo: '',
        tribunal: '',
        ramo: _ramo,
      );
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _itens = pagina.itens;
        _total = pagina.total;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _erro = e;
        _carregando = false;
      });
    }
  }

  Future<void> _mais() async {
    if (_carregando || _carregandoMais || !_temMais || _erro != null) return;
    final geracao = _geracao;
    setState(() => _carregandoMais = true);
    try {
      final pagina = await _carregarPaginaSumulas(
        colecao: widget.colecao,
        inicio: _itens.length,
        busca: _buscaCtrl.text,
        situacao: _situacao,
        tipo: '',
        tribunal: '',
        ramo: _ramo,
      );
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _itens = [..._itens, ...pagina.itens];
        _total = pagina.total;
        _carregandoMais = false;
      });
    } catch (e) {
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _erro = e;
        _carregandoMais = false;
      });
    }
  }

  void _buscar(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _recarregar);
  }

  void _limpar() {
    _buscaCtrl.clear();
    setState(() {
      _situacao = '';
      _ramo = '';
    });
    _recarregar();
  }

  /// Situacao e ramo saem da fileira de chips e moram nesta folha
  /// de filtros, para a lista nascer limpa igual a de artigos.
  void _abrirFiltros() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (contexto) => StatefulBuilder(
        builder: (contexto, setFolha) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Filtros',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (_filtroAtivo)
                      TextButton(
                        onPressed: () {
                          _limpar();
                          setFolha(() {});
                        },
                        child: const Text('Limpar tudo'),
                      ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.of(contexto).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Situação',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip('Todas', _situacao.isEmpty, () {
                      setState(() => _situacao = '');
                      setFolha(() {});
                      _recarregar();
                    }),
                    for (final situacao in const [
                      'vigente',
                      'cancelada',
                      'alterada',
                      'superada',
                      'parcialmente_cancelada',
                      'pendente_publicacao',
                    ])
                      _chip(
                        rotuloSituacaoSumula(situacao),
                        _situacao == situacao,
                        () {
                          setState(() => _situacao = situacao);
                          setFolha(() {});
                          _recarregar();
                        },
                      ),
                  ],
                ),
                if (_ramos.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Ramo do Direito',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip('Todos', _ramo.isEmpty, () {
                        setState(() => _ramo = '');
                        setFolha(() {});
                        _recarregar();
                      }),
                      for (final ramo in _ramos)
                        _chip(ramo, _ramo == ramo, () {
                          setState(() => _ramo = ramo);
                          setFolha(() {});
                          _recarregar();
                        }),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    final filtroExtra = _situacao.isNotEmpty || _ramo.isNotEmpty;
    return Stack(
      children: [
        AtualizarLiquidoMotion(
          aoAtualizar: _recarregar,
          filho: CustomScrollView(
            controller: _rolagem,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (widget.painel != null)
                SliverToBoxAdapter(child: widget.painel),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margem, 14, margem, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _buscaCtrl,
                          focusNode: _buscaFoco,
                          style: const TextStyle(color: Colors.white),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Buscar número, tema, ramo ou artigo',
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.50),
                            ),
                            prefixIcon: const Icon(Icons.search, color: _muted),
                            suffixIcon: _buscaCtrl.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Limpar busca',
                                    onPressed: () {
                                      _buscaCtrl.clear();
                                      _recarregar();
                                    },
                                    icon: const Icon(
                                      Icons.close,
                                      color: _muted,
                                    ),
                                  ),
                            filled: true,
                            fillColor: corSuperficieLista,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onChanged: (v) {
                            setState(() {});
                            _buscar(v);
                          },
                          onSubmitted: (_) => _recarregar(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: 'Filtros de situação e ramo',
                        child: InkWell(
                          onTap: _abrirFiltros,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filtroExtra
                                  ? _verde.withValues(alpha: 0.28)
                                  : corSuperficieLista,
                              border: Border.all(
                                color: filtroExtra ? _verde : corBordaLista,
                              ),
                            ),
                            child: Icon(
                              Icons.tune,
                              color: filtroExtra
                                  ? const Color(0xFF6EE7B7)
                                  : Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margem, 4, margem, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _carregando
                              ? 'Carregando súmulas...'
                              : '$_total ${_total == 1 ? 'súmula' : 'súmulas'}',
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      if (_filtroAtivo)
                        TextButton(
                          onPressed: _limpar,
                          child: const Text('Limpar filtros'),
                        ),
                    ],
                  ),
                ),
              ),
              _corpoSliver(margem),
            ],
          ),
        ),
        AcoesFlutuantesVoltarPesquisarEstudos(
          rolagem: _rolagem,
          cor: widget.colecao.cor,
          placeholder: 'Buscar número, tema, ramo ou artigo',
          chavePrefixo: 'sumulas-vade',
          onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
        ),
        BotaoVoltarTopoEstudos(
          rolagem: _rolagem,
          cor: widget.colecao.cor,
          chaveBotao: const Key('voltar-topo-sumulas'),
        ),
      ],
    );
  }

  Widget _chip(String rotulo, bool ativo, VoidCallback aoTocar) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(rotulo),
      selected: ativo,
      onSelected: (_) => aoTocar(),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: ativo ? const Color(0xFF06231A) : Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w400,
      ),
      selectedColor: const Color(0xFF6EE7B7),
      backgroundColor: corSuperficieLista,
      side: const BorderSide(color: corBordaLista),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
  );

  Widget _corpoSliver(double margem) {
    if (_carregando) {
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: margem),
        sliver: SliverList.list(
          children: [
            EsqueletoBrilhoMotion(
              carregando: true,
              corBase: corSuperficieLista,
              filho: const SizedBox.shrink(),
              esqueleto: Column(
                children: [
                  for (var i = 0; i < 5; i++)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: CaixaEsqueletoMotion(altura: 84, raio: 18),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (_erro != null && _itens.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, color: _muted, size: 40),
                const SizedBox(height: 12),
                const Text(
                  'Não consegui carregar as súmulas agora.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Confira a conexão e tente de novo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted),
                ),
                const SizedBox(height: 16),
                BotaoMagneticoMotion(
                  aoTocar: _recarregar,
                  alcance: 6,
                  preenchimento: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  rotuloSemantico: 'Tentar de novo',
                  filho: const Text(
                    'Tentar de novo',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_itens.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Nenhuma súmula encontrada com esses filtros.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted),
            ),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(margem, 0, margem, 70),
      sliver: SliverList.builder(
        itemCount: _itens.length + (_temMais || _erro != null ? 1 : 0),
        itemBuilder: (context, i) {
          if (i == _itens.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: _erro != null
                    ? BotaoMagneticoMotion(
                        aoTocar: _mais,
                        alcance: 6,
                        preenchimento: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        rotuloSemantico: 'Tentar carregar mais',
                        filho: const Text(
                          'Tentar carregar mais',
                          style: TextStyle(color: Colors.white),
                        ),
                      )
                    : const CarregandoGotasMotion(tamanho: 44, cor: _verde),
              ),
            );
          }
          return _cartaoSumula(_itens[i]);
        },
      ),
    );
  }

  /// Linha da sumula no mesmo desenho da linha de artigo da lei
  /// aberta: selo de numero a esquerda, rotulo em negrito com o
  /// enunciado ao lado e a situacao embaixo, sem selo empilhado.
  Widget _cartaoSumula(SumulaEstudos s) {
    final cor = _corSituacao(s.situacao);
    final numero = s.numero ?? s.numeroProposta;
    final seloTopo = numero == null ? 'PSV' : '$numero';
    final seloBaixo = switch (s.tipo) {
      'vinculante' => 'VINC',
      'proposta_vinculante' => 'PSV',
      _ => s.tribunal,
    };
    return Semantics(
      button: true,
      label: '${s.rotulo}, ${rotuloSituacaoSumula(s.situacao)}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 84),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: corSuperficieLista.withValues(alpha: .7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: .12)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _detalhe(s),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF065F46), Color(0xFF10B981)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            seloTopo,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        seloBaixo,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 8,
                          height: 1,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: .85),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.375,
                            fontWeight: FontWeight.w400,
                            color: _muted,
                          ),
                          children: [
                            TextSpan(
                              text: s.rotulo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                            const TextSpan(text: '  —  '),
                            TextSpan(text: s.enunciado),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          rotuloSituacaoSumula(s.situacao),
                          if (s.ramo.isNotEmpty) s.ramo,
                          if (s.artigosRelacionados.isNotEmpty)
                            s.artigosRelacionados.first,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: cor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: _muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _selo(String texto, Color cor) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      texto,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: cor),
    ),
  );

  void _detalhe(SumulaEstudos s) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corSuperficieLista,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (contexto) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(contexto).height * 0.86,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 40),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _selo(s.tribunal, const Color(0xFF6EE7B7)),
                  _selo(
                    rotuloSituacaoSumula(s.situacao),
                    _corSituacao(s.situacao),
                  ),
                  if (s.ramo.isNotEmpty) _selo(s.ramo, Colors.white70),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.rotulo,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              if (s.titulo.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  s.titulo,
                  style: const TextStyle(fontSize: 15, color: _verde),
                ),
              ],
              const SizedBox(height: 18),
              SelectableText(
                s.enunciado,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.65,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
              if (s.artigosRelacionados.isNotEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'Artigos relacionados',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final a in s.artigosRelacionados)
                      _selo(a, const Color(0xFFFACC15)),
                  ],
                ),
              ],
              const SizedBox(height: 22),
              if (s.observacao.isNotEmpty)
                _linhaDetalhe('Situação e observação', s.observacao),
              if (s.orgao.isNotEmpty) _linhaDetalhe('Órgão', s.orgao),
              if (s.dataPublicacao.isNotEmpty)
                _linhaDetalhe('Publicação', s.dataPublicacao),
              if (s.referencia.isNotEmpty)
                _linhaDetalhe('Referência', s.referencia),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: '${s.rotulo}\n\n${s.enunciado}'),
                      );
                      if (contexto.mounted) {
                        ScaffoldMessenger.of(contexto).showSnackBar(
                          const SnackBar(content: Text('Súmula copiada')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copiar'),
                  ),
                  if (s.fonteUrl.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final uri = Uri.tryParse(s.fonteUrl);
                        if (uri != null) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Fonte oficial'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linhaDetalhe(String rotulo, String valor) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6EE7B7),
          ),
        ),
        const SizedBox(height: 4),
        SelectableText(
          valor,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Colors.white.withValues(alpha: 0.82),
          ),
        ),
      ],
    ),
  );
}

class _TelaColecao extends StatefulWidget {
  const _TelaColecao(this.colecao, {this.buscaInicial = ''});
  final _Colecao colecao;
  final String buscaInicial;
  @override
  State<_TelaColecao> createState() => _TelaColecaoState();
}

class _TelaColecaoState extends State<_TelaColecao> {
  late Future<List<_Item>> _futuro = _carregarColecao(widget.colecao.id);
  late String _busca = widget.buscaInicial;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _fundo,
    appBar: AppBar(
      leadingWidth: Navigator.canPop(context)
          ? larguraLeadingBotaoVoltarEstudos
          : null,
      leading: Navigator.canPop(context)
          ? leadingBotaoVoltarEstudos(
              onPressed: () => Navigator.maybePop(context),
            )
          : null,
      toolbarHeight: alturaCabecalhoFixoEstudos,
      backgroundColor: _fundo,
      iconTheme: const IconThemeData(
        color: Colors.white,
        size: iconeCabecalhoEstudos,
      ),
      title: Text(
        widget.colecao.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 17),
      ),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 14),
          child: TextField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Buscar nesta coleção',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.50)),
              prefixIcon: const Icon(Icons.search, color: _muted),
              filled: true,
              fillColor: corSuperficieLista,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => _busca = v),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<_Item>>(
            future: _futuro,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    for (var i = 0; i < 5; i++)
                      Container(
                        height: 96,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: corSuperficieLista,
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                  ],
                );
              }
              if (snap.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Esta coleção ainda não retornou da base.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () => setState(
                            () => _futuro = _carregarColecao(widget.colecao.id),
                          ),
                          child: const Text('Tentar de novo'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final q = _busca.trim().toLowerCase();
              final itens = (snap.data ?? [])
                  .where(
                    (i) =>
                        q.isEmpty ||
                        i.titulo.toLowerCase().contains(q) ||
                        i.corpo.toLowerCase().contains(q) ||
                        i.meta.toLowerCase().contains(q),
                  )
                  .toList();
              if (itens.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Nenhum item retornou da base agora nesta coleção.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _muted),
                    ),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 60),
                itemCount: itens.length,
                itemBuilder: (context, i) {
                  final item = itens[i];
                  return InkWell(
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: corSuperficieLista,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                      builder: (contextoFolha) => SizedBox(
                        height: MediaQuery.sizeOf(contextoFolha).height * 0.82,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                          children: [
                            Text(
                              item.meta,
                              style: const TextStyle(
                                fontSize: 11,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6EE7B7),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.titulo,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SelectableText(
                              item.corpo,
                              style: TextStyle(
                                fontSize: 15.5,
                                height: 1.65,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: corSuperficieLista,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: corBordaLista),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.titulo,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                          if (item.meta.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.meta,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _verde,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            item.corpo,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
