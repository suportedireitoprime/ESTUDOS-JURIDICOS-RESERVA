import 'package:flutter/painting.dart' show WebHtmlElementStrategy;
import 'package:material_ui/material_ui.dart';

/// Foto da pessoa, componente unico regra 538. Erro corrigido em
/// 2026-12-23: o Menu desenhava a foto como DecorationImage sem
/// reserva de erro, entao URL presente mas imagem nao desenhada no
/// preview web virava circulo vazio escuro, mesmo com a foto certa
/// no banco. Aqui Image.network com webHtmlElementStrategy fallback,
/// igual ao feed e as notificacoes regra 535, e reserva com iniciais
/// enquanto carrega, se falhar e se nao houver foto.
class FotoPessoaEstudos extends StatelessWidget {
  const FotoPessoaEstudos({
    super.key,
    required this.nome,
    this.email = '',
    this.fotoUrl,
    this.tamanho = 56,
    this.corFundo = const Color(0x26E61942),
    this.corBorda = const Color(0x80E61942),
    this.corTexto = const Color(0xFFE61942),
  });

  final String nome;
  final String email;
  final String? fotoUrl;
  final double tamanho;
  final Color corFundo;
  final Color corBorda;
  final Color corTexto;

  String get iniciais {
    final base = nome.trim().isNotEmpty ? nome.trim() : email.split('@').first;
    final partes = base.split(RegExp(r'[\s._-]+')).where((e) => e.isNotEmpty);
    final letras = partes.take(2).map((e) => e[0].toUpperCase()).join();
    return letras.isEmpty ? 'U' : letras;
  }

  @override
  Widget build(BuildContext context) {
    final url = (fotoUrl ?? '').trim();
    Widget reserva() => Center(
          child: Text(
            iniciais,
            style: TextStyle(
              color: corTexto,
              fontSize: tamanho * 0.32,
              fontWeight: FontWeight.w400,
            ),
          ),
        );
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: corFundo,
        border: Border.all(color: corBorda, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? reserva()
          : Image.network(
              url,
              cacheWidth: (tamanho * 3).round(),
              fit: BoxFit.cover,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              loadingBuilder: (_, filho, progresso) =>
                  progresso == null ? filho : reserva(),
              errorBuilder: (_, __, ___) => reserva(),
            ),
    );
  }
}

/// Escolha da foto que vale: foto trocada pela pessoa, gravada em
/// profiles.avatar_url, vence a foto do Google dos metadados.
String fotoPessoaQueVale({
  String? fotoPerfil,
  Object? avatarMetadados,
  Object? pictureMetadados,
}) {
  for (final v in [fotoPerfil, avatarMetadados, pictureMetadados]) {
    final t = v?.toString().trim() ?? '';
    if (t.isNotEmpty) return t;
  }
  return '';
}
