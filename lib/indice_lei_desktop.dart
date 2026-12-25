import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'artigo_texto_vacatio.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'google_servicos.dart';
import 'google_leitura.dart';
import 'google_lugares.dart';
import 'videoaula_artigo.dart';
import 'busca_buraco_negro.dart';
import 'busca_universal.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'compartilhado.dart';
import 'explorar.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_promo.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'notificacoes_central.dart';
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';
import 'main.dart';
import 'rotas_deferred.dart';


/// Indice esquerdo da lei aberta no desktop, convertido do chaptersPanel
/// real de CategoriaLegislacao: Capítulos (total), filtro de titulo ou
/// capitulo, titulo em caixa alta na cor clara, item de 96px com tag,
/// nome em 2 linhas, faixa de artigos em vermelho e chevron. No Vacatio
/// real essa lateral ocupa a esquerda inteira e a navegacao padrao some.
class ItemIndiceLei {
  const ItemIndiceLei(this.tag, this.nome, this.faixa, this.indiceBase);
  final String tag, nome, faixa;
  final int indiceBase;
}

class _GrupoIndiceLei {
  _GrupoIndiceLei(this.titulo);
  final String titulo;
  final List<ItemIndiceLei> itens = [];
}

List<_GrupoIndiceLei> _gruposIndiceLei(List<Artigo> base) {
  final grupos = <_GrupoIndiceLei>[];
  var grupo = _GrupoIndiceLei('');
  grupos.add(grupo);
  String? tagSegmento;
  var nomeSegmento = '';
  var inicioSegmento = 0;
  var artigosSegmento = <Artigo>[];

  void fecharSegmento() {
    if (tagSegmento == null && artigosSegmento.isEmpty) return;
    final faixa = artigosSegmento.isEmpty
        ? ''
        : artigosSegmento.length == 1
            ? rotuloArtigoVacatio(artigosSegmento.first.numero)
            : 'Arts. ${seloArtigoVacatio(artigosSegmento.first.numero)} a '
                '${seloArtigoVacatio(artigosSegmento.last.numero)}';
    grupo.itens.add(
        ItemIndiceLei(tagSegmento ?? '', nomeSegmento, faixa, inicioSegmento));
    tagSegmento = null;
    nomeSegmento = '';
    artigosSegmento = <Artigo>[];
  }

  for (var i = 0; i < base.length; i++) {
    final a = base[i];
    if (!a.numero.startsWith('Art.')) {
      final cabeca = a.numero.toUpperCase();
      final linhas = a.texto
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final nome = linhas.length > 1 ? linhas.sublist(1).join(' ') : '';
      final ehTitulo =
          RegExp(r'^(PARTE|LIVRO|T[ÍI]TULO)\b').hasMatch(cabeca);
      fecharSegmento();
      if (ehTitulo) {
        grupo = _GrupoIndiceLei(nome.isEmpty ? cabeca : '$cabeca · $nome');
        grupos.add(grupo);
      }
      tagSegmento = cabeca;
      nomeSegmento = nome;
      inicioSegmento = i;
    } else {
      if (tagSegmento == null && artigosSegmento.isEmpty) {
        inicioSegmento = i;
        nomeSegmento = 'Artigos';
      }
      artigosSegmento.add(a);
    }
  }
  fecharSegmento();
  return grupos.where((g) => g.itens.isNotEmpty).toList();
}

class PainelTitulosLei extends StatefulWidget {
  const PainelTitulosLei(
      {required this.base,
      required this.corLei,
      required this.largura,
      required this.onIr});
  final List<Artigo> base;
  final Color corLei;
  final double largura;
  final void Function(ItemIndiceLei item) onIr;
  @override
  State<PainelTitulosLei> createState() => PainelTitulosLeiState();
}

class PainelTitulosLeiState extends State<PainelTitulosLei> {
  String _filtro = '';
  int? _ativo;

