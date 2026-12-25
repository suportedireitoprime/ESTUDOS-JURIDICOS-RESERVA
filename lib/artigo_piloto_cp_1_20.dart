import 'package:material_ui/material_ui.dart';

import 'artigo_exemplo_imagem.dart';
import 'artigo_folha_mapa_cp.dart';
import 'artigo_piloto_cp_art1.dart';
import 'design_vacatio.dart' show BrilhoAmbiente;
import 'tema_estudos.dart';

/// Artigos 1 a 20 do Codigo Penal com conteudo proprio em todas as
/// abas. Os arts. 1 e 7 mantem o piloto caprichado ja conferido e
/// ganham aqui a ideia central com outras ideias e a alternancia
/// por parte. Os demais nascem no mesmo formato, com conteudo fiel
/// a cada artigo: Ideia e a frase direta, Explicacao unifica o
/// passo a passo com a desmontagem do texto que era do Raio-X,
/// Exemplo mostra o caso, Termos
/// define as palavras, Diferencas compara conceitos parecidos e
/// Pegadinhas guarda os erros de prova, sem repetir a aba vizinha.
int numeroArtigoCp(String artigoNumero) {
  final limpo = artigoNumero
      .trim()
      .toLowerCase()
      .replaceAll('artigo', '')
      .replaceAll('art.', '')
      .replaceAll('º', '')
      .replaceAll('°', '')
      .trim();
  return int.tryParse(limpo) ?? -1;
}

bool ehPilotoCp1a20(String siglaLei, String artigoNumero) {
  if (siglaLei.trim().toUpperCase() != 'CP') return false;
  final numero = numeroArtigoCp(artigoNumero);
  return numero >= 1 && numero <= 20;
}

class ParteArtigoCp {
  const ParteArtigoCp(this.rotulo, this.ideia, this.detalhe);
  final String rotulo;
  final String ideia;
  final String detalhe;
}

class ItemArtigoCp {
  const ItemArtigoCp(this.titulo, this.texto);
  final String titulo;
  final String texto;
}

class ComparativoArtigoCp {
  const ComparativoArtigoCp(
    this.pergunta,
    this.ladoA,
    this.ladoB,
    this.conclusao,
  );
  final String pergunta;
  final ItemArtigoCp ladoA;
  final ItemArtigoCp ladoB;
  final String conclusao;
}

class ConteudoArtigoCp {
  const ConteudoArtigoCp({
    required this.numero,
    required this.titulo,
    required this.ideiaCentral,
    required this.complemento,
    required this.partes,
    required this.explicacaoTitulo,
    required this.explicacaoResumo,
    required this.passos,
    required this.raioTitulo,
    required this.raioResumo,
    required this.raioLinhas,
    required this.exemploTitulo,
    required this.exemploTexto,
    required this.termos,
    required this.diferencas,
    required this.pegadinhas,
  });

  final int numero;
  final String titulo;
  final String ideiaCentral;
  final String complemento;
  final List<ParteArtigoCp> partes;
  final String explicacaoTitulo;
  final String explicacaoResumo;
  final List<ItemArtigoCp> passos;
  final String raioTitulo;
  final String raioResumo;
  final List<ItemArtigoCp> raioLinhas;
  final String exemploTitulo;
  final String exemploTexto;
  final List<ItemArtigoCp> termos;
  final List<ComparativoArtigoCp> diferencas;
  final List<ItemArtigoCp> pegadinhas;
}

ConteudoArtigoCp? conteudoArtigoCp(int numero) => _conteudosCp[numero];

class ConteudoPilotoCp1a20 extends StatelessWidget {
  const ConteudoPilotoCp1a20({
    super.key,
    required this.numeroArtigo,
    required this.aba,
    required this.fonte,
  });

