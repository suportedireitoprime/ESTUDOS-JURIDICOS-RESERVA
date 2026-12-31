// Estrutura generica de progresso, ordem de Wesley em
// 2026-12-23.
//
// Banco, servico e folha generica para qualquer funcao do
// Estudos montar a estrutura completa primeiro e disparar o
// conteudo depois: percentual, concluida, favorito e
// aberturas moram na tabela estruturas_progresso_conta do
// Supabase Estudos, uma linha por pessoa, funcao e chave,
// RLS so do dono. O aparelho e reserva offline em
// SharedPreferences, nunca verdade unica. Em Alta vem da
// funcao estruturas_em_alta, soma de todos os usuarios so
// com agregado por chave, sem expor quem abriu. Item sem
// conteudo diz aguardando conteudo, nunca inventa item,
// progresso ou numero.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'registro_erros.dart' show registrarErroEstudos;
import 'tema_estudos.dart';

/// Um item da estrutura de uma funcao. [pronto] false e o
/// estado honesto de aguardando conteudo: o item aparece na
/// estrutura, mas nao abre.
class ItemEstruturaEstudos {
  const ItemEstruturaEstudos({
    required this.funcao,
    required this.chave,
    required this.titulo,
    this.subtitulo = '',
    this.pronto = false,
  });

  final String funcao;
  final String chave;
  final String titulo;
  final String subtitulo;
  final bool pronto;
}

/// Progresso da pessoa em um item da estrutura.
class ProgressoEstruturaEstudos {
  const ProgressoEstruturaEstudos({
    this.percentual = 0,
    this.concluida = false,
    this.favorito = false,
    this.aberturas = 0,
  });

  final int percentual;
  final bool concluida;
  final bool favorito;
  final int aberturas;
}

SupabaseClient? _clienteEstrutura() {
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

String? _uidEstrutura() {
  try {
    return _clienteEstrutura()?.auth.currentUser?.id;
  } catch (_) {
    return null;
  }
}

ProgressoEstruturaEstudos _progressoDaLinha(Map<dynamic, dynamic> linha) {
  return ProgressoEstruturaEstudos(
    percentual: ((linha['percentual'] as num?)?.toInt() ?? 0).clamp(0, 100),
    concluida: linha['concluida'] == true,
    favorito: linha['favorito'] == true,
    aberturas: (linha['aberturas'] as num?)?.toInt() ?? 0,
  );
}

String _chaveReserva(String funcao) => 'estruturas_progresso_$funcao';

Future<Map<String, ProgressoEstruturaEstudos>> _lerReserva(
  String funcao,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveReserva(funcao));
    if (bruto == null || bruto.isEmpty) return {};
    final mapa = jsonDecode(bruto);
    if (mapa is! Map) return {};
    return {
      for (final entrada in mapa.entries)
        if (entrada.value is Map)
          '${entrada.key}': _progressoDaLinha(entrada.value as Map),
    };
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'estrutura-progresso-reserva-ler');
    return {};
  }
}

Future<void> _gravarReserva(
  String funcao,
  Map<String, ProgressoEstruturaEstudos> progresso,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveReserva(funcao),
      jsonEncode({
        for (final entrada in progresso.entries)
          entrada.key: {
            'percentual': entrada.value.percentual,
            'concluida': entrada.value.concluida,
            'favorito': entrada.value.favorito,
            'aberturas': entrada.value.aberturas,
          },
      }),
    );
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'estrutura-progresso-reserva-gravar');
  }
}

