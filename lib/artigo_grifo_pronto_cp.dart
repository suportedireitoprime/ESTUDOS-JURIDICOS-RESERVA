import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_texto_vacatio.dart';
import 'auth_config.dart';
import 'conteudo_remoto.dart';
import 'paginacao_postgrest.dart';
import 'registro_erros.dart';

/// Grifo pronto do artigo, Codigo Penal arts. 1 a 5 e Codigo de
/// Processo Civil arts. 1 a 12, ordem de Mason em 2026-12-20 a
/// partir dos prints do art. 1 do CP e do art. 3 do CPC:
/// interruptor no lugar do Ver no Planalto, a pessoa ativa se
/// quiser deixar o artigo ja grifado, cada termo-chave ganha cor
/// pelo tipo, importancia e anotacao propria, dizendo o que ele
/// e na regra, por exemplo termo-chave, condicao ou excecao.
/// Nada de painel embaixo do texto: a quantidade fica no selo
/// flutuante do Grifar no rodape e a lista mora dentro do Grifar,
/// como se a pessoa tivesse feito aqueles grifos.
///
/// O grifo pronto e uma camada de leitura separada. Ele nunca
/// entra na lista de grifos manuais da pessoa, nunca sincroniza
/// como grifo dela e nunca apaga anotacao manual. Desativar so
/// esconde a camada pronta.
enum TipoGrifoPronto { termoChave, regra, condicao, excecao, efeito, alcance }

extension TipoGrifoProntoRotulo on TipoGrifoPronto {
  String get rotulo => switch (this) {
    TipoGrifoPronto.termoChave => 'Termo-chave',
    TipoGrifoPronto.regra => 'Regra',
    TipoGrifoPronto.condicao => 'Condição',
    TipoGrifoPronto.excecao => 'Exceção',
    TipoGrifoPronto.efeito => 'Efeito',
    TipoGrifoPronto.alcance => 'Alcance',
  };

  /// Cor do fundo no texto, reaproveitando a paleta translucida
  /// que ja mantem a letra branca legivel no tema escuro.
  String get corNome => switch (this) {
    TipoGrifoPronto.termoChave => 'amarelo',
    TipoGrifoPronto.regra => 'verde',
    TipoGrifoPronto.condicao => 'azul',
    TipoGrifoPronto.excecao => 'rosa',
    TipoGrifoPronto.efeito => 'laranja',
    TipoGrifoPronto.alcance => 'rosa',
  };

  Color get corViva => switch (this) {
    TipoGrifoPronto.termoChave => const Color(0xFFFDE68A),
    TipoGrifoPronto.regra => const Color(0xFF86EFAC),
    TipoGrifoPronto.condicao => const Color(0xFF93C5FD),
    TipoGrifoPronto.excecao => const Color(0xFFF9A8D4),
    TipoGrifoPronto.efeito => const Color(0xFFFDBA74),
    TipoGrifoPronto.alcance => const Color(0xFFF9A8D4),
  };
}

enum ImportanciaGrifoPronto { essencial, alta }

extension ImportanciaGrifoProntoRotulo on ImportanciaGrifoPronto {
  String get rotulo => switch (this) {
    ImportanciaGrifoPronto.essencial => 'Essencial',
    ImportanciaGrifoPronto.alta => 'Alta',
  };
}

class MarcaGrifoPronto {
  const MarcaGrifoPronto({
    required this.termo,
    required this.tipo,
    required this.importancia,
    required this.anotacao,
    this.ocorrencia = 0,
  });

  /// Trecho exato como aparece no texto limpo do artigo. A posicao
  /// e resolvida na hora, nunca gravada a mao, para a nota de
  /// redacao mostrada ou escondida nao deslocar o grifo.
  final String termo;
  final TipoGrifoPronto tipo;
  final ImportanciaGrifoPronto importancia;
  final String anotacao;
  final int ocorrencia;
}

class GrifoProntoResolvido {
  const GrifoProntoResolvido({required this.marca, required this.grifo});
  final MarcaGrifoPronto marca;
  final GrifoTrechoVacatio grifo;
}

int numeroArtigoGrifoPronto(String numeroArtigo) {
  final achado = RegExp(r'\d+').firstMatch(numeroArtigo);
  return int.tryParse(achado?.group(0) ?? '') ?? 0;
}

/// Regra 686: interruptor so onde ha marca de verdade. Antes a
/// lista de 17 siglas ligava a chavinha em qualquer artigo e o
/// CPP art. 3 abria ligado sem grifo nenhum, porque a coluna
/// grifo_pronto estava vazia no banco e a reserva em codigo so
/// cobre CP 1 a 5 e CPC 1 a 28. Agora tem grifo quem tem marca
/// carregada do banco ou da reserva, em qualquer lei.
bool temGrifoPronto(String siglaLei, String numeroArtigo) =>
    marcasGrifoPronto(siglaLei, numeroArtigo).isNotEmpty;

bool temGrifoProntoCp(String siglaLei, String numeroArtigo) =>
    temGrifoPronto(siglaLei, numeroArtigo);


final _marcasPorLei = <String, Map<String, List<MarcaGrifoPronto>>>{};
final _grifoCarregando = <String>{};

TipoGrifoPronto _tipoGrifoProntoDe(String t) => switch (t) {
  'termo-chave' => TipoGrifoPronto.termoChave,
  'condição' || 'condicao' => TipoGrifoPronto.condicao,
  'exceção' || 'excecao' => TipoGrifoPronto.excecao,
  'efeito' => TipoGrifoPronto.efeito,
  'alcance' => TipoGrifoPronto.alcance,
  _ => TipoGrifoPronto.regra,
};

void _aplicarGrifoPronto(String slug, Map<String, dynamic> mapa) {
  final porArtigo = <String, List<MarcaGrifoPronto>>{};
  for (final e in mapa.entries) {
    final lista = e.value;
    if (lista is! List) continue;
    porArtigo[chaveGrifoPronto(e.key)] = [
      for (final t in lista)
        if (t is Map)
          MarcaGrifoPronto(
            termo: '${t['termo'] ?? ''}',
            tipo: _tipoGrifoProntoDe('${t['tipo'] ?? ''}'),
            importancia: '${t['importancia']}' == 'essencial'
                ? ImportanciaGrifoPronto.essencial
                : ImportanciaGrifoPronto.alta,
            anotacao: '${t['anotacao'] ?? ''}',
          ),
    ].where((m) => m.termo.isNotEmpty).toList();
  }
  if (porArtigo.isNotEmpty) _marcasPorLei[slug] = porArtigo;
}