  @override
  Widget build(BuildContext context) {
    final grupos = _gruposIndiceLei(widget.base);
    final total = grupos.fold<int>(0, (s, g) => s + g.itens.length);
    final termos = normalizarBuscaLei(_filtro)
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    var filtrados = 0;
    final visiveis = <_GrupoIndiceLei>[];
    for (final g in grupos) {
      final itens = g.itens.where((item) {
        if (termos.isEmpty) return true;
        final texto = normalizarBuscaLei(
            '${g.titulo} ${item.tag} ${item.nome} ${item.faixa}');
        final casa = termos.every(texto.contains);
        if (casa) filtrados++;
        return casa || _ativo == item.indiceBase;
      }).toList();
      if (itens.isNotEmpty) {
        visiveis.add(_GrupoIndiceLei(g.titulo)..itens.addAll(itens));
      }
    }
    // Lista preguiçosa: só os capítulos visíveis são construídos.
    final entradas = <(String, ItemIndiceLei?)>[];
    for (final grupo in visiveis) {
      if (grupo.titulo.isNotEmpty) entradas.add((grupo.titulo, null));
      for (final item in grupo.itens) {
        entradas.add(('', item));
      }
    }
    return Container(
      width: widget.largura,
      decoration: const BoxDecoration(
        color: corCard,
        border: Border(right: BorderSide(color: corBorda)),
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0x12FFFFFF)))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('CAPÍTULOS ($total)',
                  style: const TextStyle(
                      fontFamily: 'Barlow',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.76,
                      color: corMutedTexto)),
              if (termos.isNotEmpty)
                Text('$filtrados de $total',
                    style: const TextStyle(
                        fontFamily: 'Barlow',
                        fontSize: 11,
                        color: corMutedTexto)),
            ]),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _filtro = v),
              style: const TextStyle(
                  fontFamily: 'Barlow', fontSize: 13, color: corTexto),
              decoration: InputDecoration(
                hintText: 'Filtrar título ou capítulo...',
                hintStyle: const TextStyle(
                    fontFamily: 'Barlow', fontSize: 13, color: corMutedTexto),
                prefixIcon:
                    const Icon(Icons.search, size: 16, color: corMutedTexto),
                filled: true,
                fillColor: const Color(0x0AFFFFFF),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: Color(0x1AFFFFFF))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: corPrincipal)),
              ),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            itemCount: entradas.isEmpty
                ? (termos.isNotEmpty && filtrados == 0 ? 1 : 0)
                : entradas.length,
            itemBuilder: (context, indice) {
              if (entradas.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Nenhum capítulo com esse filtro.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 13,
                          color: corMutedTexto)),
                );
              }
              final (tituloGrupo, item) = entradas[indice];
              if (item == null) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
                  child: Text(tituloGrupo.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 11,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.32,
                          color: corPrincipalClara)),
                );
              }
              return InkWell(
                    onTap: () {
                      setState(() => _ativo = item.indiceBase);
                      widget.onIr(item);
                    },
                    child: Container(
                      height: 96,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: _ativo == item.indiceBase
                            ? corPrincipal.withValues(alpha: .15)
                            : Colors.transparent,
                        border: Border(
                          left: BorderSide(
                              color: _ativo == item.indiceBase
                                  ? widget.corLei
                                  : Colors.transparent,
                              width: 3),
                          bottom:
                              const BorderSide(color: Color(0x1AFFFFFF)),
                        ),
                      ),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.tag.isNotEmpty)
                              Text(item.tag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontFamily: 'Barlow',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.4,
                                      color: corTexto)),
                            const SizedBox(height: 4),
                            Text(item.nome,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontFamily: 'Barlow',
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: _ativo == item.indiceBase
                                        ? FontWeight.w400
                                        : FontWeight.w400,
                                    color: _ativo == item.indiceBase
                                        ? Colors.white
                                        : corTexto.withValues(alpha: .75))),
                            const Spacer(),
                            Row(children: [
                              Expanded(
                                child: Text(item.faixa,
                                    style: const TextStyle(
                                        fontFamily: 'Barlow',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: Color(0xFFF87171))),
                              ),
                              Icon(Icons.chevron_right,
                                  size: 16,
                                  color: _ativo == item.indiceBase
                                      ? corPrincipal
                                      : corMutedTexto),
                            ]),
                          ]),
                    ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
