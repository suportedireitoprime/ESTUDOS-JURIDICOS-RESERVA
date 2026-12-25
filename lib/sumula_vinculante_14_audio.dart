// Piloto SV 14, transcricao da audioaula na voz Droll Barge.
// Formato artigo Markdown, pedido de Mason em 2026-12-23:
// paragrafo por paragrafo centralizado, vizinhos desfocados,
// titulo, topicos, citacao do texto oficial e tabela onde a
// fronteira pede comparacao.
// Tempos por frase medidos na narracao real, palavra a
// palavra (transcricao automatica do audio oficial em
// 2026-12-23, 59 de 59 frases casadas), para a cena trocar
// no instante em que a frase comeca a ser falada. Audio oficial no R2 e ligado
// no banco em sumulas.audio_url em 2026-12-23, esta constante e
// a reserva para o play nunca abrir mudo.
import 'transcricao_sincronizada.dart';

const duracaoAudioaulaSv14Segundos = 281.88;

const audioUrlAudioaulaSv14 =
    'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/'
    'audioaulas/sumulas/sv-14-droll-barge.mp3';

const transcricaoSv14Estudos = <FraseTranscricaoEstudos>[
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 0.00, fim: 1.08, formato: FormatoFraseTranscricao.destaque, texto: 'A Ágora apresenta.'),
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 1.08, fim: 5.80, formato: FormatoFraseTranscricao.titulo, texto: 'O inquérito sigiloso que não pode esconder a prova da defesa.'),
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 6.10, fim: 9.10, formato: FormatoFraseTranscricao.destaque, texto: 'Súmula Vinculante quatorze do Supremo Tribunal Federal.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 9.88, fim: 10.66, formato: FormatoFraseTranscricao.titulo, texto: 'Imagine a cena.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 11.06, fim: 14.70, texto: 'O advogado chega à delegacia para defender o cliente investigado.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 15.14, fim: 16.50, texto: 'Ele pede para ver o inquérito.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 16.96, fim: 18.18, texto: 'A resposta vem seca.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 18.66, fim: 19.82, texto: 'Está em sigilo, doutor.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 20.20, fim: 21.16, texto: 'Não pode ver nada.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 21.90, fim: 25.46, texto: 'Essa frase, dita assim, de forma genérica, está errada.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 25.72, fim: 30.58, texto: 'E é exatamente esse erro que a Súmula Vinculante quatorze corrige.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 31.22, fim: 32.72, formato: FormatoFraseTranscricao.titulo, texto: 'Primeiro, o texto oficial.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 33.54, fim: 50.54, formato: FormatoFraseTranscricao.citacao, texto: 'É direito do defensor, no interesse do representado, ter acesso amplo aos elementos de prova que, já documentados em procedimento investigatório realizado por órgão com competência de polícia judiciária, digam respeito ao exercício do direito de defesa.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 51.24, fim: 54.56, texto: 'Guarde três palavras, porque a prova mora nelas.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 55.00, fim: 55.64, formato: FormatoFraseTranscricao.topico, texto: 'Defensor.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 56.20, fim: 57.48, formato: FormatoFraseTranscricao.topico, texto: 'Já documentados.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 57.86, fim: 58.56, formato: FormatoFraseTranscricao.topico, texto: 'Defesa.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 59.22, fim: 61.26, formato: FormatoFraseTranscricao.titulo, texto: 'Segundo, o que a súmula protege.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 61.86, fim: 65.44, texto: 'Ela protege o direito de defesa de verdade, não no papel.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 66.04, fim: 67.84, texto: 'Ninguém se defende no escuro.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 68.34, fim: 83.92, texto: 'Se a polícia já ouviu testemunha, já juntou laudo, já documentou uma prova contra o investigado, o defensor precisa conhecer esse material para orientar o cliente, pedir diligência, impugnar ilegalidade e preparar a estratégia.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 84.38, fim: 89.32, texto: 'Sem acesso, a ampla defesa vira frase bonita na Constituição.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 90.00, fim: 92.46, formato: FormatoFraseTranscricao.titulo, texto: 'Terceiro, o ponto que mais cai em prova.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 93.16, fim: 94.28, texto: 'Já documentados.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 94.78, fim: 97.82, texto: 'A súmula não entrega o futuro da investigação.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 98.38, fim: 107.22, texto: 'Diligência em andamento, ainda não documentada, pode continuar sigilosa quando revelar comprometeria a eficiência da apuração.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 107.72, fim: 107.98, texto: 'Exemplo simples.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 108.28, fim: 111.00, texto: 'A interceptação autorizada ainda está acontecendo.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 111.48, fim: 114.10, texto: 'A defesa não tem direito de acompanhar ao vivo.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 114.62, fim: 120.82, texto: 'Mas, depois que o resultado entra nos autos e vira elemento documentado, o acesso passa a ser a regra.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 121.54, fim: 124.70, formato: FormatoFraseTranscricao.titulo, texto: 'Quarto, sigilo não é senha para negar tudo.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 125.28, fim: 132.16, texto: 'O inquérito pode ser sigiloso para o público e, mesmo assim, aberto ao defensor na parte já documentada.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 132.16, fim: 137.00, texto: 'Sigilo protege a investigação de terceiros e das diligências futuras.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 137.38, fim: 142.18, texto: 'Não transforma prova já juntada em segredo contra o próprio investigado.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 142.68, fim: 148.42, texto: 'Na questão de prova, desconfie de alternativa que diz sigilo, logo acesso negado.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 148.90, fim: 150.40, texto: 'Quase sempre é pegadinha.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 151.10, fim: 153.76, formato: FormatoFraseTranscricao.titulo, texto: 'Quinto, o Estatuto da OAB anda junto.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 154.36, fim: 167.50, texto: 'O artigo sétimo, inciso quatorze, garante ao advogado examinar autos de flagrante e de investigações de qualquer natureza, findos ou em andamento, podendo copiar peças e tomar apontamentos.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 168.10, fim: 172.96, texto: 'Se os autos estão sujeitos a sigilo, o parágrafo dez exige procuração.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 173.36, fim: 183.64, texto: 'E o parágrafo onze permite delimitar só os elementos ligados a diligências em andamento e ainda não documentados, quando houver risco para a apuração.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 184.14, fim: 185.22, texto: 'Perceba a harmonia.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 185.22, fim: 190.12, texto: 'A lei e a súmula dizem a mesma coisa, com a mesma fronteira.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 191.40, fim: 192.22, formato: FormatoFraseTranscricao.titulo, texto: 'Sexto, exemplo de prova.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 192.90, fim: 202.18, texto: 'Delegado nega ao advogado, com procuração, cópia de depoimentos e laudos já juntados ao inquérito sigiloso, alegando apenas o sigilo.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 202.80, fim: 205.14, texto: 'Isso viola a Súmula Vinculante quatorze.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 205.90, fim: 206.96, texto: 'Agora troque o fato.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 207.54, fim: 213.26, texto: 'O advogado quer saber qual será a próxima busca e apreensão, ainda não realizada.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 213.26, fim: 220.00, texto: 'Aí a negativa é legítima, porque não existe elemento já documentado, existe diligência futura.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 220.72, fim: 223.06, formato: FormatoFraseTranscricao.titulo, texto: 'Sétimo, e se negarem mesmo assim.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 223.64, fim: 232.02, texto: 'A defesa pode buscar o juiz competente e, contra ato que contrarie súmula vinculante, cabe reclamação ao Supremo Tribunal Federal.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 232.52, fim: 244.40, texto: 'Negar acesso com intenção de prejudicar a defesa ainda pode gerar responsabilização por abuso de autoridade, nos termos do Estatuto da OAB e da Lei de Abuso de Autoridade.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 245.08, fim: 249.78, texto: 'Em prova, a via clássica cobrada é a reclamação constitucional.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 250.42, fim: 253.02, formato: FormatoFraseTranscricao.titulo, texto: 'Para fechar, a frase que resolve a questão.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 253.80, fim: 256.56, texto: 'Prova já documentada, defesa enxerga.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 257.08, fim: 261.54, formato: FormatoFraseTranscricao.destaque, texto: 'Diligência em andamento e não documentada, sigilo pode proteger.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 262.04, fim: 262.66, formato: FormatoFraseTranscricao.destaque, texto: 'Repita comigo.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 263.28, fim: 265.46, formato: FormatoFraseTranscricao.destaque, texto: 'Documentou, abriu para a defesa.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 266.02, fim: 269.20, texto: 'Não documentou e está em andamento, pode delimitar.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 269.20, fim: 281.72, texto: 'Essa é a Súmula Vinculante quatorze, uma das mais cobradas em OAB e concursos, porque junta Constituição, processo penal e prerrogativa da advocacia numa regra só.'),
];


