// Resumo da triagem usado no Inicio, regra 684: objetivo,
// dificuldade e rotina respondidos na triagem deixam de ser
// campo gravado e nunca lido. Licoes do dia mostra a meta da
// rotina e o foco, Resumos em destaque mostra a materia de
// reforco. Leitura leve: cache no aparelho primeiro, perfil
// no servidor so quando o cache nao tem, com teto de 2 s e
// texto padrao enquanto nao volta, sem segurar o Inicio.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'registro_erros.dart';

class ResumoTriagemInicio {
  const ResumoTriagemInicio({
    this.categoria,
    this.dorId,
    this.objetivoId,
    this.dificuldadeId,
    this.rotinaId,
  });

  final String? categoria;
  final String? dorId;
  final String? objetivoId;
  final String? dificuldadeId;
  final String? rotinaId;

  Map<String, dynamic> paraJson() => {
        'categoria': categoria,
        'dor': dorId,
        'objetivo': objetivoId,
        'dificuldade': dificuldadeId,
        'rotina': rotinaId,
      };

  factory ResumoTriagemInicio.deJson(Map dados) {
    String? texto(String campo) {
      final valor = dados[campo]?.toString().trim();
      return valor == null || valor.isEmpty ? null : valor;
    }

    return ResumoTriagemInicio(
      categoria: texto('categoria'),
      dorId: texto('dor'),
      objetivoId: texto('objetivo'),
      dificuldadeId: texto('dificuldade'),
      rotinaId: texto('rotina'),
    );
  }

  bool get vazio =>
      objetivoId == null && dificuldadeId == null && rotinaId == null;

  String? get materiaReforco => switch (dificuldadeId) {
        'constitucional' => 'Direito Constitucional',
        'penal' => 'Penal e Processo Penal',
        'civil' => 'Civil e Processo Civil',
        'administrativo_tributario' => 'Administrativo e Tributário',
        'trabalho_previdenciario' => 'Trabalho e Previdenciário',
        _ => null,
      };

  String? get metaRotina => switch (rotinaId) {
        '15min' => '15 minutos por dia',
        '30min' => '30 minutos por dia',
        '60min' => '1 hora por dia',
        '120min' => '2 horas ou mais por dia',
        'fins_de_semana' => 'blocos maiores nos fins de semana',
        _ => null,
      };

  /// Linha do card Licoes do dia. Nulo mantem o texto padrao.
  String? get textoLicoesDia {
    final meta = metaRotina;
    final materia = materiaReforco;
    if (meta != null && materia != null) {
      return 'Sua meta: $meta, com reforço em $materia';
    }
    if (meta != null) return 'Sua meta: $meta, um pouco todo dia';
    if (materia != null) return 'Reforço em $materia, um pouco todo dia';
    return switch (objetivoId) {
      'aprovacao' => 'Rumo à aprovação, um bloco por dia',
      'base' => 'Construindo a base, um bloco por dia',
      'fixacao' => 'Revisar e fixar, um bloco por dia',
      'constancia' => 'Constância vence: um bloco por dia',
      'pratica' => 'Segurança na prática, um bloco por dia',
      _ => null,
    };
  }

  /// Linha da secao Resumos em destaque. Nulo mantem o padrao.
  String? get textoResumos {
    final materia = materiaReforco;
    if (materia == null) return null;
    return 'Reforce $materia com os 8 métodos';
  }
}

String chaveResumoTriagemInicio(String userId) => 'triagem_resumo:$userId';

Future<void> salvarResumoTriagemInicio(
  String userId,
  ResumoTriagemInicio resumo,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        chaveResumoTriagemInicio(userId), jsonEncode(resumo.paraJson()));
    _cacheResumo = (userId: userId, futuro: Future.value(resumo));
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'triagem_resumo');
  }
}

({String userId, Future<ResumoTriagemInicio?> futuro})? _cacheResumo;

/// Uma leitura por conta e por abertura do aplicativo. O
/// Inicio monta com o texto padrao e troca a linha quando o
/// resumo volta, sem spinner e sem esperar rede.
Future<ResumoTriagemInicio?> carregarResumoTriagemInicio() {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return Future.value(null);
  final cache = _cacheResumo;
  if (cache != null && cache.userId == user.id) return cache.futuro;
  final futuro = _carregar(user.id);
  _cacheResumo = (userId: user.id, futuro: futuro);
  return futuro;
}

Future<ResumoTriagemInicio?> _carregar(String userId) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(chaveResumoTriagemInicio(userId));
    if (bruto != null) {
      final dados = jsonDecode(bruto);
      if (dados is Map) {
        final resumo = ResumoTriagemInicio.deJson(dados);
        if (!resumo.vazio) return resumo;
      }
    }
    final perfil = await Supabase.instance.client
        .from('profiles')
        .select(
            'categoria_perfil, objetivo_perfil, dificuldade_perfil, rotina_perfil, interesses')
        .eq('id', userId)
        .maybeSingle()
        .timeout(const Duration(seconds: 2));
    if (perfil == null) return null;
    final interesses = perfil['interesses'];
    final resumo = ResumoTriagemInicio(
      categoria: perfil['categoria_perfil']?.toString(),
      dorId: interesses is List && interesses.isNotEmpty
          ? interesses.first.toString()
          : null,
      objetivoId: perfil['objetivo_perfil']?.toString(),
      dificuldadeId: perfil['dificuldade_perfil']?.toString(),
      rotinaId: perfil['rotina_perfil']?.toString(),
    );
    if (resumo.vazio) return null;
    await salvarResumoTriagemInicio(userId, resumo);
    return resumo;
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'triagem_resumo');
    return null;
  }
}