/// Grifo pronto da lei no Supabase, arquitetura de Mason em
/// 2026-12-21: texto em artigo_estudo_conteudo, coluna
/// grifo_pronto em JSON por artigo, nada pesado na build. O
/// arquivo de grifo da lei saiu do pacote.
/// Cache local por lei no aparelho; sem rede, sem login ou
/// sem a coluna ainda na VPS, vale o cache e depois a reserva
/// aprovada em codigo do CP arts. 1 a 5 e do CPC arts. 1 a 28,
/// nunca grifo inventado para artigo sem marca gravada.
/// Carrega so a lei aberta, sem baixar grifo de lei nenhuma
/// na abertura do aplicativo.
Future<void> carregarGrifoProntoCpc([String slugLei = '']) async {
  final slugs = slugLei.isEmpty
      ? const ['cpc', 'cp']
      : [slugLei.trim().toLowerCase()];
  for (final slug in slugs) {
    if (slug.isEmpty || _marcasPorLei.containsKey(slug)) continue;
    if (!_grifoCarregando.add(slug)) continue;
    try {
      final doAparelho = await CacheConteudoRemoto.lerJsonCache(
        'artigo_estudo_conteudo/grifo/$slug',
      );
      if (doAparelho is Map) {
        _aplicarGrifoPronto(slug, Map<String, dynamic>.from(doAparelho));
      }
      if (supabaseAnonKeyVacatio.isEmpty) continue;
      if (Supabase.instance.client.auth.currentUser == null) continue;
      final linhas = await paginarPostgrest(
        (inicio, fim) => Supabase.instance.client
            .from('artigo_estudo_conteudo')
            .select('artigo_numero, grifo_pronto')
            .eq('lei_slug', slug)
            .eq('ativo', true)
            .order('artigo_numero', ascending: true)
            .range(inicio, fim)
            .timeout(const Duration(seconds: 12)),
        tamanhoPagina: 400,
      );
      final mapa = <String, dynamic>{};
      for (final linha in linhas.cast<Map<String, dynamic>>()) {
        final grifo = linha['grifo_pronto'];
        if (grifo is List && grifo.isNotEmpty) {
          mapa['${linha['artigo_numero']}'] = grifo;
        }
      }
      if (mapa.isNotEmpty) {
        _aplicarGrifoPronto(slug, mapa);
        await CacheConteudoRemoto.gravarJsonCache(
          'artigo_estudo_conteudo/grifo/$slug',
          mapa,
        );
      }
    } catch (erro, stack) {
      // Coluna ainda nao aplicada, sem rede ou sem login:
      // cache e reserva em codigo seguram, sem fingir subida.
      registrarErroEstudos(erro, stack, 'grifo_pronto_supabase');
    } finally {
      _grifoCarregando.remove(slug);
    }
  }
}

String chaveGrifoPronto(String numeroArtigo) => numeroArtigo
    .trim()
    .toLowerCase()
    .replaceAll('art.', '')
    .replaceAll('º', '')
    .replaceAll(' ', '')
    // Milhar sem ponto, regra 686: art. 1.000 do CC casa com a
    // chave 1000 gravada no banco.
    .replaceAllMapped(RegExp(r'(\d)\.(\d)'), (m) => '${m[1]}${m[2]}');

const _marcasCp1a5 = <int, List<MarcaGrifoPronto>>{
  1: [
    MarcaGrifoPronto(
      termo: 'Não há crime',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Sem lei anterior definindo a conduta, ela não vira crime. É a primeira trava do artigo.',
    ),
    MarcaGrifoPronto(
      termo: 'lei anterior',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A lei precisa existir antes do fato. Anterior é a palavra que dá nome ao princípio da anterioridade.',
    ),
    MarcaGrifoPronto(
      termo: 'que o defina',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Não basta existir uma lei qualquer. Ela precisa definir aquela conduta como crime.',
    ),
    MarcaGrifoPronto(
      termo: 'Não há pena',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A segunda trava protege a pena: ninguém recebe pena que não estava prevista antes.',
    ),
    MarcaGrifoPronto(
      termo: 'prévia cominação legal',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Cominação é a previsão da pena na lei. Prévia quer dizer antes do fato, nunca criada depois para punir.',
    ),
  ],
  2: [
    MarcaGrifoPronto(
      termo: 'Ninguém pode ser punido',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A regra abre proibindo a punição quando a lei nova descriminaliza o fato.',
    ),
    MarcaGrifoPronto(
      termo: 'lei posterior',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Posterior é a lei que vem depois do fato. Aqui ela só entra para beneficiar, nunca para prejudicar.',
    ),
    MarcaGrifoPronto(
      termo: 'deixa de considerar crime',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'É a descriminalização: o fato continua tendo acontecido, mas a lei nova tira dele o caráter de crime.',
    ),
    MarcaGrifoPronto(
      termo: 'cessando',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Cessando quer dizer parando. A execução da pena não continua depois da descriminalização.',
    ),
    MarcaGrifoPronto(
      termo: 'execução e os efeitos penais da sentença condenatória',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Não para só a pena em curso. Os efeitos penais da condenação também cessam.',
    ),
    MarcaGrifoPronto(
      termo: 'de qualquer modo favorecer o agente',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'É a lei penal mais benéfica. Se a lei posterior favorece a pessoa, ela volta para alcançar o fato anterior.',
    ),
    MarcaGrifoPronto(
      termo: 'aplica-se aos fatos anteriores',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Esta é a retroatividade benéfica: a lei nova anda para trás no tempo porque ajuda o agente.',
    ),
    MarcaGrifoPronto(
      termo:
          'ainda que decididos por sentença condenatória transitada em julgado',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Mesmo com o processo encerrado e a sentença definitiva, a lei mais benéfica ainda alcança a pessoa.',
    ),
  ],
  3: [
    MarcaGrifoPronto(
      termo: 'lei excepcional ou temporária',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Lei temporária tem prazo marcado. Lei excepcional nasce para uma situação anormal e vale enquanto ela durar.',
    ),
    MarcaGrifoPronto(
      termo: 'embora decorrido o período de sua duração',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O prazo acabou, mas isso não apaga o crime praticado enquanto a lei temporária estava valendo.',
    ),
    MarcaGrifoPronto(
      termo: 'cessadas as circunstâncias que a determinaram',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A situação excepcional terminou, mas a lei dela continua alcançando o fato daquele período.',
    ),
    MarcaGrifoPronto(
      termo: 'aplica-se ao fato praticado durante sua vigência',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'É a ultratividade: a lei continua produzindo efeito depois de sair de cena, só para o fato do tempo dela.',
    ),
    MarcaGrifoPronto(
      termo: 'durante sua vigência',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O limite da ultratividade está aqui. Fato fora do período de vigência não entra nesta regra.',
    ),
  ],
  4: [
    MarcaGrifoPronto(
      termo: 'Considera-se praticado o crime',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O artigo não pergunta quando o dano apareceu. Ele manda considerar o crime praticado num momento certo.',
    ),
    MarcaGrifoPronto(
      termo: 'momento da ação ou omissão',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'É a teoria da atividade: vale quando a pessoa agiu ou deixou de agir, e é essa data que escolhe a lei do tempo do crime.',
    ),
    MarcaGrifoPronto(
      termo: 'ainda que outro seja o momento do resultado',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Resultado depois não muda o tempo do crime. A banca troca ação por resultado para confundir, e este trecho fecha essa troca.',
    ),
  ],
  5: [
    MarcaGrifoPronto(
      termo: 'Aplica-se a lei brasileira',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'É a territorialidade: crime no Brasil, em regra, responde pela lei brasileira.',
    ),
    MarcaGrifoPronto(
      termo: 'sem prejuízo de convenções, tratados e regras de direito internacional',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A regra brasileira não apaga compromisso internacional. Tratado e regra de direito internacional continuam valendo ao lado dela.',
    ),
    MarcaGrifoPronto(
      termo: 'crime cometido no território nacional',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A condição do caput é o lugar: o crime foi cometido dentro do território nacional.',
    ),
    MarcaGrifoPronto(
      termo: 'extensão do território nacional',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O parágrafo primeiro finge, para o Direito Penal, que certos navios e aeronaves são pedaço do Brasil.',
    ),
    MarcaGrifoPronto(
      termo: 'embarcações e aeronaves brasileiras, de natureza pública ou a serviço do governo brasileiro',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Navio ou aeronave brasileira pública, ou trabalhando para o governo brasileiro, entra na extensão sem depender do lugar.',
    ),
    MarcaGrifoPronto(
      termo: 'onde quer que se encontrem',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Este é o alcance mais largo do artigo: estando a serviço público brasileiro, o lugar do mundo não tira a lei brasileira.',
    ),
    MarcaGrifoPronto(
      termo: 'mercantes ou de propriedade privada',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Sendo brasileira particular, a extensão fica mais curta e depende de onde a aeronave ou a embarcação está.',
    ),
    MarcaGrifoPronto(
      termo: 'espaço aéreo correspondente ou em alto-mar',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A leitura é respectivamente: aeronave no espaço aéreo correspondente e embarcação em alto-mar.',
    ),
    MarcaGrifoPronto(
      termo: 'também aplicável a lei brasileira',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O parágrafo segundo amplia de novo: até navio e aeronave estrangeiros particulares podem cair na lei brasileira.',
    ),
    MarcaGrifoPronto(
      termo: 'aeronaves ou embarcações estrangeiras de propriedade privada',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Aqui o bem é estrangeiro e particular. O que traz a lei brasileira é ele estar dentro do espaço do Brasil.',
    ),
    MarcaGrifoPronto(
      termo: 'pouso no território nacional ou em vôo no espaço aéreo correspondente',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Para a aeronave estrangeira particular, vale pousada no Brasil ou voando no espaço aéreo brasileiro.',
    ),
    MarcaGrifoPronto(
      termo: 'porto ou mar territorial do Brasil',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Para a embarcação estrangeira particular, vale porto brasileiro ou mar territorial do Brasil.',
    ),
  ],
};