/// Tabelas da SV 14, nos paragrafos em que comparar resolve.
const tabelasSv14Estudos = <int, TabelaTranscricaoEstudos>{
  4: TabelaTranscricaoEstudos(
    titulo: 'A fronteira da SV 14',
    cabecalho: ['Situação', 'Defesa acessa?'],
    linhas: [
      ['Prova já documentada nos autos', 'Sim, acesso amplo'],
      ['Diligência em andamento, não documentada', 'Pode ficar sigilosa'],
      ['Resultado da diligência juntado aos autos', 'Sim, virou documentado'],
    ],
  ),
  6: TabelaTranscricaoEstudos(
    titulo: 'Estatuto da OAB, art. 7º',
    cabecalho: ['Dispositivo', 'Regra'],
    linhas: [
      ['Inciso XIV', 'Examinar autos, copiar peças e tomar apontamentos'],
      ['§ 10', 'Autos sigilosos exigem procuração'],
      ['§ 11', 'Delimitar só diligência em andamento não documentada'],
    ],
  ),
  9: TabelaTranscricaoEstudos(
    titulo: 'Para fechar',
    cabecalho: ['Documentou?', 'Resultado'],
    linhas: [
      ['Documentou', 'Abriu para a defesa'],
      ['Não documentou, em andamento', 'Pode delimitar'],
    ],
  ),
};
