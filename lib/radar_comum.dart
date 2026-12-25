// Base visual comum das telas do Radar, nas cores e medidas do
// Aplicativo real: fundo escuro, cartao, borda suave, principal vermelho
// e os acentos roxo, azul, verde e ambar das tags do Radar 360.
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cabecalho_pagina_vacatio.dart';
import 'main.dart'
    show
        corBorda,
        corCard,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto;

const corRoxoRadar = Color(0xFFA855F7);
const corRoxoForteRadar = Color(0xFF9333EA);
const corAzulRadar = Color(0xFF60A5FA);
const corVerdeRadar = Color(0xFF34D399);
const corAmbarRadar = Color(0xFFFBBF24);
const corRosaRadar = Color(0xFFFB7185);
const corIndigoRadar = Color(0xFF818CF8);

Future<void> abrirUrlRadar(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Coluna central com a largura maxima do real, max-w-3xl ou max-w-5xl.
class ConteudoRadar extends StatelessWidget {
  const ConteudoRadar({
    super.key,
    required this.children,
    this.larguraMaxima = 768,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 112),
  });
  final List<Widget> children;
  final double larguraMaxima;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: padding,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: larguraMaxima),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

/// Tela com PageHeader fixo do real e corpo rolavel.
class TelaBaseRadar extends StatelessWidget {
  const TelaBaseRadar({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.corpo,
    this.onVoltar,
    this.acaoDireita,
    this.cabecalhoExtra,
  });
  final String titulo;
  final String subtitulo;
  final Widget corpo;
  final VoidCallback? onVoltar;
  final Widget? acaoDireita;

  /// Faixa sob o cabecalho, como o gradiente roxo do Radar 360 e o
  /// gradiente vermelho da resenha, que rola junto no real.
  final Widget? cabecalhoExtra;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corFundo,
      body: Column(
        children: [
          CabecalhoPaginaVacatio(
            titulo: titulo,
            subtitulo: subtitulo,
            onVoltar: onVoltar ?? () => Navigator.maybePop(context),
            acaoDireita: acaoDireita,
          ),
          if (cabecalhoExtra != null) cabecalhoExtra!,
          Expanded(child: corpo),
        ],
      ),
    );
  }
}

class BotaoIconeRadar extends StatelessWidget {
  const BotaoIconeRadar({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.onTap,
    this.ativo = false,
    this.habilitado = true,
  });
  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;
  final bool ativo;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: rotulo,
      child: Material(
        color: ativo ? corPrincipal : corMuted,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: habilitado ? onTap : null,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icone,
              size: 16,
              color: ativo
                  ? Colors.white
                  : corMutedTexto.withValues(alpha: habilitado ? 1 : .5),
            ),
          ),
        ),
      ),
    );
  }
}

class CartaoRadar extends StatelessWidget {
  const CartaoRadar({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.corFundoCartao,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? corFundoCartao;

  @override
  Widget build(BuildContext context) {
    final conteudo = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: corFundoCartao ?? corCard.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      child: child,
    );
    if (onTap == null) return conteudo;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: conteudo,
      ),
    );
  }
}

class TagRadar extends StatelessWidget {
  const TagRadar({
    super.key,
    required this.texto,
    required this.cor,
    this.icone,
    this.maiusculas = false,
  });
  final String texto;
  final Color cor;
  final IconData? icone;
  final bool maiusculas;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: cor.withValues(alpha: .35)),
      ),
      // Largura finita (Wrap, coluna): rotulo quebra em vez de
      // estourar a linha. Largura livre (linha rolavel): tamanho
      // natural, sem Flexible, que exige largura limitada.
      child: LayoutBuilder(
        builder: (context, caixa) {
          final rotulo = Text(
            maiusculas ? texto.toUpperCase() : texto,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: maiusculas ? .6 : 0,
              color: cor,
            ),
          );
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone != null) ...[
                Icon(icone, size: 12, color: cor),
                const SizedBox(width: 4),
              ],
              if (caixa.maxWidth.isFinite)
                Flexible(fit: FlexFit.loose, child: rotulo)
              else
                rotulo,
            ],
          );
        },
      ),
    );
  }
}