/// CPC arts. 1 a 3 pedidos por Mason em 2026-12-20 as 16:16,
/// saindo do piloto para o padrao correto, com o art. 4 junto na
/// autocorrecao, e lote arts. 5 a 12 integrado no mesmo dia dos
/// JSON cpc-grifo-005-008 e cpc-grifo-009-012, termo a termo.
/// Sao 89 termos: 27 nos arts. 1 a 4 e 62 nos arts. 5 a 12, com
/// 4 no art. 5, 5 no art. 6, 7 no art. 7, 10 no art. 8, 6 no
/// art. 9, 5 no art. 10, 5 no art. 11 e 20 no art. 12,
/// resolvidos pelo trecho exato da base.
const _marcasCpc1a28 = <int, List<MarcaGrifoPronto>>{
  1: [
    MarcaGrifoPronto(
      termo: 'processo civil será ordenado, disciplinado e interpretado',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Os três verbos mandam no artigo inteiro: o processo é organizado, disciplinado e interpretado seguindo a Constituição, nunca solto dela.',
    ),
    MarcaGrifoPronto(
      termo: 'conforme os valores e as normas fundamentais',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Conforme é a condição de leitura: regra do CPC que fere valor ou norma fundamental da Constituição não se aplica daquele jeito.',
    ),
    MarcaGrifoPronto(
      termo: 'normas fundamentais',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'São as normas da base da Constituição que sustentam o processo, como ser ouvido, se defender e ser tratado com igualdade.',
    ),
    MarcaGrifoPronto(
      termo: 'Constituição da República Federativa do Brasil',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A Constituição é a régua maior. O CPC não manda sozinho, ele é lido debaixo dela.',
    ),
    MarcaGrifoPronto(
      termo: 'observando-se as disposições deste Código',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Constituição primeiro, sem apagar o CPC: as regras do próprio Código continuam valendo dentro da régua constitucional.',
    ),
  ],
  2: [
    MarcaGrifoPronto(
      termo: 'processo começa',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A primeira metade da regra diz quem dá o primeiro passo para o processo nascer.',
    ),
    MarcaGrifoPronto(
      termo: 'iniciativa da parte',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Quem quer o processo é que entra com a ação. O juiz não inventa processo por conta própria.',
    ),
    MarcaGrifoPronto(
      termo: 'se desenvolve',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Depois de nascer, o processo anda etapa por etapa até a decisão, sem ficar parado esperando pedido a cada movimento.',
    ),
    MarcaGrifoPronto(
      termo: 'impulso oficial',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Impulso oficial é o juiz tocando o processo aberto: manda citar, marca audiência, organiza prazos e decide dentro do pedido.',
    ),
    MarcaGrifoPronto(
      termo: 'salvo as exceções previstas em lei',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Salvo abre a exceção: só nos casos que a própria lei autoriza é que o juiz pode começar ou agir sem pedido da parte.',
    ),
    MarcaGrifoPronto(
      termo: 'exceções previstas em lei',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A exceção precisa estar escrita em lei. Sem previsão legal, vale a regra: parte começa, juiz toca.',
    ),
  ],
  3: [
    MarcaGrifoPronto(
      termo: 'Não se excluirá',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A regra fecha a porta da recusa: direito ameaçado ou machucado não fica sem juiz para olhar.',
    ),
    MarcaGrifoPronto(
      termo: 'apreciação jurisdicional',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Apreciação jurisdicional é o juiz examinar o caso. É o nome técnico da porta aberta do Judiciário.',
    ),
    MarcaGrifoPronto(
      termo: 'ameaça ou lesão a direito',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Ameaça já basta, não precisa esperar o prejuízo acontecer. Lesão é o direito já atingido, ameaça é o risco dele ser atingido.',
    ),
    MarcaGrifoPronto(
      termo: 'permitida a arbitragem',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Arbitragem é caminho oficial fora do juiz: as partes escolhem um árbitro para decidir, nos casos que a lei permite.',
    ),
    MarcaGrifoPronto(
      termo: 'na forma da lei',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A arbitragem não vale de qualquer jeito. Ela precisa seguir a forma e os limites da lei dela.',
    ),
    MarcaGrifoPronto(
      termo: 'Estado promoverá',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O Estado tem o dever de empurrar a solução conversada, não só de julgar briga pronta.',
    ),
    MarcaGrifoPronto(
      termo: 'sempre que possível',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Acordo é o caminho preferido quando cabe no caso. Quando não é possível, o processo segue para a decisão do juiz.',
    ),
    MarcaGrifoPronto(
      termo: 'solução consensual dos conflitos',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Consensual é resolvido em acordo entre as partes, com ajuda de conciliador ou mediador, e o acordo vale como decisão cobrável.',
    ),
    MarcaGrifoPronto(
      termo: 'conciliação, a mediação e outros métodos de solução consensual de conflitos',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Conciliação e mediação são os dois métodos nomeados, e a lei deixa a porta aberta para outros métodos de acordo.',
    ),
    MarcaGrifoPronto(
      termo: 'deverão ser estimulados',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Não é favor: juízes, advogados, defensores e Ministério Público devem estimular o acordo de verdade.',
    ),
    MarcaGrifoPronto(
      termo: 'inclusive no curso do processo judicial',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O alcance vai até dentro do processo já aberto: mesmo com a ação andando, o acordo continua sendo estimulado.',
    ),
  ],
  4: [
    MarcaGrifoPronto(
      termo: 'partes têm o direito de obter',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Não é favor do Judiciário: obter a solução completa é direito das partes, dos dois lados.',
    ),
    MarcaGrifoPronto(
      termo: 'prazo razoável',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Tempo justo, sem pressa que atropela a defesa e sem eternidade que faz o direito perder o sentido.',
    ),
    MarcaGrifoPronto(
      termo: 'solução integral do mérito',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Integral é o pedido inteiro decidido, sem deixar pedaço do mérito para depois sem resposta.',
    ),
    MarcaGrifoPronto(
      termo: 'incluída a atividade satisfativa',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Ganhar no papel não basta: a solução inclui receber de verdade, com a atividade que entrega o bem da vida.',
    ),
    MarcaGrifoPronto(
      termo: 'atividade satisfativa',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Satisfativa é a etapa que satisfaz o direito na prática, como entregar a casa, pagar o valor ou cumprir a obrigação.',
    ),
  ],
  5: [
    MarcaGrifoPronto(
      termo: 'Aquele que de qualquer forma participa do processo',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O alcance é total: autor, réu, advogado, testemunha, perito e juiz. De qualquer forma participa, de qualquer forma deve boa-fé.',
    ),
    MarcaGrifoPronto(
      termo: 'deve comportar-se',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Não é conselho, é dever. O comportamento dentro do processo é obrigado a seguir a boa-fé do começo ao fim.',
    ),
    MarcaGrifoPronto(
      termo: 'de acordo com a boa-fé',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Boa-fé aqui é honestidade e lealdade na conduta: sem mentira, sem documento escondido, sem atraso de propósito e sem voltar atrás depois de criar confiança.',
    ),
    MarcaGrifoPronto(
      termo: 'boa-fé',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Quem quebra a boa-fé pode ter o ato anulado, pagar multa por litigância de má-fé e indenizar o prejuízo causado.',
    ),
  ],
  6: [
    MarcaGrifoPronto(
      termo: 'Todos os sujeitos do processo',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Todos mesmo: juiz, autor, réu, advogados, Ministério Público e auxiliares da Justiça. Ninguém assiste de camarote.',
    ),
    MarcaGrifoPronto(
      termo: 'devem cooperar entre si',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Cooperar é dever, não favor. Cada um faz a sua parte para o caso andar direito, sem abrir mão da própria defesa.',
    ),
    MarcaGrifoPronto(
      termo: 'tempo razoável',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A decisão precisa chegar em duração justa: sem pressa que atropela a defesa e sem demora que faz o direito perder o sentido.',
    ),
    MarcaGrifoPronto(
      termo: 'decisão de mérito',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Mérito é o fundo do pedido, quem tem razão na briga de verdade. A cooperação existe para o juiz decidir isso, e não só questões de forma.',
    ),
    MarcaGrifoPronto(
      termo: 'justa e efetiva',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Justa no caso concreto e efetiva na vida real: pagamento, entrega ou cumprimento acontecendo de verdade, não só no papel.',
    ),
  ],
  7: [
    MarcaGrifoPronto(
      termo: 'É assegurada às partes',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Paridade é direito assegurado aos dois lados, não favor do juiz. Autor e réu jogam com as mesmas chances.',
    ),
    MarcaGrifoPronto(
      termo: 'paridade de tratamento',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Igualdade de oportunidades ao longo de todo o processo, sem privilégio criado pelo juiz para um dos lados.',
    ),
    MarcaGrifoPronto(
      termo: 'exercício de direitos e faculdades processuais',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Pedir prova, juntar documento, recorrer e ser ouvido são oportunidades dos dois lados, nas mesmas condições.',
    ),
    MarcaGrifoPronto(
      termo: 'meios de defesa',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Cada parte conhece os argumentos e as provas do outro e tem prazo real para responder antes da decisão.',
    ),
    MarcaGrifoPronto(
      termo: 'ônus, aos deveres e à aplicação de sanções processuais',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A mesma régua vale para quem deve provar, cumprir prazo ou pagar multa. Diferença só quando a própria lei prevê para equilibrar forças desiguais.',
    ),
    MarcaGrifoPronto(
      termo: 'competindo ao juiz zelar',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Zelar é tarefa ativa do juiz: ele garante a paridade e impede a decisão de surpresa.',
    ),
    MarcaGrifoPronto(
      termo: 'efetivo contraditório',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Contraditório de verdade: saber o que o outro lado apresentou e poder responder antes de o juiz decidir.',
    ),
  ],
  8: [
    MarcaGrifoPronto(
      termo: 'Ao aplicar o ordenamento jurídico',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O juiz aplica o conjunto das leis ao caso concreto. O art. 8 orienta esse momento, não cria regra fora da lei.',
    ),
    MarcaGrifoPronto(
      termo: 'o juiz atenderá',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Atenderá é dever: fins sociais, bem comum e dignidade entram obrigatoriamente na decisão.',
    ),
    MarcaGrifoPronto(
      termo: 'fins sociais',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A decisão olha o efeito na sociedade, além da briga dos dois lados, sem premiar abuso nem criar injustiça coletiva.',
    ),
    MarcaGrifoPronto(
      termo: 'exigências do bem comum',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O interesse de todos pesa na aplicação da lei, junto com o interesse das partes do processo.',
    ),
    MarcaGrifoPronto(
      termo: 'resguardando e promovendo a dignidade da pessoa humana',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Nenhuma decisão esmaga a pessoa: o mínimo para viver com dignidade, como moradia, alimentação e salário de subsistência, fica protegido.',
    ),
    MarcaGrifoPronto(
      termo: 'proporcionalidade',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A medida do juiz cabe no tamanho do problema: nem fraca a ponto de não resolver, nem pesada a ponto de punir além do necessário.',
    ),
    MarcaGrifoPronto(
      termo: 'razoabilidade',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Bom senso no caso concreto, fugindo da decisão absurda que a letra fria produziria sem olhar as circunstâncias reais.',
    ),
    MarcaGrifoPronto(
      termo: 'legalidade',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O juiz continua preso à lei. Fins sociais e dignidade orientam a aplicação, nunca substituem a lei pela vontade do juiz.',
    ),
    MarcaGrifoPronto(
      termo: 'publicidade',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Decisão às claras, fundamentada e acessível às partes, ressalvados os casos de segredo de justiça previstos em lei.',
    ),
    MarcaGrifoPronto(
      termo: 'eficiência',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Resolver sem desperdício de tempo, dinheiro e atos inúteis, mantendo defesa e contraditório.',
    ),
  ],
  9: [
    MarcaGrifoPronto(
      termo: 'Não se proferirá decisão contra uma das partes',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A proibição mira a decisão que prejudica uma das partes. É contra ela que a oitiva prévia protege.',
    ),
    MarcaGrifoPronto(
      termo: 'sem que ela seja previamente ouvida',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Previamente é antes da decisão, com chance real de responder e provar. Ouvir depois não cumpre a regra, fora das exceções.',
    ),
    MarcaGrifoPronto(
      termo: 'O disposto no caput não se aplica',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Aqui abre a lista fechada de três situações em que a decisão pode sair antes da oitiva.',
    ),
    MarcaGrifoPronto(
      termo: 'à tutela provisória de urgência',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Quando esperar a resposta pode causar dano grave, o juiz decide na hora e ouve a outra parte logo depois.',
    ),
    MarcaGrifoPronto(
      termo: 'às hipóteses de tutela da evidência previstas no art. 311, incisos II e III',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Só dois incisos do art. 311: abuso de defesa ou propósito protelatório, e devolução de bem com prova documental de depósito. As outras hipóteses de evidência exigem oitiva prévia.',
    ),
    MarcaGrifoPronto(
      termo: 'à decisão prevista no art. 701',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'É o mandado inicial da ação monitória, de pagamento, entrega ou cumprimento. O réu se defende depois, por embargos.',
    ),
  ],
  10: [
    MarcaGrifoPronto(
      termo: 'O juiz não pode decidir',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Proibição direta ao julgador: fundamento não debatido não sustenta decisão.',
    ),
    MarcaGrifoPronto(
      termo: 'em grau algum de jurisdição',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Vale no primeiro grau, na apelação e nos tribunais superiores. Nenhum julgador pode surpreender as partes.',
    ),
    MarcaGrifoPronto(
      termo: 'com base em fundamento',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Fundamento é a razão de decidir, fato, prova, lei ou interpretação que sustenta o resultado.',
    ),
    MarcaGrifoPronto(
      termo: 'não se tenha dado às partes oportunidade de se manifestar',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A oportunidade precisa ser sobre aquele fundamento específico, com prazo e meio reais para falar antes da decisão.',
    ),
    MarcaGrifoPronto(
      termo:
          'ainda que se trate de matéria sobre a qual deva decidir de ofício',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Mesmo a questão que o juiz conhece sozinho, sem pedido, não pode entrar de surpresa na decisão. Conhecer de ofício pode, surpreender não.',
    ),
  ],
  11: [
    MarcaGrifoPronto(
      termo:
          'Todos os julgamentos dos órgãos do Poder Judiciário serão públicos',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Porta aberta é a regra: qualquer pessoa pode assistir ao julgamento e fiscalizar a Justiça trabalhando.',
    ),
    MarcaGrifoPronto(
      termo: 'fundamentadas todas as decisões',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Toda decisão escreve os motivos de fato e de direito, enfrentando os argumentos capazes de mudar a conclusão.',
    ),
    MarcaGrifoPronto(
      termo: 'sob pena de nulidade',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Decisão sem fundamento cai. Não é detalhe de estilo, é defeito grave que obriga a refazer.',
    ),
    MarcaGrifoPronto(
      termo: 'Nos casos de segredo de justiça',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A exceção protege intimidade, como em muitos casos de família. Fecha a porta para o público, sem dispensar o fundamento.',
    ),
    MarcaGrifoPronto(
      termo: 'pode ser autorizada a presença somente das partes, de seus advogados, de defensores públicos ou do Ministério Público',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A lista de quem pode estar na sala é fechada: partes, advogados, defensores públicos e Ministério Público. Público em geral fica de fora.',
    ),
  ],
  12: [
    MarcaGrifoPronto(
      termo: 'atenderão, preferencialmente, à ordem cronológica de conclusão',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A fila conta da conclusão, quando o processo ficou pronto para decisão. Preferencialmente mostra que existem exclusões escritas na própria regra.',
    ),
    MarcaGrifoPronto(
      termo: 'para proferir sentença ou acórdão',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao:
          'A ordem vale para a sentença do juiz e para o acórdão do tribunal.',
    ),
    MarcaGrifoPronto(
      termo: 'A lista de processos aptos a julgamento deverá estar permanentemente à disposição para consulta pública em cartório e na rede mundial de computadores',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A fila é pública e permanente: qualquer pessoa consulta em cartório e na internet e confere o lugar do processo.',
    ),
    MarcaGrifoPronto(
      termo: 'Estão excluídos da regra do caput',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Aqui abre a lista dos nove grupos que podem ser julgados fora da ordem cronológica.',
    ),
    MarcaGrifoPronto(
      termo: 'as sentenças proferidas em audiência, homologatórias de acordo ou de improcedência liminar do pedido',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Decisões que nascem prontas: sentença na audiência, acordo homologado e pedido manifestamente improcedente julgado de início.',
    ),
    MarcaGrifoPronto(
      termo: 'o julgamento de processos em bloco para aplicação de tese jurídica firmada em julgamento de casos repetitivos',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Definida a tese dos repetitivos, muitos processos iguais são decididos de uma vez, fora da fila individual.',
    ),
    MarcaGrifoPronto(
      termo: 'o julgamento de recursos repetitivos ou de incidente de resolução de demandas repetitivas',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O julgamento que firma a tese para muitos casos iguais também fica fora da ordem comum.',
    ),
    MarcaGrifoPronto(
      termo: 'as decisões proferidas com base nos arts. 485 e 932',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Decisões de extinção sem mérito e decisões do relator nos tribunais não esperam a fila da sentença ou do acórdão.',
    ),
    MarcaGrifoPronto(
      termo: 'o julgamento de embargos de declaração',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Embargos que pedem esclarecimento de obscuridade, contradição ou omissão são julgados fora da ordem.',
    ),
    MarcaGrifoPronto(
      termo: 'o julgamento de agravo interno',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O recurso contra decisão do relator, julgado pelo colegiado, também fica fora da fila.',
    ),
    MarcaGrifoPronto(
      termo: 'as preferências legais e as metas estabelecidas pelo Conselho Nacional de Justiça',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Prioridade que a lei dá a certas pessoas ou causas, e metas do CNJ, passam na frente da ordem comum.',
    ),
    MarcaGrifoPronto(
      termo: 'os processos criminais, nos órgãos jurisdicionais que tenham competência penal',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Na vara ou órgão que também julga crime, o processo criminal não segue a fila civil do caput.',
    ),
    MarcaGrifoPronto(
      termo: 'a causa que exija urgência no julgamento, assim reconhecida por decisão fundamentada',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Urgência fura a fila, mas precisa ser reconhecida em decisão com motivos escritos. Pressa alegada sem fundamento não basta.',
    ),
    MarcaGrifoPronto(
      termo: 'respeitar-se-á a ordem cronológica das conclusões entre as preferências legais',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Entre os preferenciais também há fila: lista própria, respeitando a cronologia das conclusões de cada um.',
    ),
    MarcaGrifoPronto(
      termo: 'o requerimento formulado pela parte não altera a ordem cronológica para a decisão',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Pedido de pressa não compra lugar. Depois de entrar na lista, a posição fica protegida.',
    ),
    MarcaGrifoPronto(
      termo: 'exceto quando implicar a reabertura da instrução ou a conversão do julgamento em diligência',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Só sai da fila o processo que precisa voltar a produzir prova ou cumprir diligência antes de decidir.',
    ),
    MarcaGrifoPronto(
      termo: 'o processo retornará à mesma posição em que anteriormente se encontrava na lista',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Depois da diligência ou da instrução reaberta, o processo volta exatamente ao lugar que ocupava. Não vai para o fim.',
    ),
    MarcaGrifoPronto(
      termo: 'Ocupará o primeiro lugar na lista',
      tipo: TipoGrifoPronto.efeito,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Primeiro lugar é o prêmio de quem já esperou e teve a decisão anulada, ou volta para reexame na hipótese do art. 1.040, inciso II.',
    ),
    MarcaGrifoPronto(
      termo: 'tiver sua sentença ou acórdão anulado, salvo quando houver necessidade de realização de diligência ou de complementação da instrução',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Sentença ou acórdão anulado volta ao primeiro lugar, a menos que precise de diligência ou de completar a prova antes.',
    ),
    MarcaGrifoPronto(
      termo: 'se enquadrar na hipótese do art. 1.040, inciso II',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'É o reexame pelo tribunal de origem depois da tese firmada em recurso repetitivo. Também ocupa o primeiro lugar.',
    ),
  ],
  13: [
    MarcaGrifoPronto(
      termo: 'A jurisdição civil será regida',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A regra de condução do processo civil julgado no Brasil é a brasileira.',
    ),
    MarcaGrifoPronto(
      termo: 'pelas normas processuais brasileiras',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Citação, prazos, provas e recursos seguem o CPC e as leis processuais do Brasil.',
    ),
    MarcaGrifoPronto(
      termo: 'ressalvadas as disposições específicas',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A exceção é estreita: só a disposição específica, sobre aquele ponto do processo.',
    ),
    MarcaGrifoPronto(
      termo: 'previstas em tratados, convenções ou acordos internacionais',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A disposição precisa estar em compromisso internacional, não em contrato ou costume estrangeiro.',
    ),
    MarcaGrifoPronto(
      termo: 'de que o Brasil seja parte',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Sem o Brasil ser parte do tratado, a exceção não existe e vale a regra brasileira inteira.',
    ),
  ],
  14: [
    MarcaGrifoPronto(
      termo: 'A norma processual não retroagirá',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A regra nova não volta no tempo para desfazer ato já praticado e válido.',
    ),
    MarcaGrifoPronto(
      termo: 'será aplicável imediatamente aos processos em curso',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Processo em curso não congela: os atos seguintes já seguem a norma nova.',
    ),
    MarcaGrifoPronto(
      termo: 'respeitados os atos processuais praticados',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Citação, audiência e prova feitos sob a lei antiga continuam valendo.',
    ),
    MarcaGrifoPronto(
      termo: 'as situações jurídicas consolidadas',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Posição já fechada, como prazo encerrado, fica protegida contra a mudança.',
    ),
    MarcaGrifoPronto(
      termo: 'sob a vigência da norma revogada',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O respeito vale para o que se consolidou enquanto a norma antiga vigorava.',
    ),
  ],
  15: [
    MarcaGrifoPronto(
      termo: 'Na ausência de normas',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A porta de entrada do CPC é o silêncio da lei própria sobre aquele ponto.',
    ),
    MarcaGrifoPronto(
      termo:
          'que regulem processos eleitorais, trabalhistas ou administrativos',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'São os três territórios que podem receber a ajuda do CPC.',
    ),
    MarcaGrifoPronto(
      termo: 'as disposições deste Código lhes serão aplicadas',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'É o CPC que empresta a regra que falta no processo especial.',
    ),
    MarcaGrifoPronto(
      termo: 'supletiva e subsidiariamente',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Supletiva completa o que falta, subsidiária ajuda a interpretar o que existe.',
    ),
  ],
  16: [
    MarcaGrifoPronto(
      termo: 'A jurisdição civil é exercida',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Jurisdição é o poder de julgar a briga civil e mandar cumprir a decisão.',
    ),
    MarcaGrifoPronto(
      termo: 'pelos juízes e pelos tribunais',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao:
          'Juízes em primeiro grau e tribunais nos recursos e causas próprias.',
    ),
    MarcaGrifoPronto(
      termo: 'em todo o território nacional',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao:
          'O poder de julgar cobre o país inteiro, sem buraco de jurisdição.',
    ),
    MarcaGrifoPronto(
      termo: 'conforme as disposições deste Código',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O exercício segue competência, procedimento e limites do CPC, não vontade solta.',
    ),
  ],
  17: [
    MarcaGrifoPronto(
      termo: 'Para postular em juízo',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Postular é pedir ao juiz. A porta do processo tem dois requisitos escritos no artigo.',
    ),
    MarcaGrifoPronto(
      termo: 'é necessário ter interesse',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Interesse é necessidade e utilidade da decisão para proteger o direito.',
    ),
    MarcaGrifoPronto(
      termo: 'e legitimidade',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Legitimidade é ser a pessoa certa para pedir, titular do direito ou autorizado pela lei.',
    ),
  ],
  18: [
    MarcaGrifoPronto(
      termo: 'Ninguém poderá pleitear direito alheio em nome próprio',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A regra protege o dono do direito: só ele pleiteia, em nome próprio.',
    ),
    MarcaGrifoPronto(
      termo: 'salvo quando autorizado pelo ordenamento jurídico',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A exceção é a substituição processual, e a autorização vem da lei, não da amizade.',
    ),
    MarcaGrifoPronto(
      termo: 'Havendo substituição processual',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Substituto defende em nome próprio o direito do substituído, com autorização legal.',
    ),
    MarcaGrifoPronto(
      termo: 'o substituído poderá intervir como assistente litisconsorcial',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'O dono do direito pode entrar ao lado do substituto e acompanhar a defesa.',
    ),
  ],
  19: [
    MarcaGrifoPronto(
      termo: 'O interesse do autor pode limitar-se à declaração',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Pedir só a declaração já é interesse suficiente, sem dinheiro junto.',
    ),
    MarcaGrifoPronto(
      termo: 'da existência, da inexistência ou do modo de ser de uma relação jurídica',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O juiz declara se a relação existe, não existe ou como ela é.',
    ),
    MarcaGrifoPronto(
      termo: 'da autenticidade ou da falsidade de documento',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Documento verdadeiro ou falso também é declarado pelo juiz.',
    ),
  ],
  20: [
    MarcaGrifoPronto(
      termo: 'É admissível a ação meramente declaratória',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A ação que pede só a declaração está aberta, sem condenação obrigatória.',
    ),
    MarcaGrifoPronto(
      termo: 'ainda que tenha ocorrido a violação do direito',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O dano já acontecido não fecha a porta da declaração.',
    ),
  ],
  21: [
    MarcaGrifoPronto(
      termo: 'Compete à autoridade judiciária brasileira',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'É o juiz brasileiro quem processa e julga quando existe uma das ligações do artigo.',
    ),
    MarcaGrifoPronto(
      termo: 'o réu, qualquer que seja a sua nacionalidade, estiver domiciliado no Brasil',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao:
          'Nacionalidade não importa: réu domiciliado no Brasil responde aqui.',
    ),
    MarcaGrifoPronto(
      termo: 'no Brasil tiver de ser cumprida a obrigação',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Entrega, pagamento ou serviço a cumprir no Brasil traz a causa para cá.',
    ),
    MarcaGrifoPronto(
      termo: 'o fundamento seja fato ocorrido ou ato praticado no Brasil',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Fato ou ato acontecido no Brasil fundamenta a ação perante o juiz brasileiro.',
    ),
    MarcaGrifoPronto(
      termo: 'considera-se domiciliada no Brasil a pessoa jurídica estrangeira',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Empresa estrangeira instalada aqui é tratada como domiciliada no Brasil.',
    ),
    MarcaGrifoPronto(
      termo: 'agência, filial ou sucursal',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'São as formas de instalação da empresa estrangeira que contam como domicílio aqui.',
    ),
  ],
  22: [
    MarcaGrifoPronto(
      termo: 'Compete, ainda, à autoridade judiciária brasileira',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O ainda mostra que são portas a mais, somadas às do art. 21.',
    ),
    MarcaGrifoPronto(
      termo: 'de alimentos',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao:
          'Ações de alimentos têm portas próprias de competência brasileira.',
    ),
    MarcaGrifoPronto(
      termo: 'o credor tiver domicílio ou residência no Brasil',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Quem deve receber os alimentos morando aqui pode pedir aqui.',
    ),
    MarcaGrifoPronto(
      termo: 'o réu mantiver vínculos no Brasil',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Bens, renda ou benefícios econômicos do réu no Brasil abrem a porta.',
    ),
    MarcaGrifoPronto(
      termo: 'decorrentes de relações de consumo',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Compra e serviço de consumo entram na competência brasileira pela condição seguinte.',
    ),
    MarcaGrifoPronto(
      termo: 'o consumidor tiver domicílio ou residência no Brasil',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Consumidor morando aqui processa aqui, mesmo contra fornecedor de fora.',
    ),
    MarcaGrifoPronto(
      termo: 'expressa ou tacitamente, se submeterem à jurisdição nacional',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Partes que aceitam o juiz brasileiro, por escrito ou pelo comportamento, respondem aqui.',
    ),
  ],
  23: [
    MarcaGrifoPronto(
      termo: 'Compete à autoridade judiciária brasileira, com exclusão de qualquer outra',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Competência exclusiva: nenhum juiz estrangeiro decide no lugar do brasileiro.',
    ),
    MarcaGrifoPronto(
      termo: 'ações relativas a imóveis situados no Brasil',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao:
          'Imóvel situado aqui é discutido perante a autoridade brasileira.',
    ),
    MarcaGrifoPronto(
      termo: 'em matéria de sucessão hereditária',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Herança com bens no Brasil entra na competência exclusiva.',
    ),
    MarcaGrifoPronto(
      termo: 'inventário e à partilha de bens situados no Brasil',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Levantar e dividir os bens daqui é tarefa do juiz brasileiro.',
    ),
    MarcaGrifoPronto(
      termo: 'em divórcio, separação judicial ou dissolução de união estável',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao:
          'O fim do casamento ou da união atrai a partilha dos bens daqui.',
    ),
    MarcaGrifoPronto(
      termo: 'ainda que o titular seja de nacionalidade estrangeira',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao:
          'Titular estrangeiro ou morando fora não tira a partilha daqui.',
    ),
  ],
  24: [
    MarcaGrifoPronto(
      termo: 'A ação proposta perante tribunal estrangeiro não induz litispendência',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Processo lá fora não trava a mesma causa no Brasil por litispendência.',
    ),
    MarcaGrifoPronto(
      termo: 'não obsta a que a autoridade judiciária brasileira conheça da mesma causa',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O juiz brasileiro pode conhecer da mesma causa e das conexas.',
    ),
    MarcaGrifoPronto(
      termo: 'ressalvadas as disposições em contrário de tratados internacionais e acordos bilaterais',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao:
          'Tratado ou acordo em vigor no Brasil pode trazer regra diferente.',
    ),
    MarcaGrifoPronto(
      termo: 'A pendência de causa perante a jurisdição brasileira não impede a homologação de sentença judicial estrangeira',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Causa andando aqui não impede homologar a sentença de fora exigida para efeitos no Brasil.',
    ),
  ],
  25: [
    MarcaGrifoPronto(
      termo: 'Não compete à autoridade judiciária brasileira',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Com a cláusula válida e arguida, o juiz brasileiro não processa nem julga a ação.',
    ),
    MarcaGrifoPronto(
      termo: 'cláusula de eleição de foro exclusivo estrangeiro',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'As partes escolheram só o foro de outro país para as brigas do contrato.',
    ),
    MarcaGrifoPronto(
      termo: 'em contrato internacional',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A regra é para contrato que atravessa fronteiras.',
    ),
    MarcaGrifoPronto(
      termo: 'arguida pelo réu na contestação',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O réu precisa levantar a cláusula na defesa, no momento próprio.',
    ),
    MarcaGrifoPronto(
      termo: 'Não se aplica o disposto no caput às hipóteses de competência internacional exclusiva',
      tipo: TipoGrifoPronto.excecao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Imóvel, herança e partilha de bens no Brasil continuam só com juiz brasileiro.',
    ),
  ],
  26: [
    MarcaGrifoPronto(
      termo: 'cooperação jurídica internacional será regida por tratado',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O tratado de que o Brasil faz parte é a base que rege a cooperação.',
    ),
    MarcaGrifoPronto(
      termo: 'respeito às garantias do devido processo legal',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Cooperar não pode atropelar as garantias do processo.',
    ),
    MarcaGrifoPronto(
      termo: 'igualdade de tratamento entre nacionais e estrangeiros',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Nacionais e estrangeiros, residentes ou não, têm o mesmo acesso à justiça.',
    ),
    MarcaGrifoPronto(
      termo: 'assistência judiciária aos necessitados',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Quem não pode pagar não fica sem assistência na cooperação.',
    ),
    MarcaGrifoPronto(
      termo: 'publicidade processual',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'A regra é publicidade, com exceção do sigilo previsto em lei.',
    ),
    MarcaGrifoPronto(
      termo: 'existência de autoridade central',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Existe canal oficial para recepção e transmissão dos pedidos.',
    ),
    MarcaGrifoPronto(
      termo: 'poderá realizar-se com base em reciprocidade',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Sem tratado, a cooperação pode se apoiar em reciprocidade diplomática.',
    ),
    MarcaGrifoPronto(
      termo: 'Ministério da Justiça exercerá as funções de autoridade central',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Sem designação específica, o Ministério da Justiça assume a autoridade central.',
    ),
  ],
  27: [
    MarcaGrifoPronto(
      termo: 'citação, intimação e notificação judicial e extrajudicial',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Comunicar oficialmente a pessoa é o primeiro objeto da cooperação.',
    ),
    MarcaGrifoPronto(
      termo: 'colheita de provas e obtenção de informações',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Ouvir testemunha, juntar documento e buscar informação entram na cooperação.',
    ),
    MarcaGrifoPronto(
      termo: 'homologação e cumprimento de decisão',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Decisão estrangeira pode ser homologada e cumprida com a cooperação.',
    ),
    MarcaGrifoPronto(
      termo: 'concessão de medida judicial de urgência',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Proteção urgente também é objeto da cooperação internacional.',
    ),
    MarcaGrifoPronto(
      termo: 'assistência jurídica internacional',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Apoio jurídico entre países faz parte do objeto.',
    ),
    MarcaGrifoPronto(
      termo: 'qualquer outra medida judicial ou extrajudicial não proibida pela lei brasileira',
      tipo: TipoGrifoPronto.alcance,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'A lista fecha com outra medida cabível, nunca proibida pela lei brasileira.',
    ),
  ],
  28: [
    MarcaGrifoPronto(
      termo: 'Cabe auxílio direto',
      tipo: TipoGrifoPronto.regra,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Sem decisão estrangeira a delibar, a via é o auxílio direto.',
    ),
    MarcaGrifoPronto(
      termo: 'quando a medida não decorrer diretamente de decisão de autoridade jurisdicional estrangeira',
      tipo: TipoGrifoPronto.condicao,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'O pedido não nasce de sentença ou decisão de juiz de fora.',
    ),
    MarcaGrifoPronto(
      termo: 'a ser submetida a juízo de delibação no Brasil',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.essencial,
      anotacao: 'Delibação é o exame da decisão estrangeira para valer aqui.',
    ),
    MarcaGrifoPronto(
      termo: 'juízo de delibação',
      tipo: TipoGrifoPronto.termoChave,
      importancia: ImportanciaGrifoPronto.alta,
      anotacao: 'Se houvesse decisão a delibar, o caminho seria homologação, não auxílio direto.',
    ),
  ],
};