/// Servico da estrutura generica: conta no Supabase Estudos
/// com reserva do aparelho. Sem sessao ou sem rede devolve
/// so o que a reserva tem, vazio honesto quando nao ha nada.
class ServicoEstruturaProgressoEstudos {
  /// Progresso da pessoa na [funcao], por chave do item. A
  /// conta manda quando responde, a reserva completa o que
  /// so existe no aparelho e recebe a copia mesclada.
  static Future<Map<String, ProgressoEstruturaEstudos>> ler(
    String funcao,
  ) async {
    final reserva = await _lerReserva(funcao);
    final cliente = _clienteEstrutura();
    final uid = _uidEstrutura();
    if (cliente == null || uid == null) return reserva;
    try {
      final linhas = await cliente
          .from('estruturas_progresso_conta')
          .select('chave,percentual,concluida,favorito,aberturas')
          .eq('user_id', uid)
          .eq('funcao', funcao)
          .limit(1000);
      final mesclado = <String, ProgressoEstruturaEstudos>{...reserva};
      for (final linha in linhas as List) {
        final mapa = linha as Map;
        mesclado['${mapa['chave']}'] = _progressoDaLinha(mapa);
      }
      unawaited(_gravarReserva(funcao, mesclado));
      return mesclado;
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'estrutura-progresso-ler-conta');
      return reserva;
    }
  }

  /// Registra percentual, concluida, favorito e abertura do
  /// item. Campo nulo mantem o valor atual, [abertura] soma
  /// 1 nas aberturas e marca o ultimo acesso. Grava na
  /// reserva sempre e na conta quando ha sessao e rede.
  static Future<void> registrar(
    String funcao,
    String chave, {
    int? percentual,
    bool? concluida,
    bool? favorito,
    bool abertura = false,
  }) async {
    final reserva = await _lerReserva(funcao);
    var atual = reserva[chave] ?? const ProgressoEstruturaEstudos();
    final cliente = _clienteEstrutura();
    final uid = _uidEstrutura();
    Map<dynamic, dynamic>? linhaConta;
    if (cliente != null && uid != null) {
      try {
        linhaConta = await cliente
            .from('estruturas_progresso_conta')
            .select('percentual,concluida,favorito,aberturas,ultimo_acesso_em')
            .eq('user_id', uid)
            .eq('funcao', funcao)
            .eq('chave', chave)
            .maybeSingle();
        if (linhaConta != null) atual = _progressoDaLinha(linhaConta);
      } catch (erro, pilha) {
        registrarErroEstudos(erro, pilha, 'estrutura-progresso-ler-item');
      }
    }
    final novoPercentual =
        (percentual ?? (concluida == true ? 100 : atual.percentual)).clamp(
          0,
          100,
        );
    final novo = ProgressoEstruturaEstudos(
      percentual: novoPercentual,
      concluida:
          concluida ??
          (percentual != null ? novoPercentual >= 100 : atual.concluida),
      favorito: favorito ?? atual.favorito,
      aberturas: atual.aberturas + (abertura ? 1 : 0),
    );
    reserva[chave] = novo;
    await _gravarReserva(funcao, reserva);
    if (cliente == null || uid == null) return;
    try {
      await cliente.from('estruturas_progresso_conta').upsert({
        'user_id': uid,
        'funcao': funcao,
        'chave': chave,
        'percentual': novo.percentual,
        'concluida': novo.concluida,
        'favorito': novo.favorito,
        'aberturas': novo.aberturas,
        'ultimo_acesso_em': abertura
            ? DateTime.now().toUtc().toIso8601String()
            : linhaConta?['ultimo_acesso_em'],
      }, onConflict: 'user_id,funcao,chave');
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'estrutura-progresso-gravar-conta');
    }
  }

  /// Em Alta da [funcao]: agregado de todos os usuarios por
  /// chave, com aberturas, pessoas, concluidas e favoritos,
  /// ja na ordem do banco. Sem sessao ou sem rede devolve
  /// lista vazia honesta, nunca numero inventado do aparelho.
  static Future<List<Map<String, dynamic>>> emAlta(String funcao) async {
    final cliente = _clienteEstrutura();
    if (cliente == null || _uidEstrutura() == null) return const [];
    try {
      final linhas = await cliente.rpc(
        'estruturas_em_alta',
        params: {'p_funcao': funcao},
      );
      return [
        for (final linha in linhas as List)
          {
            'chave': '${(linha as Map)['chave']}',
            'aberturas': (linha['aberturas'] as num?)?.toInt() ?? 0,
            'pessoas': (linha['pessoas'] as num?)?.toInt() ?? 0,
            'concluidas': (linha['concluidas'] as num?)?.toInt() ?? 0,
            'favoritos': (linha['favoritos'] as num?)?.toInt() ?? 0,
          },
      ];
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'estrutura-progresso-em-alta');
      return const [];
    }
  }
}