  final String numeroArtigo;
  final String aba;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    final numero = numeroArtigoCp(numeroArtigo);
    final tamanho = fonte.clamp(15.0, 20.0).toDouble();
    // Arts. 1 e 7 ja tem piloto caprichado proprio, com ideia
    // central, outras ideias e alternancia por parte no art. 7.
    if (numero == 1) {
      return ConteudoPilotoArtigoCpArt1(aba: aba, fonte: tamanho);
    }
    if (numero == 7) {
      return ConteudoPilotoArtigoCpArt7(aba: aba, fonte: tamanho);
    }
    final conteudo = _conteudosCp[numero];
    if (conteudo == null) return const SizedBox.shrink();
    return _EntradaCp(
      key: ValueKey('piloto-cp-$numero-$aba'),
      child: switch (aba) {
        'Ideia' => _IdeiaCp(conteudo: conteudo, fonte: tamanho),
        'Entenda' => _EntendaCp(conteudo: conteudo, fonte: tamanho),
        'Explicação' => _ExplicacaoCp(conteudo: conteudo, fonte: tamanho),
        'Exemplo' => _ExemploCp(conteudo: conteudo, fonte: tamanho),
        'Termos' => _ListaCp(
          conteudo: conteudo,
          fonte: tamanho,
          selo: 'TERMOS DO ARTIGO',
          titulo: 'As palavras, sem juridiquês',
          resumo: 'Cada termo aparece no artigo ou é necessário para entender a frase dele sem trocar o sentido.',
          icone: Icons.translate_outlined,
          itens: conteudo.termos,
          chave: 'termos-piloto-cp-art$numero',
        ),
        'Diferenças' => _DiferencasCp(conteudo: conteudo, fonte: tamanho),
        'Pegadinhas' => _ListaCp(
          conteudo: conteudo,
          fonte: tamanho,
          selo: 'PEGADINHAS DO ARTIGO',
          titulo: 'Onde a banca tenta confundir',
          resumo: 'As trocas mais comuns em prova, guardadas só nesta aba, sem repetir a Explicação.',
          icone: Icons.troubleshoot_outlined,
          itens: conteudo.pegadinhas,
          chave: 'pegadinhas-piloto-cp-art$numero',
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _IdeiaCp extends StatelessWidget {
  const _IdeiaCp({required this.conteudo, required this.fonte});
  final ConteudoArtigoCp conteudo;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Ideia e so a central, em card unico direto. Sem Caput, sem
    // Outras ideias e sem alternancia embaixo: Caput, Inciso,
    // Alinea e Paragrafo moram na Explicacao unificada.
    return _CardIdeiaCp(
      fonte: fonte,
      numero: conteudo.numero,
      selo: 'IDEIA CENTRAL',
      frase: conteudo.ideiaCentral,
      complemento: conteudo.complemento,
    );
  }
}

class _CardIdeiaCp extends StatelessWidget {
  const _CardIdeiaCp({
    required this.fonte,
    required this.numero,
    required this.selo,
    required this.frase,
    required this.complemento,
    this.chave,
  });

  final double fonte;
  final int numero;
  final Key? chave;
  final String selo;
  final String frase;
  final String complemento;

  @override
  Widget build(BuildContext context) {
    // Tipografia menor e legivel, correcao de Wesley em
    // 2026-12-23: frase no maximo 19 no celular e 21 em
    // tela larga, complemento acompanhando, sem cortar.
    final telaLarga = MediaQuery.sizeOf(context).width >= 600;
    final tamanhoFrase = (fonte + (telaLarga ? 4 : 3))
        .clamp(18.0, telaLarga ? 21.0 : 19.0)
        .toDouble();
    final tamanhoComplemento =
        fonte.clamp(15.0, telaLarga ? 16.0 : 15.5).toDouble();
    return Container(
      key: chave ?? Key('ideia-card-unico-vermelho-art$numero'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            corPrincipal.withValues(alpha: .24),
            const Color(0xFF202127),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: corPrincipal.withValues(alpha: .42)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: BrilhoAmbiente(
              key: Key('ideia-brilho-painel-inicio-art$numero'),
            ),
          ),
          Padding(
            padding: telaLarga
                ? const EdgeInsets.fromLTRB(22, 22, 22, 22)
                : const EdgeInsets.fromLTRB(18, 20, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: telaLarga ? 42 : 38,
                      height: telaLarga ? 42 : 38,
                      decoration: BoxDecoration(
                        color: corPrincipal.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.lightbulb_outline,
                        color: corPrincipalClara,
                        size: telaLarga ? 23 : 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        selo,
                        style: const TextStyle(
                          color: corPrincipalClara,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .8,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: telaLarga ? 16 : 14),
                SelectableText(
                  frase,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: tamanhoFrase,
                    height: 1.42,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  complemento,
                  style: TextStyle(
                    color: const Color(0xFFD7DAE0),
                    fontSize: tamanhoComplemento,
                    height: 1.55,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

typedef _EntendaCp = _ExplicacaoCp;

class _ExplicacaoCp extends StatelessWidget {
  const _ExplicacaoCp({required this.conteudo, required this.fonte});
  final ConteudoArtigoCp conteudo;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Folha unica da aba Entenda, unificando explicacao, Raio-X
    // e palavras do artigo: central, passo a passo, desmontagem
    // em pergunta e resposta, todas as partes visiveis de uma vez
    // e os termos no fim, sem alternancia escondendo Inciso,
    // Alinea ou Paragrafo e sem repetir as partes. Pegadinha nao
    // entra, porque ja tem aba propria a direita.
    return FolhaMapaArtigoCp(
      numero: conteudo.numero,
      formato: 'Entenda',
      tituloCentral: conteudo.titulo,
      resumoCentral: conteudo.explicacaoResumo,
      fonte: fonte,
      ramos: [
        RamoFolhaMapaArtigoCp(
          titulo: 'Central',
          palavraChave: conteudo.ideiaCentral,
          resumo: conteudo.complemento,
          icone: Icons.hub_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Passo a passo',
          palavraChave: conteudo.explicacaoTitulo,
          resumo: 'A ordem de conferir o caso, sem pular etapa.',
          icone: Icons.route_outlined,
          itens: [
            for (final passo in conteudo.passos)
              '${passo.titulo}: ${passo.texto}',
          ],
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Desmontando o artigo',
          palavraChave: conteudo.raioTitulo,
          resumo: conteudo.raioResumo,
          icone: Icons.radar_outlined,
          itens: [
            for (final linha in conteudo.raioLinhas)
              '${linha.titulo}: ${linha.texto}',
          ],
        ),
        for (final parte in conteudo.partes)
          RamoFolhaMapaArtigoCp(
            titulo: parte.rotulo,
            palavraChave: parte.ideia,
            resumo: parte.detalhe,
          ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Palavras do artigo',
          palavraChave: 'Sem juridiquês',
          resumo: 'Os termos que aparecem no artigo ou são necessários para entender a frase dele sem trocar o sentido.',
          icone: Icons.translate_outlined,
          itens: [
            for (final termo in conteudo.termos)
              '${termo.titulo}: ${termo.texto}',
          ],
        ),
      ],
    );
  }
}

class _ExemploCp extends StatelessWidget {
  const _ExemploCp({required this.conteudo, required this.fonte});
  final ConteudoArtigoCp conteudo;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Exemplo na mesma folha completa: cena, decisao do artigo e
    // aplicacao parte por parte, tudo de uma vez.
    return FolhaMapaArtigoCp(
      numero: conteudo.numero,
      formato: 'Exemplo',
      tituloCentral: conteudo.titulo,
      resumoCentral: '', // regra 297: exemplo uma vez so, no ramo Cena
      fonte: fonte,
      mostrarPersonagem: false,
      imagemCena: ImagemExemploArtigoCp(
        numero: conteudo.numero,
        titulo: conteudo.exemploTitulo,
      ),
      ramos: [
        RamoFolhaMapaArtigoCp(
          titulo: 'Cena',
          palavraChave: conteudo.exemploTitulo,
          resumo: conteudo.exemploTexto,
          icone: Icons.play_circle_outline,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Como o artigo decide',
          palavraChave: conteudo.ideiaCentral,
          resumo: conteudo.complemento,
          icone: Icons.balance_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Aplicação parte por parte',
          palavraChave: 'Onde a cena encosta no artigo',
          resumo:
              'Cada parte abaixo mostra o papel dela quando a cena acontece.',
          icone: Icons.account_tree_outlined,
          itens: [
            for (final parte in conteudo.partes)
              '${parte.rotulo}: ${parte.ideia} ${parte.detalhe}',
          ],
        ),
      ],
    );
  }
}

class _ListaCp extends StatelessWidget {
  const _ListaCp({
    required this.conteudo,
    required this.fonte,
    required this.selo,
    required this.titulo,
    required this.resumo,
    required this.icone,
    required this.itens,
    required this.chave,
  });

  final ConteudoArtigoCp conteudo;
  final double fonte;
  final String selo;
  final String titulo;
  final String resumo;
  final IconData icone;
  final List<ItemArtigoCp> itens;
  final String chave;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: Key(chave),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CabecalhoCp(icone: icone, selo: selo, titulo: titulo, resumo: resumo),
        const SizedBox(height: 16),
        _GradeCp(
          filhos: [
            for (final item in itens)
              _CardCp(fonte: fonte, titulo: item.titulo, texto: item.texto),
          ],
        ),
      ],
    );
  }
}

class _DiferencasCp extends StatelessWidget {
  const _DiferencasCp({required this.conteudo, required this.fonte});
  final ConteudoArtigoCp conteudo;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: Key('diferencas-piloto-cp-art${conteudo.numero}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CabecalhoCp(
          icone: Icons.compare_arrows_outlined,
          selo: 'DIFERENÇAS DO ARTIGO',
          titulo: 'Conceitos parecidos, separados',
          resumo: 'Cada comparativo mostra o critério que separa os dois lados e fecha com a conclusão curta.',
        ),
        const SizedBox(height: 16),
        for (final comparativo in conteudo.diferencas) ...[
          _ComparativoCp(comparativo: comparativo, fonte: fonte),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _ComparativoCp extends StatelessWidget {
  const _ComparativoCp({required this.comparativo, required this.fonte});
  final ComparativoArtigoCp comparativo;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: .1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            comparativo.pergunta,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          _GradeCp(
            filhos: [
              _CardCp(
                fonte: fonte,
                titulo: comparativo.ladoA.titulo,
                texto: comparativo.ladoA.texto,
              ),
              _CardCp(
                fonte: fonte,
                titulo: comparativo.ladoB.titulo,
                texto: comparativo.ladoB.texto,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            comparativo.conclusao,
            style: TextStyle(
              color: const Color(0xFFD7DAE0),
              fontSize: fonte,
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _CabecalhoCp extends StatelessWidget {
  const _CabecalhoCp({
    required this.icone,
    required this.selo,
    required this.titulo,
    required this.resumo,
  });

  final IconData icone;
  final String selo;
  final String titulo;
  final String resumo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            corPrincipal.withValues(alpha: .24),
            const Color(0xFF202127),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: corPrincipal.withValues(alpha: .42)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: corPrincipal.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icone, color: corPrincipalClara, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  selo,
                  style: const TextStyle(
                    color: corPrincipalClara,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            resumo,
            style: const TextStyle(
              color: Color(0xFFD7DAE0),
              fontSize: 15.5,
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _GradeCp extends StatelessWidget {
  const _GradeCp({required this.filhos});
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final escala = MediaQuery.textScalerOf(context).scale(1);
        final duasColunas = constraints.maxWidth >= 560 && escala <= 1.15;
        if (!duasColunas) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < filhos.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                filhos[i],
              ],
            ],
          );
        }
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final filho in filhos)
              SizedBox(width: (constraints.maxWidth - 12) / 2, child: filho),
          ],
        );
      },
    );
  }
}

class _CardCp extends StatelessWidget {
  const _CardCp({
    required this.fonte,
    required this.titulo,
    required this.texto,
    this.destaque = false,
  });

  final double fonte;
  final String titulo;
  final String texto;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: destaque
            ? corPrincipal.withValues(alpha: .14)
            : const Color(0xFF202127),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: destaque
              ? corPrincipal.withValues(alpha: .38)
              : Colors.white.withValues(alpha: .09),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              height: 1.3,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            texto,
            style: TextStyle(
              color: const Color(0xFFD7DAE0),
              fontSize: fonte,
              height: 1.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntradaCp extends StatelessWidget {
  const _EntradaCp({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, valor, filho) => Opacity(
        opacity: valor,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - valor)),
          child: filho,
        ),
      ),
      child: child,
    );
  }
}

const _conteudosCp = <int, ConteudoArtigoCp>{
  2: ConteudoArtigoCp(
    numero: 2,
    titulo: "Lei penal no tempo",
    ideiaCentral: "Se a lei nova ajuda quem já fez o fato, ela vale também para esse fato antigo.",
    complemento: "Na prática, a pessoa para de cumprir a pena, se aquilo deixou de ser crime, ou cumpre uma pena menor, se a lei nova só diminuiu a pena.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Se deixou de ser crime, ninguém continua sendo punido por isso.",
        "É a primeira parte do artigo: fato que a lei nova deixou de tratar como crime não pode mais gerar pena, nem manter os efeitos penais de uma condenação antiga.",
      ),
      ParteArtigoCp(
        "Parágrafo único",
        "Se a lei nova só melhorou, ela também alcança o fato antigo.",
        "Vale para qualquer melhora, como pena menor, e vale mesmo que a pessoa já tenha sido condenada de vez, sem poder mais recorrer.",
      ),
    ],
    explicacaoTitulo: "As duas datas que decidem",
    explicacaoResumo: "Pense em duas datas: o dia em que a pessoa fez o fato e o dia em que a lei nova começou a valer. Se a lei nova é melhor para ela, usa-se a lei nova, mesmo que o fato tenha acontecido antes.",
    passos: [
      ItemArtigoCp(
        "1. Veja a data do fato",
        "Naquele dia, aquilo era crime? Qual era a pena prevista?",
      ),
      ItemArtigoCp(
        "2. Veja o que a lei nova mudou",
        "Ela apagou o crime ou só diminuiu a pena? São dois casos diferentes.",
      ),
      ItemArtigoCp(
        "3. Caso 1, o crime deixou de existir",
        "A pessoa para de cumprir a pena e a condenação penal deixa de valer. É como se o crime tivesse sido apagado.",
      ),
      ItemArtigoCp(
        "4. Caso 2, a pena ficou menor",
        "O crime continua existindo, mas a pessoa cumpre a pena nova, que é menor.",
      ),
      ItemArtigoCp(
        "5. E se a pessoa já foi condenada de vez?",
        "Vale do mesmo jeito. Mesmo sem poder mais recorrer, a lei nova boa alcança o fato antigo.",
      ),
    ],
    raioTitulo: "Os dois casos, separados",
    raioResumo: "A primeira parte do artigo cuida do crime que deixou de existir. A segunda parte cuida de qualquer lei nova que melhore a situação da pessoa.",
    raioLinhas: [
      ItemArtigoCp(
        "E se a lei nova piorar para a pessoa?",
        "Aí ela não volta. Lei nova mais dura só vale para fato feito depois dela.",
      ),
      ItemArtigoCp(
        "Vale mesmo depois da condenação definitiva?",
        "Vale. Condenação definitiva é aquela em que não cabe mais recurso, e mesmo assim a lei nova boa alcança o fato.",
      ),
      ItemArtigoCp(
        "A pessoa sai da prisão na hora?",
        "A pena deixa de poder ser cumprida. Na prática, o juiz reconhece isso no processo e manda soltar, se a pessoa estiver presa só por esse fato.",
      ),
      ItemArtigoCp(
        "E o dinheiro do prejuízo causado?",
        "Esse não some sozinho. O que acaba é a pena e os efeitos penais da condenação. A cobrança do prejuízo segue o caminho dela.",
      ),
    ],
    exemploTitulo: "O caso do Carlos",
    exemploTexto: "Carlos fez em 2020 uma conduta que na época era crime e foi condenado a cumprir pena. Em 2026, uma lei nova deixou de tratar aquela conduta como crime. Pelo art. 2º, Carlos para de cumprir a pena, porque aquilo que ele fez não é mais crime. Se a lei de 2026 só tivesse diminuído a pena, Carlos continuaria condenado, mas cumpriria a pena nova, menor.",
    termos: [
      ItemArtigoCp(
        "Abolitio criminis",
        "Nome que os juristas dão quando a lei nova apaga um crime, ou seja, aquilo deixa de ser crime.",
      ),
      ItemArtigoCp(
        "Lei mais favorável",
        "Lei nova que melhora a situação da pessoa de qualquer jeito, como uma pena menor.",
      ),
      ItemArtigoCp(
        "Retroatividade benéfica",
        "Nome difícil para uma ideia simples: a lei nova boa volta no tempo e alcança o fato antigo.",
      ),
      ItemArtigoCp(
        "Condenação definitiva",
        "Quando a pessoa já foi condenada e não cabe mais recurso. Mesmo assim, a lei nova boa alcança o fato.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Apagar o crime é o mesmo que diminuir a pena?",
        ItemArtigoCp(
          "Apagar o crime",
          "Aquilo deixa de ser crime. A pessoa para de cumprir a pena e a condenação penal deixa de valer.",
        ),
        ItemArtigoCp(
          "Diminuir a pena",
          "Aquilo continua sendo crime, mas a pessoa cumpre a pena nova, menor.",
        ),
        "Os dois ajudam, mas só apagar o crime acaba com a condenação penal.",
      ),
      ComparativoArtigoCp(
        "Lei nova boa volta, e a lei nova dura?",
        ItemArtigoCp(
          "Lei nova boa",
          "Volta no tempo e ajuda quem fez o fato antes.",
        ),
        ItemArtigoCp(
          "Lei nova mais dura",
          "Não volta. Só vale para fato feito depois dela.",
        ),
        "Lei penal nova só volta no tempo para ajudar, nunca para prejudicar.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Já fui condenado de vez, perdi o benefício?",
        "Não. Mesmo com a condenação definitiva, a lei nova boa alcança o fato antigo.",
      ),
      ItemArtigoCp(
        "Lei nova mais dura também volta?",
        "Não. Se a lei nova piora a situação da pessoa, ela só vale para o futuro.",
      ),
      ItemArtigoCp(
        "Apagou o crime, apaga também a dívida do prejuízo?",
        "Não sozinha. O que acaba é a pena e os efeitos penais. A cobrança do prejuízo continua pelo caminho dela.",
      ),
      ItemArtigoCp(
        "Qualquer lei nova ajuda?",
        "Só se, no caso daquela pessoa, a lei nova realmente melhorar a situação dela. É preciso comparar a lei antiga com a nova.",
      ),
    ],
  ),
  3: ConteudoArtigoCp(
    numero: 3,
    titulo: "Lei excepcional ou temporária",
    ideiaCentral: "Lei feita para um período ou uma emergência continua valendo para o fato praticado durante a vigência dela.",
    complemento: "Mesmo depois que o prazo acaba ou a emergência passa, quem praticou o fato naquela época responde por ela.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Acabou a vigência, mas a lei ainda alcança o fato da época dela.",
        "A lei excepcional ou temporária aplica-se ao fato praticado durante sua vigência, ainda que o período tenha decorrido ou as circunstâncias tenham cessado.",
      ),
    ],
    explicacaoTitulo: "Olhar a data do fato",
    explicacaoResumo: "A pergunta central é simples: o fato aconteceu enquanto a lei excepcional ou temporária estava valendo?",
    passos: [
      ItemArtigoCp(
        "Identifique o tipo de lei",
        "Ela nasceu para um prazo certo ou para uma circunstância excepcional?",
      ),
      ItemArtigoCp(
        "Confira a data do fato",
        "O fato foi praticado durante a vigência dela?",
      ),
      ItemArtigoCp(
        "Aplique mesmo depois do fim",
        "Se foi, ela continua aplicável àquele fato, ainda que já tenha acabado.",
      ),
    ],
    raioTitulo: "Uma exceção à volta benéfica",
    raioResumo: "Aqui a lei antiga não é afastada só porque acabou. Ela foi feita para valer naquele período.",
    raioLinhas: [
      ItemArtigoCp(
        "O que é lei temporária?",
        "Lei com período de duração determinado.",
      ),
      ItemArtigoCp(
        "O que é lei excepcional?",
        "Lei feita para circunstâncias especiais, como uma emergência.",
      ),
      ItemArtigoCp(
        "Depois que acaba, some?",
        "Não para o fato praticado durante a vigência.",
      ),
      ItemArtigoCp(
        "E fato depois do fim?",
        "Não é alcançado por ela, porque já não estava vigente.",
      ),
    ],
    exemploTitulo: "Regra só durante a emergência",
    exemploTexto: "Durante uma calamidade, uma lei temporária pune certa conduta. Quem a pratica naquele período responde por ela mesmo se o julgamento ocorrer depois que a calamidade acabou.",
    termos: [
      ItemArtigoCp(
        "Lei temporária",
        "Lei com prazo de vigência determinado desde o nascimento.",
      ),
      ItemArtigoCp(
        "Lei excepcional",
        "Lei criada para uma situação anormal e passageira.",
      ),
      ItemArtigoCp("Vigência", "Período em que a lei está valendo."),
      ItemArtigoCp(
        "Ultratividade",
        "Continuação da aplicação da lei a fato da época dela, mesmo depois do fim.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Lei temporária e lei excepcional são iguais?",
        ItemArtigoCp("Temporária", "Nasce com prazo certo de duração."),
        ItemArtigoCp(
          "Excepcional",
          "Nasce por causa de uma circunstância especial.",
        ),
        "O motivo muda, mas o efeito do art. 3º é o mesmo.",
      ),
      ComparativoArtigoCp(
        "E a lei comum revogada?",
        ItemArtigoCp(
          "Lei comum",
          "Lei posterior mais favorável pode beneficiar o fato antigo.",
        ),
        ItemArtigoCp(
          "Lei temporária ou excepcional",
          "Continua alcançando o fato praticado na vigência dela.",
        ),
        "O art. 3º é uma exceção à lógica do art. 2º.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Não é retroatividade da lei grave",
        "A lei já valia quando o fato aconteceu, por isso alcança o caso.",
      ),
      ItemArtigoCp(
        "Fato fora da vigência fica fora",
        "Se o fato foi depois do fim, a lei temporária não se aplica.",
      ),
      ItemArtigoCp(
        "O fim da emergência não apaga o fato",
        "Cessada a circunstância, o fato da época continua punível por ela.",
      ),
    ],
  ),
  4: ConteudoArtigoCp(
    numero: 4,
    titulo: "Tempo do crime",
    ideiaCentral: "O crime conta como praticado no momento da ação ou da omissão, não no momento do resultado.",
    complemento: "Mesmo que a morte, o dano ou outro resultado venha dias depois, o tempo do crime é o da conduta.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Vale a hora da conduta, não a hora do resultado.",
        "Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.",
      ),
    ],
    explicacaoTitulo: "Separar conduta e resultado",
    explicacaoResumo: "A lei escolhe um marco único para dizer quando o crime foi praticado: a ação ou a omissão.",
    passos: [
      ItemArtigoCp(
        "Ache a conduta",
        "Quando a pessoa agiu ou deixou de agir quando devia?",
      ),
      ItemArtigoCp(
        "Ignore a data do resultado para este fim",
        "O resultado pode vir depois, sem mudar o tempo do crime.",
      ),
      ItemArtigoCp(
        "Use esse marco",
        "É ele que ajuda a decidir, por exemplo, qual lei estava vigente.",
      ),
    ],
    raioTitulo: "A teoria adotada é a da atividade",
    raioResumo: "O Código Penal olha para a atividade do agente, não para o resultado nem para os dois momentos juntos.",
    raioLinhas: [
      ItemArtigoCp("Qual momento conta?", "O da ação ou da omissão."),
      ItemArtigoCp(
        "E se o resultado vier depois?",
        "Não muda o tempo do crime.",
      ),
      ItemArtigoCp(
        "Isso decide a lei aplicável?",
        "Ajuda, porque a lei anterior é conferida na data da conduta.",
      ),
      ItemArtigoCp(
        "Omissão também conta?",
        "Conta, no momento em que a pessoa deixou de agir.",
      ),
    ],
    exemploTitulo: "Disparo hoje, morte depois",
    exemploTexto: "Uma pessoa atira em outra no último dia de vigência de uma lei. A vítima morre dias depois, já sob lei nova. Para o tempo do crime, vale o dia do disparo.",
    termos: [
      ItemArtigoCp("Ação", "Conduta positiva, fazer alguma coisa."),
      ItemArtigoCp("Omissão", "Deixar de fazer o que devia ser feito."),
      ItemArtigoCp(
        "Resultado",
        "Consequência do crime, como a morte ou o dano.",
      ),
      ItemArtigoCp(
        "Teoria da atividade",
        "Regra que fixa o tempo do crime no momento da conduta.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Tempo do crime e lugar do crime são a mesma coisa?",
        ItemArtigoCp("Tempo, art. 4º", "Momento da ação ou da omissão."),
        ItemArtigoCp(
          "Lugar, art. 6º",
          "Onde ocorreu a conduta ou o resultado.",
        ),
        "Um responde quando, o outro responde onde.",
      ),
      ComparativoArtigoCp(
        "Conduta e resultado têm o mesmo peso aqui?",
        ItemArtigoCp("Conduta", "É o marco escolhido pelo art. 4º."),
        ItemArtigoCp(
          "Resultado",
          "Pode vir depois, sem mudar o tempo do crime.",
        ),
        "Para o tempo, só a conduta manda.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Resultado tardio não muda a data",
        "A morte posterior não empurra o tempo do crime para depois.",
      ),
      ItemArtigoCp(
        "Omissão tem momento próprio",
        "Conta quando a pessoa devia agir e não agiu.",
      ),
      ItemArtigoCp(
        "Não confundir com consumação",
        "O tempo do crime não é, sozinho, a definição de crime consumado do art. 14.",
      ),
    ],
  ),
  5: ConteudoArtigoCp(
    numero: 5,
    titulo: "Territorialidade",
    ideiaCentral:
        "Crime cometido no território nacional é julgado pela lei brasileira.",
    complemento: "Entram também embarcações e aeronaves brasileiras nas hipóteses do artigo, sem prejuízo de tratados e regras internacionais.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "No Brasil, vale a lei brasileira.",
        "Aplica-se a lei brasileira, sem prejuízo de convenções, tratados e regras de direito internacional, ao crime cometido no território nacional.",
      ),
      ParteArtigoCp(
        "Parágrafo 1º",
        "Navio e avião brasileiros podem ser extensão do território.",
        "Embarcações e aeronaves brasileiras públicas ou a serviço do governo são extensão do território onde quer que estejam. As mercantes ou privadas também, no espaço aéreo correspondente ou em alto-mar.",
      ),
      ParteArtigoCp(
        "Parágrafo 2º",
        "Crime em navio ou avião estrangeiro privado aqui também pode cair na lei brasileira.",
        "Vale para aeronave estrangeira privada em pouso ou em voo no espaço aéreo brasileiro e embarcação estrangeira privada em porto ou mar territorial do Brasil.",
      ),
    ],
    explicacaoTitulo: "Primeiro, onde o crime foi cometido",
    explicacaoResumo: "Se o lugar é território nacional, ou extensão dele nas hipóteses da lei, a lei brasileira se aplica.",
    passos: [
      ItemArtigoCp("Localize o crime", "Ele ocorreu no território nacional?"),
      ItemArtigoCp(
        "Confira a extensão",
        "Foi em embarcação ou aeronave brasileira nas hipóteses do parágrafo 1º?",
      ),
      ItemArtigoCp(
        "Confira o estrangeiro aqui",
        "Foi em aeronave ou embarcação estrangeira privada nas hipóteses do parágrafo 2º?",
      ),
    ],
    raioTitulo: "O território vai além do mapa",
    raioResumo: "A lei trata certos navios e aviões como extensão do território nacional para efeitos penais.",
    raioLinhas: [
      ItemArtigoCp(
        "Qual é a regra geral?",
        "Crime no território nacional, lei brasileira.",
      ),
      ItemArtigoCp(
        "Tratado pode afastar?",
        "A aplicação é sem prejuízo de convenções, tratados e regras internacionais.",
      ),
      ItemArtigoCp(
        "Avião brasileiro público lá fora?",
        "É extensão do território nacional onde quer que se encontre.",
      ),
      ItemArtigoCp(
        "Navio estrangeiro privado em porto brasileiro?",
        "A lei brasileira também se aplica ao crime a bordo.",
      ),
    ],
    exemploTitulo: "Crime em avião brasileiro",
    exemploTexto: "Um crime é cometido em aeronave brasileira pública durante voo fora do país. Para efeitos penais, ela é extensão do território nacional e vale a lei brasileira.",
    termos: [
      ItemArtigoCp(
        "Territorialidade",
        "Aplicação da lei do lugar onde o crime foi cometido.",
      ),
      ItemArtigoCp(
        "Território nacional",
        "Espaço do Brasil, com as extensões previstas em lei.",
      ),
      ItemArtigoCp(
        "Alto-mar",
        "Parte do mar fora do mar territorial de qualquer país.",
      ),
      ItemArtigoCp(
        "Mar territorial",
        "Faixa de mar sob soberania do país costeiro.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Territorialidade e extraterritorialidade?",
        ItemArtigoCp(
          "Territorialidade, art. 5º",
          "Crime no território nacional ou sua extensão.",
        ),
        ItemArtigoCp(
          "Extraterritorialidade, art. 7º",
          "Crime no estrangeiro alcançado pela lei brasileira.",
        ),
        "O lugar do crime separa os dois artigos.",
      ),
      ComparativoArtigoCp(
        "Avião público e avião privado brasileiro?",
        ItemArtigoCp(
          "Público ou a serviço do governo",
          "Extensão do território onde quer que esteja.",
        ),
        ItemArtigoCp(
          "Mercante ou privado",
          "Extensão no espaço aéreo correspondente ou em alto-mar, conforme o caso.",
        ),
        "A natureza da aeronave ou embarcação muda a hipótese.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Tratado entra na conta",
        "A regra vale sem prejuízo de tratados e regras internacionais.",
      ),
      ItemArtigoCp(
        "Estrangeiro aqui não fica automaticamente fora",
        "Aeronave e embarcação estrangeiras privadas têm hipóteses próprias no parágrafo 2º.",
      ),
      ItemArtigoCp(
        "Extensão não é qualquer lugar",
        "Navio e avião privados brasileiros dependem da hipótese escrita no parágrafo 1º.",
      ),
    ],
  ),
  6: ConteudoArtigoCp(
    numero: 6,
    titulo: "Lugar do crime",
    ideiaCentral: "O crime conta como praticado onde houve a conduta e também onde o resultado ocorreu ou deveria ocorrer.",
    complemento: "Se a ação foi num lugar e o resultado em outro, os dois lugares contam para definir o lugar do crime.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Conduta e resultado definem o lugar.",
        "Considera-se praticado o crime no lugar em que ocorreu a ação ou omissão, no todo ou em parte, bem como onde se produziu ou deveria produzir-se o resultado.",
      ),
    ],
    explicacaoTitulo: "Procurar os dois pontos",
    explicacaoResumo: "A lei não escolhe só a conduta nem só o resultado. Ela aceita os dois como lugar do crime.",
    passos: [
      ItemArtigoCp(
        "Onde foi a conduta?",
        "A ação ou omissão, no todo ou em parte, marca um lugar do crime.",
      ),
      ItemArtigoCp(
        "Onde foi o resultado?",
        "Onde ele se produziu ou deveria se produzir marca outro.",
      ),
      ItemArtigoCp(
        "Junte os lugares",
        "Se forem diferentes, o crime é considerado praticado nos dois.",
      ),
    ],
    raioTitulo: "A teoria adotada é a da ubiquidade",
    raioResumo: "Ubiquidade aqui quer dizer estar em mais de um lugar para fins penais: conduta e resultado.",
    raioLinhas: [
      ItemArtigoCp("Só o resultado conta?", "Não. A conduta também conta."),
      ItemArtigoCp(
        "Conduta em parte já basta?",
        "Basta, o texto diz no todo ou em parte.",
      ),
      ItemArtigoCp(
        "Resultado que não veio conta?",
        "Conta o lugar onde ele deveria produzir-se.",
      ),
      ItemArtigoCp(
        "Para que serve?",
        "Ajuda a decidir a lei aplicável e a competência.",
      ),
    ],
    exemploTitulo: "Disparo de um lado, morte do outro",
    exemploTexto: "Uma pessoa atira de um município e a vítima é atingida e morre em outro. O lugar do crime abrange o lugar do disparo e o lugar do resultado.",
    termos: [
      ItemArtigoCp(
        "Lugar do crime",
        "Local considerado pela lei como onde o crime foi praticado.",
      ),
      ItemArtigoCp(
        "Ubiquidade",
        "Teoria que aceita conduta e resultado como lugares do crime.",
      ),
      ItemArtigoCp(
        "Ação ou omissão",
        "Conduta de fazer ou de deixar de fazer.",
      ),
      ItemArtigoCp(
        "Resultado",
        "Consequência que o crime produziu ou deveria produzir.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Lugar do crime e tempo do crime?",
        ItemArtigoCp("Lugar, art. 6º", "Conduta e resultado contam."),
        ItemArtigoCp("Tempo, art. 4º", "Só o momento da conduta conta."),
        "No lugar a lei é ampla, no tempo ela escolhe a conduta.",
      ),
      ComparativoArtigoCp(
        "Resultado esperado e resultado ocorrido?",
        ItemArtigoCp("Ocorrido", "Onde o resultado realmente se produziu."),
        ItemArtigoCp(
          "Esperado",
          "Onde ele deveria produzir-se, mesmo sem ocorrer.",
        ),
        "Os dois lugares entram na regra.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Parte da conduta já marca lugar",
        "Não precisa a ação inteira acontecer naquele lugar.",
      ),
      ItemArtigoCp(
        "Resultado frustrado ainda aponta lugar",
        "Vale onde o resultado deveria produzir-se.",
      ),
      ItemArtigoCp(
        "Não é só onde a vítima estava",
        "O lugar da conduta também é lugar do crime.",
      ),
    ],
  ),
  8: ConteudoArtigoCp(
    numero: 8,
    titulo: "Pena cumprida no estrangeiro",
    ideiaCentral: "Pena já cumprida fora do Brasil não é ignorada quando o Brasil pune o mesmo crime.",
    complemento: "Se as penas forem diferentes, a cumprida lá fora atenua a brasileira. Se forem idênticas, ela é computada nela.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "O que já foi cumprido lá fora conta aqui.",
        "A pena cumprida no estrangeiro atenua a pena imposta no Brasil pelo mesmo crime, quando diversas, ou nela é computada, quando idênticas.",
      ),
      ParteArtigoCp(
        "Penas diversas",
        "Pena diferente lá fora reduz a pena daqui.",
        "Quando as penas são diversas, a pena cumprida no estrangeiro atenua, isto é, diminui a pena imposta no Brasil pelo mesmo crime.",
      ),
      ParteArtigoCp(
        "Penas idênticas",
        "Pena igual lá fora entra na conta daqui.",
        "Quando as penas são idênticas, a pena cumprida no estrangeiro é computada na pena imposta no Brasil, descontando o que já foi cumprido.",
      ),
      ParteArtigoCp(
        "Mesmo crime",
        "O desconto só vale pelo mesmo crime.",
        "O texto exige que a pena cumprida no estrangeiro seja pelo mesmo crime punido no Brasil. Crime diferente não entra nessa conta.",
      ),
    ],
    explicacaoTitulo: "Comparar as duas penas",
    explicacaoResumo: "O artigo evita punir duas vezes sem desconto pelo mesmo crime, comparando a pena cumprida fora com a imposta no Brasil.",
    passos: [
      ItemArtigoCp(
        "Confira se é o mesmo crime",
        "A pena cumprida no estrangeiro precisa ser pelo mesmo crime.",
      ),
      ItemArtigoCp("Compare as penas", "Elas são diversas ou idênticas?"),
      ItemArtigoCp(
        "Aplique o desconto",
        "Diversas, atenua a brasileira. Idênticas, computa o tempo já cumprido.",
      ),
    ],
    raioTitulo: "Dois tratamentos, um objetivo",
    raioResumo: "A lei separa pena diversa de pena idêntica para decidir como o cumprimento lá fora entra na conta.",
    raioLinhas: [
      ItemArtigoCp(
        "Penas diversas, o que ocorre?",
        "A cumprida no estrangeiro atenua a imposta no Brasil.",
      ),
      ItemArtigoCp(
        "Penas idênticas, o que ocorre?",
        "A cumprida lá fora é computada na brasileira.",
      ),
      ItemArtigoCp(
        "Precisa ser o mesmo crime?",
        "Precisa. O texto fala pelo mesmo crime.",
      ),
      ItemArtigoCp(
        "A pena estrangeira some?",
        "Não. Ela entra na conta do Brasil.",
      ),
    ],
    exemploTitulo: "Parte da pena já cumprida fora",
    exemploTexto: "Uma pessoa cumpriu parte da pena no estrangeiro pelo mesmo crime e depois é condenada no Brasil. Esse cumprimento atenua ou é computado, conforme as penas sejam diversas ou idênticas.",
    termos: [
      ItemArtigoCp("Atenuar", "Reduzir a pena imposta."),
      ItemArtigoCp(
        "Computar",
        "Descontar o tempo já cumprido da pena a cumprir.",
      ),
      ItemArtigoCp("Penas diversas", "Penas de natureza ou medida diferente."),
      ItemArtigoCp(
        "Penas idênticas",
        "Penas iguais, em que o tempo cumprido entra na conta.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Atenuar e computar são iguais?",
        ItemArtigoCp(
          "Atenuar",
          "Penas diversas, a cumprida fora reduz a brasileira.",
        ),
        ItemArtigoCp(
          "Computar",
          "Penas idênticas, o tempo cumprido é descontado.",
        ),
        "A comparação das penas decide o caminho.",
      ),
      ComparativoArtigoCp(
        "Mesmo crime e crime diferente?",
        ItemArtigoCp("Mesmo crime", "A pena cumprida fora entra na conta."),
        ItemArtigoCp("Crime diferente", "Não é a hipótese do art. 8º."),
        "Sem mesmo crime, não há esse desconto.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Não é perdão da pena brasileira",
        "A pena do Brasil continua, com atenuação ou cômputo.",
      ),
      ItemArtigoCp(
        "Identidade das penas importa",
        "Diversas e idênticas recebem tratamento diferente.",
      ),
      ItemArtigoCp(
        "Crime diferente não entra",
        "O desconto é pelo mesmo crime.",
      ),
    ],
  ),
  9: ConteudoArtigoCp(
    numero: 9,
    titulo: "Eficácia de sentença estrangeira",
    ideiaCentral: "Sentença penal estrangeira pode valer no Brasil depois de homologada, para efeitos civis ou medida de segurança.",
    complemento: "A homologação depende de pedido da parte interessada ou de tratado de extradição, ou requisição do Ministro da Justiça.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Homologar é reconhecer a sentença estrangeira aqui.",
        "A sentença estrangeira pode ser homologada no Brasil quando a lei brasileira produziria as mesmas consequências no caso.",
      ),
      ParteArtigoCp(
        "Inciso I",
        "Efeitos civis podem ser exigidos aqui.",
        "A homologação pode obrigar o condenado à reparação do dano, a restituições e a outros efeitos civis.",
      ),
      ParteArtigoCp(
        "Inciso II",
        "Medida de segurança também pode ser imposta aqui.",
        "A homologação pode sujeitar o condenado a medida de segurança.",
      ),
      ParteArtigoCp(
        "Parágrafo único",
        "A homologação tem requisitos próprios.",
        "Ela depende de pedido da parte interessada para os efeitos civis e, para os outros efeitos, de tratado de extradição ou requisição do Ministro da Justiça.",
      ),
      ParteArtigoCp(
        "Parágrafo único, Alínea a",
        "Efeito civil pede iniciativa de quem tem interesse.",
        "Para reparação, restituições e outros efeitos civis, é preciso pedido da parte interessada.",
      ),
      ParteArtigoCp(
        "Parágrafo único, Alínea b",
        "Outros efeitos pedem tratado ou requisição oficial.",
        "Sem tratado de extradição com o país da sentença, é preciso requisição do Ministro da Justiça.",
      ),
    ],
    explicacaoTitulo: "Reconhecer para produzir efeito",
    explicacaoResumo: "A sentença estrangeira não produz esses efeitos automaticamente. Ela passa pela homologação e pelos requisitos do parágrafo único.",
    passos: [
      ItemArtigoCp(
        "Confira a equivalência",
        "A lei brasileira produziria as mesmas consequências no caso?",
      ),
      ItemArtigoCp(
        "Veja o efeito pretendido",
        "Efeito civil do inciso I ou medida de segurança do inciso II?",
      ),
      ItemArtigoCp(
        "Confira o requisito",
        "Pedido da parte interessada, tratado de extradição ou requisição do Ministro da Justiça, conforme o efeito.",
      ),
    ],
    raioTitulo: "Dois efeitos, dois caminhos",
    raioResumo: "O artigo separa efeito civil de medida de segurança e dá requisito próprio para homologar cada um.",
    raioLinhas: [
      ItemArtigoCp(
        "Para que homologar?",
        "Para efeitos civis ou para sujeitar a medida de segurança.",
      ),
      ItemArtigoCp(
        "Efeito civil depende de quê?",
        "De pedido da parte interessada.",
      ),
      ItemArtigoCp(
        "Medida de segurança depende de quê?",
        "De tratado de extradição ou requisição do Ministro da Justiça.",
      ),
      ItemArtigoCp(
        "Qualquer sentença estrangeira serve?",
        "Não. A lei brasileira precisa produzir as mesmas consequências na espécie.",
      ),
    ],
    exemploTitulo: "Reparação cobrada no Brasil",
    exemploTexto: "Uma pessoa foi condenada no estrangeiro a reparar o dano e tem bens no Brasil. Com a homologação pedida pela parte interessada, a reparação pode ser exigida aqui.",
    termos: [
      ItemArtigoCp(
        "Homologação",
        "Reconhecimento oficial da sentença estrangeira para valer no Brasil.",
      ),
      ItemArtigoCp(
        "Efeitos civis",
        "Reparação do dano, restituições e outras consequências civis.",
      ),
      ItemArtigoCp(
        "Medida de segurança",
        "Medida aplicada a quem é inimputável ou semi-imputável, conforme a lei.",
      ),
      ItemArtigoCp(
        "Parte interessada",
        "Quem tem interesse direto no efeito civil da sentença.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Efeito civil e medida de segurança?",
        ItemArtigoCp(
          "Efeito civil, inciso I",
          "Reparação, restituições e outros efeitos civis.",
        ),
        ItemArtigoCp(
          "Medida de segurança, inciso II",
          "Sujeição do condenado à medida.",
        ),
        "O efeito pretendido muda o requisito da homologação.",
      ),
      ComparativoArtigoCp(
        "Pedido da parte e requisição oficial?",
        ItemArtigoCp("Pedido da parte", "Para os efeitos civis do inciso I."),
        ItemArtigoCp(
          "Tratado ou requisição",
          "Para os outros efeitos, na falta de tratado.",
        ),
        "Quem pede depende do efeito.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Homologação não é automática",
        "Sem o requisito do parágrafo único, a sentença não produz o efeito aqui.",
      ),
      ItemArtigoCp(
        "Não é nova condenação brasileira",
        "O artigo trata de reconhecer efeitos da sentença estrangeira.",
      ),
      ItemArtigoCp(
        "Equivalência é condição",
        "Se a lei brasileira não produziria as mesmas consequências, não cabe homologar para esse fim.",
      ),
    ],
  ),
  10: ConteudoArtigoCp(
    numero: 10,
    titulo: "Contagem de prazo",
    ideiaCentral: "Em prazo penal, o dia do começo já conta.",
    complemento:
        "Os dias, os meses e os anos são contados pelo calendário comum.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "O primeiro dia entra na conta.",
        "O dia do começo inclui-se no cômputo do prazo. Contam-se os dias, os meses e os anos pelo calendário comum.",
      ),
    ],
    explicacaoTitulo: "Contar incluindo o começo",
    explicacaoResumo: "Diferente de outras contagens, aqui não se pula o dia inicial. Ele já é o primeiro dia do prazo.",
    passos: [
      ItemArtigoCp("Marque o dia do começo", "Ele entra no cômputo do prazo."),
      ItemArtigoCp(
        "Conte pelo calendário comum",
        "Dias, meses e anos seguem o calendário.",
      ),
      ItemArtigoCp(
        "Confira o último dia",
        "O prazo termina contando também o dia inicial.",
      ),
    ],
    raioTitulo: "Duas regras numa frase só",
    raioResumo:
        "O artigo fixa o início da contagem e o calendário que deve ser usado.",
    raioLinhas: [
      ItemArtigoCp(
        "O dia do começo conta?",
        "Conta. Ele se inclui no cômputo.",
      ),
      ItemArtigoCp("Qual calendário vale?", "O calendário comum."),
      ItemArtigoCp(
        "Meses e anos também?",
        "Sim, contam-se pelo calendário comum.",
      ),
      ItemArtigoCp(
        "Isso vale para prazo penal?",
        "É a regra de contagem do Código Penal.",
      ),
    ],
    exemploTitulo: "Prazo que começa hoje",
    exemploTexto: "Se um prazo penal começa hoje, hoje já é o primeiro dia da contagem, e os meses e anos seguem o calendário comum.",
    termos: [
      ItemArtigoCp("Cômputo", "Contagem do prazo."),
      ItemArtigoCp(
        "Dia do começo",
        "Primeiro dia, incluído na contagem penal.",
      ),
      ItemArtigoCp("Calendário comum", "Calendário civil usado no dia a dia."),
      ItemArtigoCp("Prazo penal", "Período contado para efeitos da lei penal."),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Contagem penal e contagem processual comum?",
        ItemArtigoCp("Penal, art. 10", "O dia do começo se inclui."),
        ItemArtigoCp(
          "Processual comum",
          "Em regra, exclui o dia do começo e inclui o do vencimento.",
        ),
        "Não troque a contagem penal pela processual.",
      ),
      ComparativoArtigoCp(
        "Dia, mês e ano?",
        ItemArtigoCp("Dia", "Conta incluindo o dia do começo."),
        ItemArtigoCp("Mês e ano", "Seguem o calendário comum."),
        "O artigo regula as três unidades.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Não pule o primeiro dia",
        "Na contagem penal, o dia do começo já conta.",
      ),
      ItemArtigoCp(
        "Mês não vira sempre 30 dias",
        "Meses e anos seguem o calendário comum.",
      ),
      ItemArtigoCp(
        "Prazo penal não é prazo processual",
        "A regra de inclusão do começo é própria daqui.",
      ),
    ],
  ),
  11: ConteudoArtigoCp(
    numero: 11,
    titulo: "Frações não computáveis da pena",
    ideiaCentral: "Fração de dia na pena de liberdade ou restritiva de direitos é desprezada.",
    complemento: "Na pena de multa, despreza-se a fração de cruzeiro, na moeda escrita no texto original.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Fração pequena não entra na pena.",
        "Desprezam-se, nas penas privativas de liberdade e nas restritivas de direitos, as frações de dia, e, na pena de multa, as frações de cruzeiro.",
      ),
    ],
    explicacaoTitulo: "Arredondar para baixo a fração",
    explicacaoResumo: "A lei manda ignorar a fração de dia e a fração da multa, sem transformar isso em pena maior.",
    passos: [
      ItemArtigoCp(
        "Identifique a pena",
        "Privativa de liberdade, restritiva de direitos ou multa?",
      ),
      ItemArtigoCp(
        "Ache a fração",
        "Fração de dia nas duas primeiras, fração de cruzeiro na multa.",
      ),
      ItemArtigoCp("Despreze a fração", "Ela não entra no cômputo da pena."),
    ],
    raioTitulo: "Cada pena com sua fração",
    raioResumo: "Liberdade e direitos olham para o dia. Multa olha para a fração do valor.",
    raioLinhas: [
      ItemArtigoCp(
        "Fração de dia conta?",
        "Não, nas penas privativas de liberdade e restritivas de direitos.",
      ),
      ItemArtigoCp(
        "E na multa?",
        "Despreza-se a fração de cruzeiro do texto legal.",
      ),
      ItemArtigoCp("A fração aumenta a pena?", "Não. Ela é desprezada."),
      ItemArtigoCp(
        "Vale para qualquer pena?",
        "O artigo lista liberdade, direitos e multa.",
      ),
    ],
    exemploTitulo: "Pena com fração de dia",
    exemploTexto: "Se o cálculo de uma pena privativa de liberdade resulta em anos, meses e uma fração de dia, essa fração é desprezada.",
    termos: [
      ItemArtigoCp(
        "Pena privativa de liberdade",
        "Pena que restringe a liberdade, como reclusão e detenção.",
      ),
      ItemArtigoCp(
        "Pena restritiva de direitos",
        "Pena que limita direitos em vez de prender.",
      ),
      ItemArtigoCp("Pena de multa", "Pena em dinheiro."),
      ItemArtigoCp(
        "Fração não computável",
        "Parte menor que a lei manda desprezar na conta.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Fração de dia e fração de multa?",
        ItemArtigoCp(
          "Fração de dia",
          "Desprezada em liberdade e restritiva de direitos.",
        ),
        ItemArtigoCp("Fração de cruzeiro", "Desprezada na pena de multa."),
        "A fração desprezada depende da pena.",
      ),
      ComparativoArtigoCp(
        "Desprezar e arredondar para cima?",
        ItemArtigoCp("Desprezar", "A fração sai da conta."),
        ItemArtigoCp(
          "Arredondar para cima",
          "Aumentaria a pena, e não é o que o artigo manda.",
        ),
        "A regra favorece não contar a fração.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Fração não vira dia inteiro",
        "Ela é desprezada, não completada para cima.",
      ),
      ItemArtigoCp(
        "Multa tem regra própria",
        "Na multa, a fração desprezada é a do valor.",
      ),
      ItemArtigoCp(
        "Restritiva de direitos também entra",
        "Não é só pena de prisão.",
      ),
    ],
  ),
  12: ConteudoArtigoCp(
    numero: 12,
    titulo: "Legislação especial",
    ideiaCentral: "As regras gerais do Código Penal valem também para crime de lei especial, se ela não disser o contrário.",
    complemento: "A lei especial manda no que ela regular de modo diverso. No resto, entra a parte geral do Código.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "O Código completa a lei especial.",
        "As regras gerais deste Código aplicam-se aos fatos incriminados por lei especial, se esta não dispuser de modo diverso.",
      ),
    ],
    explicacaoTitulo: "Procurar primeiro a lei especial",
    explicacaoResumo: "A pergunta é se a lei especial já regulou aquele ponto de modo diverso. Se não regulou, valem as regras gerais do Código.",
    passos: [
      ItemArtigoCp(
        "Veja a lei especial",
        "Ela incrimina o fato e pode trazer regra própria.",
      ),
      ItemArtigoCp(
        "Confira se ela dispôs diferente",
        "Se dispôs de modo diverso, vale a regra dela naquele ponto.",
      ),
      ItemArtigoCp(
        "Complete com o Código",
        "Se não dispôs, aplicam-se as regras gerais do Código Penal.",
      ),
    ],
    raioTitulo: "Regra geral com exceção expressa",
    raioResumo: "O artigo cria uma ponte entre o Código e as leis especiais, sem apagar a regra especial diferente.",
    raioLinhas: [
      ItemArtigoCp(
        "Regra geral vale em lei especial?",
        "Vale, se a lei especial não dispuser de modo diverso.",
      ),
      ItemArtigoCp(
        "Quem manda no conflito?",
        "A lei especial, no ponto que ela regulou diferente.",
      ),
      ItemArtigoCp(
        "E no silêncio da lei especial?",
        "Entram as regras gerais do Código.",
      ),
      ItemArtigoCp(
        "Isso cria crime novo?",
        "Não. O fato já é incriminado pela lei especial.",
      ),
    ],
    exemploTitulo: "Crime de lei especial sem regra de tentativa",
    exemploTexto: "Uma lei especial pune certa conduta e nada diz sobre um ponto geral regulado no Código. Nesse silêncio, a regra geral do Código se aplica.",
    termos: [
      ItemArtigoCp(
        "Lei especial",
        "Lei que trata de matéria específica fora do Código.",
      ),
      ItemArtigoCp("Regras gerais", "Normas da parte geral do Código Penal."),
      ItemArtigoCp(
        "Dispor de modo diverso",
        "Regular o mesmo ponto de maneira diferente.",
      ),
      ItemArtigoCp(
        "Fato incriminado",
        "Conduta que a lei especial define como crime.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Lei especial silente e lei especial diferente?",
        ItemArtigoCp("Silente", "Valem as regras gerais do Código."),
        ItemArtigoCp(
          "Diferente",
          "Vale a regra da lei especial naquele ponto.",
        ),
        "O silêncio chama o Código, a regra diversa afasta.",
      ),
      ComparativoArtigoCp(
        "Parte geral e parte especial do Código?",
        ItemArtigoCp(
          "Regras gerais",
          "São as que o art. 12 projeta para a lei especial.",
        ),
        ItemArtigoCp(
          "Crimes do Código",
          "Não são o objeto direto desta regra.",
        ),
        "O artigo fala das regras gerais.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Lei especial diferente prevalece no ponto dela",
        "O Código não apaga a regra especial diversa.",
      ),
      ItemArtigoCp(
        "Silêncio não é lacuna sem saída",
        "No silêncio, as regras gerais completam.",
      ),
      ItemArtigoCp(
        "Não confunda com criar tipo penal",
        "O crime continua sendo o da lei especial.",
      ),
    ],
  ),
  13: ConteudoArtigoCp(
    numero: 13,
    titulo: "Relação de causalidade",
    ideiaCentral: "Só responde pelo resultado quem deu causa a ele.",
    complemento: "Causa é a ação ou omissão sem a qual o resultado não teria ocorrido, com regras próprias para causa superveniente e omissão relevante.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Sem causa, sem imputação do resultado.",
        "O resultado, de que depende a existência do crime, somente é imputável a quem lhe deu causa. Causa é a ação ou omissão sem a qual o resultado não teria ocorrido.",
      ),
      ParteArtigoCp(
        "Parágrafo 1º",
        "Causa nova que sozinha produz o resultado corta a imputação dele.",
        "A superveniência de causa relativamente independente exclui a imputação quando, por si só, produziu o resultado. Os fatos anteriores imputam-se a quem os praticou.",
      ),
      ParteArtigoCp(
        "Parágrafo 2º",
        "Omissão só importa quando devia e podia agir.",
        "A omissão é penalmente relevante quando o omitente devia e podia agir para evitar o resultado.",
      ),
      ParteArtigoCp(
        "Parágrafo 2º, Alínea a",
        "Dever que vem da lei.",
        "O dever de agir incumbe a quem tenha por lei obrigação de cuidado, proteção ou vigilância.",
      ),
      ParteArtigoCp(
        "Parágrafo 2º, Alínea b",
        "Dever assumido pela própria pessoa.",
        "O dever incumbe a quem, de outra forma, assumiu a responsabilidade de impedir o resultado.",
      ),
      ParteArtigoCp(
        "Parágrafo 2º, Alínea c",
        "Quem criou o risco tem dever de agir.",
        "O dever incumbe a quem, com seu comportamento anterior, criou o risco da ocorrência do resultado.",
      ),
    ],
    explicacaoTitulo: "Testar a ligação entre conduta e resultado",
    explicacaoResumo: "A pergunta central é se, sem aquela ação ou omissão, o resultado ainda teria ocorrido.",
    passos: [
      ItemArtigoCp(
        "Identifique o resultado",
        "É dele que depende a existência do crime neste caso?",
      ),
      ItemArtigoCp(
        "Faça o teste da causa",
        "Sem a ação ou omissão, o resultado não teria ocorrido?",
      ),
      ItemArtigoCp(
        "Confira os cortes da lei",
        "Causa superveniente que sozinha produziu o resultado e omissão sem dever ou sem poder de agir mudam a imputação.",
      ),
    ],
    raioTitulo: "Caput, superveniência e omissão",
    raioResumo: "O artigo define causa, limita a imputação quando surge causa que sozinha produz o resultado e diz quando omitir é relevante.",
    raioLinhas: [
      ItemArtigoCp(
        "O que é causa?",
        "Ação ou omissão sem a qual o resultado não teria ocorrido.",
      ),
      ItemArtigoCp(
        "Causa superveniente sempre corta?",
        "Só quando, por si só, produziu o resultado.",
      ),
      ItemArtigoCp(
        "Omissão sempre é causa?",
        "Não. Precisa dever e poder de agir para evitar o resultado.",
      ),
      ItemArtigoCp(
        "Quem tem dever de agir?",
        "Quem a lei obriga, quem assumiu a responsabilidade e quem criou o risco.",
      ),
    ],
    exemploTitulo: "Ferimento e causa nova",
    exemploTexto: "Uma pessoa fere outra, mas a morte ocorre por causa nova e independente que, sozinha, produziu o resultado. A imputação da morte pode ser excluída, restando os fatos anteriores.",
    termos: [
      ItemArtigoCp("Causalidade", "Ligação entre conduta e resultado."),
      ItemArtigoCp("Imputável", "Atribuível à pessoa para fins penais."),
      ItemArtigoCp(
        "Causa superveniente",
        "Causa que surge depois e interfere no resultado.",
      ),
      ItemArtigoCp(
        "Omitente",
        "Quem deixa de agir quando devia e podia evitar o resultado.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Causa e mera condição distante?",
        ItemArtigoCp("Causa", "Sem ela, o resultado não teria ocorrido."),
        ItemArtigoCp(
          "Condição distante",
          "Não passa nesse teste de necessidade.",
        ),
        "O teste é tirar a conduta e ver se o resultado some.",
      ),
      ComparativoArtigoCp(
        "Omissão relevante e omissão comum?",
        ItemArtigoCp(
          "Relevante",
          "Devia e podia agir para evitar o resultado.",
        ),
        ItemArtigoCp(
          "Comum",
          "Sem dever jurídico de agir, não é a omissão do parágrafo 2º.",
        ),
        "Dever e poder separam as duas.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Fato anterior não some",
        "Mesmo com causa superveniente, os fatos anteriores imputam-se a quem os praticou.",
      ),
      ItemArtigoCp(
        "Poder agir também importa",
        "Dever sem possibilidade de evitar o resultado não basta.",
      ),
      ItemArtigoCp(
        "Assumir responsabilidade cria dever",
        "Não é só a lei que impõe o dever de agir.",
      ),
    ],
  ),
  14: ConteudoArtigoCp(
    numero: 14,
    titulo: "Crime consumado e tentado",
    ideiaCentral: "Crime consumado reúne todos os elementos da definição legal. Tentado começa a execução e não se consuma por circunstância alheia à vontade.",
    complemento: "Salvo disposição em contrário, a tentativa é punida com a pena do crime consumado diminuída de um a dois terços.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "O artigo separa consumado de tentado.",
        "Diz-se o crime consumado ou tentado conforme os incisos seguintes.",
      ),
      ParteArtigoCp(
        "Inciso I",
        "Consumado é o crime completo.",
        "É consumado quando nele se reúnem todos os elementos de sua definição legal.",
      ),
      ParteArtigoCp(
        "Inciso II",
        "Tentado é execução iniciada sem consumação.",
        "É tentado quando, iniciada a execução, não se consuma por circunstâncias alheias à vontade do agente.",
      ),
      ParteArtigoCp(
        "Parágrafo único",
        "Tentativa tem pena reduzida, salvo regra contrária.",
        "Salvo disposição em contrário, pune-se a tentativa com a pena do crime consumado, diminuída de um a dois terços.",
      ),
    ],
    explicacaoTitulo: "Ver se a definição se completou",
    explicacaoResumo: "A análise passa por três pontos: execução iniciada, elementos completos e motivo da não consumação.",
    passos: [
      ItemArtigoCp(
        "A execução começou?",
        "Sem início de execução, não há tentativa deste artigo.",
      ),
      ItemArtigoCp(
        "Todos os elementos se reuniram?",
        "Se sim, o crime é consumado.",
      ),
      ItemArtigoCp(
        "Por que não consumou?",
        "Se foi por circunstância alheia à vontade, é tentado, com redução de um a dois terços salvo disposição contrária.",
      ),
    ],
    raioTitulo: "Completo, incompleto e pena",
    raioResumo: "Os incisos definem consumação e tentativa. O parágrafo único fixa a pena da tentativa.",
    raioLinhas: [
      ItemArtigoCp(
        "Quando é consumado?",
        "Quando se reúnem todos os elementos da definição legal.",
      ),
      ItemArtigoCp(
        "Quando é tentado?",
        "Execução iniciada e não consumação por circunstância alheia à vontade.",
      ),
      ItemArtigoCp(
        "Qual a pena da tentativa?",
        "A do consumado, diminuída de um a dois terços, salvo disposição em contrário.",
      ),
      ItemArtigoCp(
        "Parar por vontade própria é tentativa?",
        "Não é a tentativa do inciso II. Isso cai no art. 15.",
      ),
    ],
    exemploTitulo: "Disparo que não mata",
    exemploTexto: "Uma pessoa atira para matar, a vítima é socorrida e sobrevive por circunstância alheia à vontade do atirador. Há tentativa de homicídio.",
    termos: [
      ItemArtigoCp(
        "Crime consumado",
        "Crime com todos os elementos da definição legal reunidos.",
      ),
      ItemArtigoCp(
        "Tentativa",
        "Execução iniciada sem consumação por circunstância alheia à vontade.",
      ),
      ItemArtigoCp("Execução", "Início da prática dos atos do crime."),
      ItemArtigoCp("Definição legal", "Descrição do crime feita pela lei."),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Consumado e tentado?",
        ItemArtigoCp(
          "Consumado",
          "Todos os elementos da definição se reuniram.",
        ),
        ItemArtigoCp(
          "Tentado",
          "Execução começou e não consumou por circunstância alheia.",
        ),
        "A completude da definição separa os dois.",
      ),
      ComparativoArtigoCp(
        "Tentativa e desistência?",
        ItemArtigoCp(
          "Tentativa, art. 14",
          "Não consuma por circunstância alheia à vontade.",
        ),
        ItemArtigoCp(
          "Desistência, art. 15",
          "O agente para ou impede por vontade própria.",
        ),
        "Quem impede a consumação muda o artigo.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Preparação não é execução",
        "A tentativa exige execução iniciada.",
      ),
      ItemArtigoCp(
        "Redução tem fração certa",
        "Um a dois terços, salvo disposição em contrário.",
      ),
      ItemArtigoCp(
        "Vontade própria muda a figura",
        "Se o agente desiste voluntariamente, não é a tentativa do inciso II.",
      ),
    ],
  ),
  15: ConteudoArtigoCp(
    numero: 15,
    titulo: "Desistência voluntária e arrependimento eficaz",
    ideiaCentral: "Quem para por vontade própria ou impede o resultado só responde pelo que já fez.",
    complemento: "A lei premia quem abandona o crime antes da consumação e evita a punição pela tentativa completa.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Parar ou impedir por vontade própria limita a resposta.",
        "O agente que, voluntariamente, desiste de prosseguir na execução ou impede que o resultado se produza, só responde pelos atos já praticados.",
      ),
    ],
    explicacaoTitulo: "Ver quem impediu a consumação",
    explicacaoResumo: "Se foi o próprio agente, por vontade dele, a responsabilidade fica nos atos já praticados.",
    passos: [
      ItemArtigoCp(
        "A execução já começou?",
        "O agente já estava praticando o crime.",
      ),
      ItemArtigoCp(
        "Ele parou ou impediu por vontade própria?",
        "Desistiu de prosseguir ou impediu o resultado voluntariamente.",
      ),
      ItemArtigoCp(
        "Responda só pelo que já fez",
        "Se os atos anteriores forem crime por si, responde por eles.",
      ),
    ],
    raioTitulo: "Duas formas de voltar atrás",
    raioResumo: "Desistir é parar no meio da execução. Arrependimento eficaz é já ter executado e depois impedir o resultado.",
    raioLinhas: [
      ItemArtigoCp(
        "Precisa ser voluntário?",
        "Sim. A parada ou o impedimento deve partir da vontade do agente.",
      ),
      ItemArtigoCp(
        "O resultado pode ter ocorrido?",
        "Não. No arrependimento eficaz ele precisa ser impedido.",
      ),
      ItemArtigoCp(
        "Fica sem punição sempre?",
        "Não. Responde pelos atos já praticados, se forem crime.",
      ),
      ItemArtigoCp(
        "Vale depois da consumação?",
        "Não. O benefício é para antes do resultado consumado.",
      ),
    ],
    exemploTitulo: "Desistiu de atirar",
    exemploTexto: "Uma pessoa aponta a arma para matar, desiste por vontade própria e vai embora. Não responde por tentativa de homicídio, mas pode responder por atos já praticados que sejam crime.",
    termos: [
      ItemArtigoCp(
        "Desistência voluntária",
        "Abandono da execução antes de terminar os atos executórios.",
      ),
      ItemArtigoCp(
        "Arrependimento eficaz",
        "Ação que impede o resultado depois de concluída a execução.",
      ),
      ItemArtigoCp(
        "Atos já praticados",
        "Condutas anteriores que podem ser crime autônomo.",
      ),
      ItemArtigoCp(
        "Voluntariedade",
        "Decisão livre do agente, ainda que por medo, pena ou conveniência.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Desistência e arrependimento eficaz?",
        ItemArtigoCp("Desistência", "O agente para no meio da execução."),
        ItemArtigoCp(
          "Arrependimento eficaz",
          "Ele já executou e depois impede o resultado.",
        ),
        "O momento muda, o efeito é o mesmo.",
      ),
      ComparativoArtigoCp(
        "E a tentativa comum?",
        ItemArtigoCp(
          "Tentativa comum",
          "O resultado não ocorre por circunstância alheia à vontade.",
        ),
        ItemArtigoCp("Art. 15", "Não ocorre porque o agente parou ou impediu."),
        "Só há benefício quando a causa é a vontade do agente.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Polícia chegando não é voluntário",
        "Desistir porque continuar ficou impossível não é desistência voluntária.",
      ),
      ItemArtigoCp(
        "Arrepender por dentro não basta",
        "Sem impedir o resultado, não há arrependimento eficaz.",
      ),
      ItemArtigoCp(
        "Motivo moral não é exigido",
        "Basta a decisão ser voluntária.",
      ),
    ],
  ),
  16: ConteudoArtigoCp(
    numero: 16,
    titulo: "Arrependimento posterior",
    ideiaCentral: "Reparar o dano antes do recebimento da denúncia ou queixa reduz a pena de um a dois terços em crime sem violência ou grave ameaça.",
    complemento: "O crime já está consumado, mas a reparação voluntária e no prazo diminui a pena.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Reparar cedo e sem violência reduz a pena.",
        "Nos crimes sem violência ou grave ameaça à pessoa, reparado o dano ou restituída a coisa até o recebimento da denúncia ou da queixa, por ato voluntário do agente, a pena será reduzida de um a dois terços.",
      ),
    ],
    explicacaoTitulo: "Conferir violência, prazo e vontade",
    explicacaoResumo: "O benefício depende de crime sem violência ou grave ameaça, reparação voluntária e prazo até o recebimento da denúncia ou queixa.",
    passos: [
      ItemArtigoCp(
        "O crime teve violência ou grave ameaça?",
        "Se teve, o benefício não cabe.",
      ),
      ItemArtigoCp(
        "Houve reparação ou restituição voluntária?",
        "O agente reparou o dano ou devolveu a coisa por ato voluntário.",
      ),
      ItemArtigoCp(
        "Foi até o recebimento?",
        "Se foi até o juiz receber a denúncia ou queixa, a pena cai de um a dois terços.",
      ),
    ],
    raioTitulo: "Crime consumado com pena menor",
    raioResumo: "Aqui não se impede o resultado. O crime já ocorreu, e a reparação posterior só reduz a pena.",
    raioLinhas: [
      ItemArtigoCp(
        "A redução é obrigatória?",
        "Sim, preenchidos os requisitos, a pena será reduzida.",
      ),
      ItemArtigoCp(
        "Qual é o prazo final?",
        "Até o recebimento da denúncia ou da queixa.",
      ),
      ItemArtigoCp("Precisa ser voluntário?", "Sim, ato voluntário do agente."),
      ItemArtigoCp("Exclui o crime?", "Não. Apenas reduz a pena."),
    ],
    exemploTitulo: "Celular devolvido antes da denúncia",
    exemploTexto: "Uma pessoa furta um celular e devolve o aparelho intacto antes de o juiz receber a denúncia. A pena do furto será reduzida de um a dois terços.",
    termos: [
      ItemArtigoCp(
        "Reparação do dano",
        "Compensação do prejuízo causado à vítima.",
      ),
      ItemArtigoCp(
        "Restituição da coisa",
        "Devolução do bem obtido pelo crime.",
      ),
      ItemArtigoCp(
        "Recebimento da denúncia",
        "Ato do juiz que aceita a acusação e inicia o processo.",
      ),
      ItemArtigoCp(
        "Causa de diminuição",
        "Circunstância que reduz a pena na fração da lei.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Arrependimento posterior e eficaz?",
        ItemArtigoCp(
          "Eficaz, art. 15",
          "Resultado impedido antes da consumação.",
        ),
        ItemArtigoCp(
          "Posterior, art. 16",
          "Crime consumado e reparação depois.",
        ),
        "Um evita a tentativa punível, o outro só reduz a pena.",
      ),
      ComparativoArtigoCp(
        "Antes e depois do recebimento?",
        ItemArtigoCp("Antes", "Redução de um a dois terços."),
        ItemArtigoCp("Depois", "Pode valer como atenuante, sem essa fração."),
        "O prazo define o tamanho do benefício.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Violência fecha a porta",
        "Crime com violência contra a pessoa não admite o benefício.",
      ),
      ItemArtigoCp(
        "Reparação parcial não basta em regra",
        "A reparação precisa cobrir o dano para o benefício.",
      ),
      ItemArtigoCp(
        "Apreensão não é voluntariedade",
        "Devolver porque a polícia apreendeu pode afastar o ato voluntário.",
      ),
    ],
  ),
  17: ConteudoArtigoCp(
    numero: 17,
    titulo: "Crime impossível",
    ideiaCentral: "Não se pune a tentativa quando é absolutamente impossível consumar o crime pelo meio ou pelo objeto.",
    complemento: "Sem perigo real ao bem jurídico, não há tentativa punível.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Impossibilidade absoluta afasta a punição da tentativa.",
        "Não se pune a tentativa quando, por ineficácia absoluta do meio ou por absoluta impropriedade do objeto, é impossível consumar-se o crime.",
      ),
    ],
    explicacaoTitulo: "Testar se havia chance real",
    explicacaoResumo: "A pergunta é se, daquele jeito, o crime poderia se consumar alguma vez. Se era absolutamente impossível, não se pune a tentativa.",
    passos: [
      ItemArtigoCp(
        "O agente tentou executar?",
        "Ele praticou atos querendo consumar o crime.",
      ),
      ItemArtigoCp(
        "O meio ou o objeto era absolutamente inapto?",
        "Ineficácia absoluta do meio ou impropriedade absoluta do objeto.",
      ),
      ItemArtigoCp(
        "Sem chance real, sem punição da tentativa",
        "A consumação era impossível desde o início.",
      ),
    ],
    raioTitulo: "Meio ineficaz ou objeto impróprio",
    raioResumo: "O problema pode estar no instrumento usado ou naquilo que foi atingido. Nos dois casos, a impossibilidade precisa ser absoluta.",
    raioLinhas: [
      ItemArtigoCp(
        "Precisa ser absoluta?",
        "Sim. Impossibilidade apenas relativa ainda permite punir a tentativa.",
      ),
      ItemArtigoCp(
        "Quais são as hipóteses?",
        "Ineficácia absoluta do meio e impropriedade absoluta do objeto.",
      ),
      ItemArtigoCp(
        "O agente precisa saber?",
        "Não. Ele age acreditando que pode consumar.",
      ),
      ItemArtigoCp(
        "Pode responder por outro crime?",
        "Pode, se os atos forem crime autônomo.",
      ),
    ],
    exemploTitulo: "Arma de brinquedo",
    exemploTexto: "Uma pessoa tenta matar outra com arma de brinquedo que crê ser verdadeira. É crime impossível por ineficácia absoluta do meio.",
    termos: [
      ItemArtigoCp(
        "Ineficácia absoluta do meio",
        "Instrumento incapaz de produzir o resultado em qualquer hipótese.",
      ),
      ItemArtigoCp(
        "Impropriedade absoluta do objeto",
        "Objeto que não pode sofrer o resultado típico.",
      ),
      ItemArtigoCp("Tentativa inidônea", "Outro nome do crime impossível."),
      ItemArtigoCp(
        "Impossibilidade relativa",
        "O crime poderia ocorrer, mas falhou na situação concreta.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Meio ineficaz e objeto impróprio?",
        ItemArtigoCp("Meio ineficaz", "O problema está no instrumento usado."),
        ItemArtigoCp(
          "Objeto impróprio",
          "O problema está naquilo que foi atingido.",
        ),
        "Ambos geram impossibilidade absoluta.",
      ),
      ComparativoArtigoCp(
        "Crime impossível e tentativa punível?",
        ItemArtigoCp("Impossível", "Nunca houve chance real de consumação."),
        ItemArtigoCp(
          "Tentativa punível",
          "Havia chance, mas algo externo impediu.",
        ),
        "Só a segunda é punida.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Errar o alvo é tentativa",
        "Má pontaria não torna o crime impossível.",
      ),
      ItemArtigoCp(
        "Bolso vazio pode ser relativo",
        "A jurisprudência pode tratar como impossibilidade relativa e punir a tentativa.",
      ),
      ItemArtigoCp(
        "Dose insuficiente nem sempre é absoluta",
        "É preciso ver se o meio era absolutamente ineficaz.",
      ),
    ],
  ),
  18: ConteudoArtigoCp(
    numero: 18,
    titulo: "Crime doloso e culposo",
    ideiaCentral: "Crime doloso é querer ou assumir o risco do resultado. Culposo é causá-lo por imprudência, negligência ou imperícia.",
    complemento: "A regra é punir só o dolo. A culpa só é punida quando a lei prevê expressamente.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "O artigo separa dolo de culpa.",
        "Diz-se o crime doloso ou culposo conforme os incisos seguintes.",
      ),
      ParteArtigoCp(
        "Inciso I",
        "Dolo é querer ou assumir o risco.",
        "É doloso quando o agente quis o resultado ou assumiu o risco de produzi-lo.",
      ),
      ParteArtigoCp(
        "Inciso II",
        "Culpa é falta de cuidado.",
        "É culposo quando o agente deu causa ao resultado por imprudência, negligência ou imperícia.",
      ),
      ParteArtigoCp(
        "Parágrafo único",
        "Culpa só com previsão expressa.",
        "Salvo os casos expressos em lei, ninguém pode ser punido por fato previsto como crime senão quando o pratica dolosamente.",
      ),
    ],
    explicacaoTitulo: "Olhar a relação com o resultado",
    explicacaoResumo: "A análise pergunta se a pessoa quis, assumiu o risco ou apenas agiu sem o cuidado devido.",
    passos: [
      ItemArtigoCp("Ela quis o resultado?", "Se quis, há dolo direto."),
      ItemArtigoCp("Ela assumiu o risco?", "Se assumiu, há dolo eventual."),
      ItemArtigoCp(
        "Ela agiu sem cuidado?",
        "Imprudência, negligência ou imperícia indicam culpa, punível só com previsão expressa.",
      ),
    ],
    raioTitulo: "Querer, assumir risco ou descuidar",
    raioResumo: "Os incisos definem dolo e culpa. O parágrafo único fecha a regra: sem previsão expressa, só o dolo é punido.",
    raioLinhas: [
      ItemArtigoCp("Assumir o risco é dolo?", "Sim, é o dolo eventual."),
      ItemArtigoCp(
        "Quais são as formas de culpa?",
        "Imprudência, negligência e imperícia.",
      ),
      ItemArtigoCp(
        "Todo crime admite culpa?",
        "Não. Só quando a lei prevê expressamente.",
      ),
      ItemArtigoCp(
        "Sem dolo e sem culpa, pune?",
        "Não. Falta elemento subjetivo do crime.",
      ),
    ],
    exemploTitulo: "Risco assumido no trânsito",
    exemploTexto: "Dirigir aceitando o risco de matar pode ser dolo eventual. Dirigir distraído e atropelar por descuido pode ser culpa.",
    termos: [
      ItemArtigoCp(
        "Dolo direto",
        "Vontade consciente de produzir o resultado.",
      ),
      ItemArtigoCp(
        "Dolo eventual",
        "Aceitação do risco de produzir o resultado.",
      ),
      ItemArtigoCp(
        "Imprudência",
        "Ação precipitada ou arriscada sem o cuidado devido.",
      ),
      ItemArtigoCp(
        "Negligência e imperícia",
        "Negligência é omissão do cuidado. Imperícia é falta de habilidade técnica.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Dolo direto e dolo eventual?",
        ItemArtigoCp("Direto", "O agente quer o resultado."),
        ItemArtigoCp("Eventual", "Ele assume o risco de produzi-lo."),
        "Ambos são dolo.",
      ),
      ComparativoArtigoCp(
        "Dolo eventual e culpa consciente?",
        ItemArtigoCp(
          "Dolo eventual",
          "O agente aceita que o resultado ocorra.",
        ),
        ItemArtigoCp(
          "Culpa consciente",
          "Ele prevê o risco, mas acredita que evitará o resultado.",
        ),
        "A aceitação do resultado separa as figuras.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Prever não basta para dolo eventual",
        "É preciso assumir o risco.",
      ),
      ItemArtigoCp(
        "Culpa exige previsão expressa",
        "Sem lei prevendo a forma culposa, não se pune por culpa.",
      ),
      ItemArtigoCp(
        "Formas de culpa não são dolo",
        "Imprudência, negligência e imperícia são culpa.",
      ),
    ],
  ),
  19: ConteudoArtigoCp(
    numero: 19,
    titulo: "Agravação pelo resultado",
    ideiaCentral: "Só responde pelo resultado que agrava a pena quem o causou ao menos com culpa.",
    complemento: "A lei impede pena mais grave por resultado totalmente imprevisível e sem culpa.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Resultado agravador exige ao menos culpa.",
        "Pelo resultado que agrava especialmente a pena, só responde o agente que o houver causado ao menos culposamente.",
      ),
    ],
    explicacaoTitulo: "Separar crime base e resultado grave",
    explicacaoResumo: "Primeiro se vê o crime praticado. Depois, se o resultado mais grave foi causado com dolo ou ao menos com culpa.",
    passos: [
      ItemArtigoCp(
        "Qual é o crime base?",
        "A conduta inicial praticada pelo agente.",
      ),
      ItemArtigoCp(
        "Houve resultado que agrava especialmente a pena?",
        "Um resultado mais grave aumentou a punição prevista.",
      ),
      ItemArtigoCp(
        "Ele causou com ao menos culpa?",
        "Se não houve dolo nem culpa nesse resultado, não responde pela agravação.",
      ),
    ],
    raioTitulo: "Sem culpa no resultado, sem agravação",
    raioResumo:
        "O artigo afasta responsabilidade objetiva pelo resultado agravador.",
    raioLinhas: [
      ItemArtigoCp(
        "Basta o resultado grave acontecer?",
        "Não. É preciso dolo ou culpa quanto a ele.",
      ),
      ItemArtigoCp(
        "O que é ao menos culposamente?",
        "Culpa já basta, e dolo também abrange a hipótese.",
      ),
      ItemArtigoCp(
        "Sem culpa no resultado, e aí?",
        "Responde só pelo crime base.",
      ),
      ItemArtigoCp(
        "Vale para qualificadora pelo resultado?",
        "Sim, é o campo principal de aplicação.",
      ),
    ],
    exemploTitulo: "Resultado imprevisível",
    exemploTexto: "Numa lesão corporal, a vítima morre por condição raríssima e imprevisível, sem culpa do agente quanto à morte. Ele não responde pela forma agravada pela morte.",
    termos: [
      ItemArtigoCp(
        "Resultado agravador",
        "Consequência mais grave que aumenta especialmente a pena.",
      ),
      ItemArtigoCp(
        "Crime qualificado pelo resultado",
        "Crime com pena maior por causa de resultado adicional.",
      ),
      ItemArtigoCp(
        "Responsabilidade objetiva",
        "Punição sem dolo nem culpa, afastada aqui.",
      ),
      ItemArtigoCp(
        "Preterdolo",
        "Dolo no crime base e culpa no resultado mais grave.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Preterdolo e dolo no resultado?",
        ItemArtigoCp(
          "Preterdolo",
          "Dolo no fato base e culpa no resultado grave.",
        ),
        ItemArtigoCp(
          "Dolo no resultado",
          "O agente quer ou assume também o resultado grave.",
        ),
        "A intenção sobre o resultado muda a classificação.",
      ),
      ComparativoArtigoCp(
        "Crime base e forma agravada?",
        ItemArtigoCp("Crime base", "Pune-se só a conduta inicial."),
        ItemArtigoCp(
          "Forma agravada",
          "Pune-se também o resultado grave causado com culpa ou dolo.",
        ),
        "Sem culpa no resultado, fica só o crime base.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Imprevisível não agrava",
        "Resultado grave totalmente imprevisível não aumenta a pena.",
      ),
      ItemArtigoCp(
        "Culpa já basta",
        "Não se exige dolo no resultado agravador.",
      ),
      ItemArtigoCp(
        "Crime base continua",
        "O artigo limita a agravação, não apaga o crime base.",
      ),
    ],
  ),
  20: ConteudoArtigoCp(
    numero: 20,
    titulo: "Erro sobre elementos do tipo",
    ideiaCentral: "Errar sobre elemento do tipo exclui o dolo e só permite punição por culpa se houver previsão legal.",
    complemento: "Quem se engana sobre um dado essencial do crime não age dolosamente quanto a ele.",
    partes: [
      ParteArtigoCp(
        "Caput",
        "Erro de tipo exclui o dolo.",
        "O erro sobre elemento constitutivo do tipo legal de crime exclui o dolo, mas permite a punição por crime culposo, se previsto em lei.",
      ),
      ParteArtigoCp(
        "Parágrafo 1º",
        "Descriminante putativa pode isentar de pena.",
        "É isento de pena quem, por erro plenamente justificado pelas circunstâncias, supõe situação de fato que tornaria a ação legítima. Se o erro deriva de culpa e o fato é punível como culposo, não há isenção.",
      ),
      ParteArtigoCp(
        "Parágrafo 2º",
        "Quem provoca o erro responde pelo crime.",
        "Responde pelo crime o terceiro que determina o erro.",
      ),
      ParteArtigoCp(
        "Parágrafo 3º",
        "Errar a pessoa não isenta de pena.",
        "O erro quanto à pessoa contra a qual o crime é praticado não isenta de pena. Consideram-se as condições da pessoa que o agente queria atingir, não as da vítima real.",
      ),
    ],
    explicacaoTitulo: "Descobrir sobre o que foi o erro",
    explicacaoResumo: "O caminho é identificar o dado do tipo sobre o qual a pessoa se enganou e depois conferir se restou culpa punível.",
    passos: [
      ItemArtigoCp(
        "Qual elemento do tipo foi atingido pelo erro?",
        "O engano recai sobre dado essencial descrito na lei.",
      ),
      ItemArtigoCp(
        "Sem esse conhecimento, há dolo?",
        "Não. O erro de tipo exclui o dolo.",
      ),
      ItemArtigoCp(
        "Restou culpa com previsão legal?",
        "Se houve culpa e existe forma culposa prevista, pode punir por culpa.",
      ),
    ],
    raioTitulo: "Tipo, descriminante, terceiro e pessoa",
    raioResumo: "O caput trata do erro de tipo. Os parágrafos tratam da descriminante putativa, do erro provocado por terceiro e do erro sobre a pessoa.",
    raioLinhas: [
      ItemArtigoCp("O erro de tipo exclui o quê?", "Exclui o dolo."),
      ItemArtigoCp(
        "Sempre isenta de pena?",
        "Não. Pode restar punição culposa se prevista em lei.",
      ),
      ItemArtigoCp(
        "O que é descriminante putativa?",
        "Supor, por erro justificado, situação que tornaria a ação legítima.",
      ),
      ItemArtigoCp(
        "Errar a vítima isenta?",
        "Não. O parágrafo 3º diz que não isenta de pena.",
      ),
    ],
    exemploTitulo: "Bolsa igual à dela",
    exemploTexto: "Uma pessoa pega bolsa idêntica à sua num restaurante, crendo ser dela. Não há dolo de furto, pois errou sobre ser coisa alheia.",
    termos: [
      ItemArtigoCp(
        "Erro de tipo",
        "Falsa percepção sobre elemento constitutivo do tipo penal.",
      ),
      ItemArtigoCp(
        "Elemento constitutivo",
        "Dado essencial descrito na lei para configurar o crime.",
      ),
      ItemArtigoCp(
        "Descriminante putativa",
        "Causa de justificação apenas imaginada por erro de fato.",
      ),
      ItemArtigoCp(
        "Erro determinado por terceiro",
        "Engano provocado por outra pessoa, que responde pelo crime.",
      ),
    ],
    diferencas: [
      ComparativoArtigoCp(
        "Erro essencial e erro acidental?",
        ItemArtigoCp(
          "Essencial",
          "Recai sobre elemento do tipo e exclui o dolo.",
        ),
        ItemArtigoCp(
          "Acidental",
          "Recai sobre pessoa ou objeto sem mudar o tipo e não exclui o dolo.",
        ),
        "Só o erro essencial afasta o dolo.",
      ),
      ComparativoArtigoCp(
        "Erro de tipo e erro de proibição?",
        ItemArtigoCp("Erro de tipo", "O agente se engana sobre o fato."),
        ItemArtigoCp(
          "Erro de proibição",
          "Ele sabe o fato, mas se engana sobre ser proibido.",
        ),
        "Um afeta o dolo, o outro afeta a culpabilidade.",
      ),
    ],
    pegadinhas: [
      ItemArtigoCp(
        "Desconhecer a proibição não é erro de tipo",
        "Isso é matéria de erro de proibição.",
      ),
      ItemArtigoCp(
        "Erro evitável pode gerar culpa",
        "Se houver previsão de crime culposo, pode punir por culpa.",
      ),
      ItemArtigoCp(
        "Erro sobre a pessoa não isenta",
        "Vale a pessoa que o agente queria atingir para as condições consideradas.",
      ),
    ],
  ),
};