List<MarcaGrifoPronto> marcasGrifoPronto(String siglaLei, String numeroArtigo) {
  final numero = numeroArtigoGrifoPronto(numeroArtigo);
  // A tela passa o slug da lei, widget.lei.id, que e a chave do
  // banco. Sigla tambem vale quando ela e o proprio slug, CP,
  // CPC, CC. CF/88 vira cf88.
  final slug = siglaLei.trim().toLowerCase().replaceAll('/', '');
  final asset = _marcasPorLei[slug]?[chaveGrifoPronto(numeroArtigo)];
  if (asset != null) return asset;
  return switch (slug) {
    'cp' => _marcasCp1a5[numero] ?? const [],
    'cpc' => _marcasCpc1a28[numero] ?? const [],
    _ => const [],
  };
}

List<MarcaGrifoPronto> marcasGrifoProntoCp(
  String siglaLei,
  String numeroArtigo,
) => marcasGrifoPronto(siglaLei, numeroArtigo);

/// Resolve cada termo no texto que esta na tela. Termo nao
/// encontrado nao vira grifo inventado em outro lugar: ele fica
/// fora da lista resolvida e a trava de teste acusa a falta.
List<GrifoProntoResolvido> resolverGrifoPronto({
  required String siglaLei,
  required String numeroArtigo,
  required String textoArtigo,
  bool mostrarRedacao = false,
}) {
  final marcas = marcasGrifoPronto(siglaLei, numeroArtigo);
  if (marcas.isEmpty) return const [];
  final linhas = linhasArtigoVacatio(
    textoArtigo,
    mostrarRedacao: mostrarRedacao,
  );
  final planos = [
    for (final linha in linhas) textoPlanoLinhaArtigoVacatio(linha.texto),
  ];
  final resolvidos = <GrifoProntoResolvido>[];
  for (final marca in marcas) {
    var vista = 0;
    var achou = false;
    for (var i = 0; i < planos.length && !achou; i++) {
      var desde = 0;
      while (true) {
        final inicio = planos[i].indexOf(marca.termo, desde);
        if (inicio < 0) break;
        if (vista == marca.ocorrencia) {
          resolvidos.add(
            GrifoProntoResolvido(
              marca: marca,
              grifo: GrifoTrechoVacatio(
                linha: i,
                inicio: inicio,
                fim: inicio + marca.termo.length,
                cor: marca.tipo.corNome,
                texto: marca.termo,
                origem: 'pronto',
                anotacao: marca.anotacao,
                tags: [marca.tipo.rotulo, marca.importancia.rotulo],
              ),
            ),
          );
          achou = true;
          break;
        }
        vista++;
        desde = inicio + marca.termo.length;
      }
    }
  }
  return resolvidos;
}