enum _FiltroEstrutura { todos, concluidos, favoritos }

String _semAcento(String texto) {
  const comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const semAcento = 'aaaaaeeeeiiiiooooouuuucn';
  final buffer = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    final posicao = comAcento.indexOf(letra);
    buffer.write(posicao >= 0 ? semAcento[posicao] : letra);
  }
  return buffer.toString();
}

/// Folha generica da estrutura de uma funcao, de baixo para
/// cima: busca propria, alternancia Todos, Concluidos e
/// Favoritos, barra de progresso geral e de cada item,
/// favorito de coracao e estado aguardando conteudo no item
/// que ainda nao esta pronto. Abrir item pronto registra a
/// abertura na conta e chama [onAbrir].
class FolhaEstruturaEstudos extends StatefulWidget {
  const FolhaEstruturaEstudos({
    super.key,
    required this.titulo,
    required this.funcao,
    required this.itens,
    this.onAbrir,
  });

  final String titulo;
  final String funcao;
  final List<ItemEstruturaEstudos> itens;
  final ValueChanged<ItemEstruturaEstudos>? onAbrir;

  @override
  State<FolhaEstruturaEstudos> createState() => _FolhaEstruturaEstudosState();
}

class _FolhaEstruturaEstudosState extends State<FolhaEstruturaEstudos> {
  final _buscaCtrl = TextEditingController();
  Map<String, ProgressoEstruturaEstudos> _progresso = const {};
  _FiltroEstrutura _filtro = _FiltroEstrutura.todos;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final progresso = await ServicoEstruturaProgressoEstudos.ler(widget.funcao);
    if (mounted) setState(() => _progresso = progresso);
  }

  ProgressoEstruturaEstudos _doItem(ItemEstruturaEstudos item) =>
      _progresso[item.chave] ?? const ProgressoEstruturaEstudos();

  int get _concluidos =>
      widget.itens.where((item) => _doItem(item).concluida).length;

  int get _percentualGeral {
    if (widget.itens.isEmpty) return 0;
    final soma = widget.itens.fold<int>(
      0,
      (total, item) => total + _doItem(item).percentual,
    );
    return (soma / widget.itens.length).round();
  }

  List<ItemEstruturaEstudos> get _visiveis {
    final busca = _semAcento(_busca.trim());
    return widget.itens.where((item) {
      final progresso = _doItem(item);
      final noFiltro = switch (_filtro) {
        _FiltroEstrutura.todos => true,
        _FiltroEstrutura.concluidos => progresso.concluida,
        _FiltroEstrutura.favoritos => progresso.favorito,
      };
      if (!noFiltro) return false;
      if (busca.isEmpty) return true;
      return _semAcento('${item.titulo} ${item.subtitulo} ${item.chave}')
          .contains(busca);
    }).toList();
  }

  Future<void> _alternarFavorito(ItemEstruturaEstudos item) async {
    final atual = _doItem(item);
    final novo = ProgressoEstruturaEstudos(
      percentual: atual.percentual,
      concluida: atual.concluida,
      favorito: !atual.favorito,
      aberturas: atual.aberturas,
    );
    setState(() => _progresso = {..._progresso, item.chave: novo});
    await ServicoEstruturaProgressoEstudos.registrar(
      widget.funcao,
      item.chave,
      favorito: novo.favorito,
    );
  }

  Future<void> _abrir(ItemEstruturaEstudos item) async {
    if (!item.pronto) return;
    final atual = _doItem(item);
    setState(
      () => _progresso = {
        ..._progresso,
        item.chave: ProgressoEstruturaEstudos(
          percentual: atual.percentual,
          concluida: atual.concluida,
          favorito: atual.favorito,
          aberturas: atual.aberturas + 1,
        ),
      },
    );
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        widget.funcao,
        item.chave,
        abertura: true,
      ),
    );
    widget.onAbrir?.call(item);
  }

  @override
  Widget build(BuildContext context) {
    final visiveis = _visiveis;
    return DraggableScrollableSheet(
      initialChildSize: .92,
      minChildSize: .5,
      maxChildSize: .97,
      expand: false,
      builder: (_, rolagem) => Container(
        key: Key('estrutura-folha-${widget.funcao}'),
        decoration: const BoxDecoration(
          color: Color(0xFF1F2126),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.titulo,
                    style: const TextStyle(
                      color: corTexto,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$_concluidos de ${widget.itens.length} concluídos',
                          key: const Key('estrutura-geral-rotulo'),
                          style: const TextStyle(
                            color: corMutedTexto,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      Text(
                        '$_percentualGeral%',
                        style: const TextStyle(
                          color: corTexto,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      key: const Key('estrutura-geral-barra'),
                      value: _percentualGeral / 100,
                      minHeight: 8,
                      backgroundColor: corMuted,
                      valueColor: const AlwaysStoppedAnimation(corPrincipal),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    key: const Key('estrutura-busca'),
                    controller: _buscaCtrl,
                    onChanged: (valor) => setState(() => _busca = valor),
                    style: const TextStyle(color: corTexto),
                    decoration: InputDecoration(
                      hintText: 'Buscar',
                      hintStyle: const TextStyle(color: corMutedTexto),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: corMutedTexto,
                      ),
                      filled: true,
                      fillColor: corSuperficieLista,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: corBordaLista),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: corBordaLista),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: corPrincipal),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chipFiltro(_FiltroEstrutura.todos, 'Todos'),
                      _chipFiltro(_FiltroEstrutura.concluidos, 'Concluídos'),
                      _chipFiltro(_FiltroEstrutura.favoritos, 'Favoritos'),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            Expanded(
              child: visiveis.isEmpty
                  ? ListView(
                      controller: rolagem,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: const [
                        Text(
                          'Nenhum item encontrado.',
                          key: Key('estrutura-vazio'),
                          style: TextStyle(color: corMutedTexto, height: 1.45),
                        ),
                      ],
                    )
                  : ListView.separated(
                      controller: rolagem,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                      itemCount: visiveis.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, indice) => _cartao(visiveis[indice]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipFiltro(_FiltroEstrutura filtro, String rotulo) {
    final selecionado = _filtro == filtro;
    return ChoiceChip(
      key: Key('estrutura-filtro-${filtro.name}'),
      label: Text(rotulo),
      selected: selecionado,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selecionado ? Colors.white : corMutedTexto,
        fontWeight: FontWeight.w400,
      ),
      backgroundColor: corSuperficieLista,
      selectedColor: corPrincipal,
      side: const BorderSide(color: corBordaLista),
      onSelected: (_) => setState(() => _filtro = filtro),
    );
  }

  Widget _cartao(ItemEstruturaEstudos item) {
    final progresso = _doItem(item);
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('estrutura-item-${item.chave}'),
        borderRadius: BorderRadius.circular(18),
        onTap: item.pronto ? () => _abrir(item) : null,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: corBordaLista),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.titulo,
                          style: TextStyle(
                            color: item.pronto ? corTexto : corMutedTexto,
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        if (item.subtitulo.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            item.subtitulo,
                            style: const TextStyle(
                              color: corMutedTexto,
                              height: 1.35,
                            ),
                          ),
                        ],
                        if (!item.pronto) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.hourglass_empty,
                                size: 15,
                                color: corMutedTexto,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Aguardando conteúdo',
                                key: Key('estrutura-aguardando-${item.chave}'),
                                style: const TextStyle(
                                  color: corMutedTexto,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (progresso.concluida)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Icon(
                        Icons.check_circle,
                        color: corVerdeVivo,
                        size: 22,
                      ),
                    ),
                  IconButton(
                    key: Key('estrutura-favorito-${item.chave}'),
                    tooltip: progresso.favorito ? 'Desfavoritar' : 'Favoritar',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      progresso.favorito
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: progresso.favorito ? corPrincipal : corMutedTexto,
                    ),
                    onPressed: () => _alternarFavorito(item),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        key: Key('estrutura-barra-${item.chave}'),
                        value: progresso.percentual / 100,
                        minHeight: 6,
                        backgroundColor: corMuted,
                        valueColor: AlwaysStoppedAnimation(
                          progresso.concluida ? corVerdeVivo : corPrincipal,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${progresso.percentual}%',
                    style: const TextStyle(
                      color: corMutedTexto,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