class ChipFiltroRadar extends StatelessWidget {
  const ChipFiltroRadar({
    super.key,
    required this.texto,
    required this.ativo,
    required this.onTap,
    this.corAtivo = corPrincipal,
    this.corTextoInativo = corMutedTexto,
    this.icone,
    this.contagem,
    this.raio = 12,
    this.fonte = 12,
  });
  final String texto;
  final bool ativo;
  final VoidCallback onTap;
  final Color corAtivo;
  final Color corTextoInativo;
  final IconData? icone;
  final int? contagem;
  final double raio;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ativo ? corAtivo : corCard.withValues(alpha: .7),
      borderRadius: BorderRadius.circular(raio),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(raio),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(raio),
            border: Border.all(
              color: ativo ? corAtivo : Colors.white.withValues(alpha: .10),
            ),
          ),
          // Build 176 erro 2: chip longo (Emenda Constitucional)
          // estourava 24px, e 159px com fonte ampliada. Em largura
          // finita o rotulo quebra em ate 2 linhas com Flexible
          // solto, sem forcar o chip a largura toda do Wrap e sem
          // perder a contagem. Na linha rolavel a largura e livre,
          // entao vai o texto natural, sem Flexible.
          child: LayoutBuilder(
            builder: (context, caixa) {
              final rotulo = Text(
                texto,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: fonte,
                  fontWeight: FontWeight.w400,
                  color: ativo ? Colors.white : corTextoInativo,
                ),
              );
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icone != null) ...[
                    Icon(
                      icone,
                      size: 14,
                      color: ativo ? Colors.white : corTextoInativo,
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (caixa.maxWidth.isFinite)
                    Flexible(fit: FlexFit.loose, child: rotulo)
                  else
                    rotulo,
                  if (contagem != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .3),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$contagem',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class LinhaChipsRadar extends StatelessWidget {
  const LinhaChipsRadar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            children[i],
          ],
        ],
      ),
    );
  }
}

class CampoBuscaRadar extends StatelessWidget {
  const CampoBuscaRadar({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
    this.altura = 44,
  });
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final double altura;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: altura,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, color: corTexto),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 13,
            color: corMutedTexto.withValues(alpha: .7),
          ),
          prefixIcon: const Icon(Icons.search, size: 16, color: corMutedTexto),
          filled: true,
          fillColor: corCard.withValues(alpha: .6),
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: corBorda),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: corBorda),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: corRoxoRadar),
          ),
        ),
      ),
    );
  }
}

class AvatarRadar extends StatelessWidget {
  const AvatarRadar({
    super.key,
    required this.nome,
    this.fotoUrl = '',
    this.tamanho = 40,
  });
  final String nome;
  final String fotoUrl;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final iniciais = nome.trim().length >= 2
        ? nome.trim().substring(0, 2).toUpperCase()
        : '?';
    final reserva = Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: corPrincipal.withValues(alpha: .12),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        iniciais,
        style: TextStyle(
          fontSize: tamanho * .32,
          fontWeight: FontWeight.w400,
          color: corPrincipal,
        ),
      ),
    );
    if (!fotoUrl.startsWith('http')) return reserva;
    return ClipOval(
      child: Image.network(
        fotoUrl,
        width: tamanho,
        height: tamanho,
        cacheWidth:
            (tamanho * MediaQuery.devicePixelRatioOf(context)).round(),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => reserva,
        loadingBuilder: (_, child, progresso) =>
            progresso == null ? child : reserva,
      ),
    );
  }
}

/// Carregando do real sem spinner solto: barras do tamanho dos cartoes.
class CarregandoRadar extends StatelessWidget {
  const CarregandoRadar({super.key, this.texto, this.barras = 4});
  final String? texto;
  final int barras;

  @override
  Widget build(BuildContext context) {
    final coluna = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (texto != null) ...[
          const SizedBox(height: 24),
          Text(
            texto!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: corMutedTexto),
          ),
          const SizedBox(height: 16),
        ],
        for (var i = 0; i < barras; i++)
          Container(
            height: 76,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .05),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
      ],
    );
    // Build 176 erro 2: em area curta (Expanded com 95px livres)
    // as barras fixas estouravam 335px embaixo. Com altura finita
    // a coluna rola dentro da area; dentro de lista, onde a
    // altura e livre, vai a coluna direta, sem rolagem aninhada.
    return LayoutBuilder(
      builder: (context, caixa) => caixa.maxHeight.isFinite
          ? SingleChildScrollView(child: coluna)
          : coluna,
    );
  }
}

class VazioRadar extends StatelessWidget {
  const VazioRadar({super.key, required this.texto, this.icone});
  final String texto;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          if (icone != null) ...[
            Icon(icone, size: 32, color: corMutedTexto),
            const SizedBox(height: 12),
          ],
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: corMutedTexto),
          ),
        ],
      ),
    );
  }
}

/// Voltar em texto dos paineis internos do real.
class VoltarTextoRadar extends StatelessWidget {
  const VoltarTextoRadar({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: corPrincipal,
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 36),
        ),
        icon: const Icon(Icons.arrow_back, size: 16),
        label: const Text('Voltar', style: TextStyle(fontSize: 14)),
      ),
    );
  }
}

void empurrarRadar(BuildContext context, Widget tela) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => tela));
}