List<GrifoProntoResolvido> resolverGrifoProntoCp({
  required String siglaLei,
  required String numeroArtigo,
  required String textoArtigo,
  bool mostrarRedacao = false,
}) => resolverGrifoPronto(
  siglaLei: siglaLei,
  numeroArtigo: numeroArtigo,
  textoArtigo: textoArtigo,
  mostrarRedacao: mostrarRedacao,
);

/// Interruptor no lugar do Ver no Planalto, ao lado do numero do
/// artigo. E uma chavinha de verdade: trilho com bolinha que anda
/// para a direita e acende amarelo como marca-texto quando ativa,
/// e volta para a esquerda apagada quando desativa.
class InterruptorGrifoProntoCp extends StatelessWidget {
  const InterruptorGrifoProntoCp({
    super.key,
    required this.ativo,
    required this.aoTocar,
  });

  final bool ativo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cor = ativo ? const Color(0xFFFDE68A) : Colors.white;
    final semAnimacao = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      toggled: ativo,
      label: ativo
          ? 'Grifo pronto ativado. Toque para desativar.'
          : 'Ativar grifo pronto deste artigo',
      child: Material(
        color: ativo
            ? const Color(0xFFFDE68A).withValues(alpha: .16)
            : const Color(0xFF171717),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          key: const Key('interruptor-grifo-pronto'),
          borderRadius: BorderRadius.circular(999),
          onTap: aoTocar,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: ativo
                    ? const Color(0xFFFDE68A).withValues(alpha: .75)
                    : Colors.white.withValues(alpha: .12),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  ativo ? Icons.highlight : Icons.highlight_outlined,
                  size: 17,
                  color: cor.withValues(alpha: ativo ? 1 : .72),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'Grifo pronto',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.1,
                      fontWeight: FontWeight.w400,
                      color: cor.withValues(alpha: ativo ? 1 : .82),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                AnimatedContainer(
                  key: const Key('chavinha-grifo-pronto'),
                  duration: semAnimacao
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: 42,
                  height: 24,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: ativo
                        ? const Color(0xFFFDE68A)
                        : Colors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: AnimatedAlign(
                    duration: semAnimacao
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: ativo
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: ativo ? const Color(0xFF3A2E05) : Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _seloGrifoPronto(String texto, Color cor) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
  decoration: BoxDecoration(
    color: cor.withValues(alpha: .16),
    borderRadius: BorderRadius.circular(999),
    border: Border.all(color: cor.withValues(alpha: .55)),
  ),
  child: Text(
    texto,
    style: TextStyle(
      fontSize: 11.5,
      height: 1.1,
      fontWeight: FontWeight.w400,
      color: cor,
    ),
  ),
);

/// Lista do grifo pronto dentro do Grifar, nunca embaixo do texto
/// do artigo. A quantidade aparece no selo flutuante do botao
/// Grifar do rodape e tocar aqui abre tipo, importancia e
/// anotacao de cada termo.
class ListaGrifoProntoCp extends StatelessWidget {
  const ListaGrifoProntoCp({
    super.key,
    required this.resolvidos,
    required this.aoTocar,
  });

  final List<GrifoProntoResolvido> resolvidos;
  final ValueChanged<GrifoProntoResolvido> aoTocar;

  @override
  Widget build(BuildContext context) {
    if (resolvidos.isEmpty) return const SizedBox.shrink();
    final tipos = <TipoGrifoPronto>[];
    for (final resolvido in resolvidos) {
      if (!tipos.contains(resolvido.marca.tipo)) {
        tipos.add(resolvido.marca.tipo);
      }
    }
    return Column(
      key: const Key('lista-grifo-pronto'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.highlight, size: 20, color: Color(0xFFFDE68A)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Grifo pronto (${resolvidos.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          'Cada cor diz o papel do trecho na regra. Toque num termo grifado ou numa anotação para abrir o detalhe.',
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: Colors.white.withValues(alpha: .68),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final tipo in tipos)
              _seloGrifoPronto(tipo.rotulo, tipo.corViva),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < resolvidos.length; i++)
          InkWell(
            key: Key('grifo-pronto-item-$i'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => aoTocar(resolvidos[i]),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 5,
                    height: 48,
                    decoration: BoxDecoration(
                      color: resolvidos[i].marca.tipo.corViva,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _seloGrifoPronto(
                              resolvidos[i].marca.tipo.rotulo,
                              resolvidos[i].marca.tipo.corViva,
                            ),
                            _seloGrifoPronto(
                              resolvidos[i].marca.importancia.rotulo,
                              Colors.white,
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          resolvidos[i].marca.termo,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.35,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          resolvidos[i].marca.anotacao,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: Colors.white.withValues(alpha: .74),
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
    );
  }
}

Future<void> abrirDetalheGrifoPronto(
  BuildContext context,
  GrifoProntoResolvido resolvido,
) {
  final marca = resolvido.marca;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1B1B20),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (context) => SafeArea(
      top: false,
      // Rolavel para fonte ampliada nao estourar a folha embaixo,
      // erro de 2 pixels achado na trava do CPC art. 3.
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Grifo pronto',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFFFDE68A),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('fechar-detalhe-grifo-pronto'),
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _seloGrifoPronto(marca.tipo.rotulo, marca.tipo.corViva),
                  _seloGrifoPronto(
                    'Importância ${marca.importancia.rotulo.toLowerCase()}',
                    Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: marca.tipo.corViva.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: marca.tipo.corViva.withValues(alpha: .55),
                  ),
                ),
                child: Text(
                  marca.termo,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                marca.anotacao,
                style: TextStyle(
                  fontSize: 15.5,
                  height: 1.6,
                  color: Colors.white.withValues(alpha: .86),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Este grifo já vem pronto e não altera os grifos que você fez com a canetinha.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: Colors.white.withValues(alpha: .58),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Nomes genericos do grifo automatico, valendo para CP e CPC
/// sem trocar o componente aprovado.
typedef InterruptorGrifoPronto = InterruptorGrifoProntoCp;
typedef ListaGrifoPronto = ListaGrifoProntoCp;
