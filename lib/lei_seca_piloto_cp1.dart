// Piloto Lei Seca em audio, so Codigo Penal artigo 1, ordem de
// Mason em 2026-12-23: audioaula igual a da sumula, folha do
// player com Artigo, Transcricao sincronizada, Ideia central,
// Resumo Cornell folha branca, Formula e Termos. Explicacao
// unificada para leigo total, simples, analogia, exemplo
// resolvido, fluxo sim e nao, tabela comparativa falada,
// pegadinhas, perguntas de cabeca, lacunas, ensine de volta e
// frase para guardar, sem citar nome de metodo na narracao.
// Voz Droll Barge, audio no R2 e colunas audio_* gravadas em
// vade_mecum_artigos, esta constante e a reserva do piloto
// para o play abrir completo mesmo com cache antigo.
import 'player_transcricao.dart' show EstudoAudioPlayerEstudos, TermoEstudoPlayerEstudos;
import 'transcricao_sincronizada.dart';

const duracaoLeiSecaCpArt1Segundos = 453.26;

const audioUrlLeiSecaCpArt1 =
    'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/'
    'audioaulas/lei-seca/cp-artigo-1-droll-barge.mp3';

const transcricaoLeiSecaCpArt1 = <FraseTranscricaoEstudos>[
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 0.00, fim: 0.64, formato: FormatoFraseTranscricao.destaque, texto: 'Abertura.'),
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 0.64, fim: 5.09, formato: FormatoFraseTranscricao.titulo, texto: 'Pode alguém ser punido por algo que, quando fez, não era crime?'),
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 5.09, fim: 7.99, formato: FormatoFraseTranscricao.destaque, texto: 'Hoje é o artigo primeiro do Código Penal.'),
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 7.99, fim: 11.46, texto: 'Ele é a porta de entrada de todo o Direito Penal.'),
  FraseTranscricaoEstudos(paragrafo: 0, inicio: 11.46, fim: 15.56, texto: 'E a resposta dele protege qualquer pessoa, inclusive você.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 15.56, fim: 17.20, formato: FormatoFraseTranscricao.titulo, texto: 'Uma cena da vida real.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 17.20, fim: 21.08, texto: 'Imagine que hoje você faz algo totalmente permitido.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 21.08, fim: 25.34, texto: 'Ninguém reclama, nenhuma lei proíbe, a vida segue normal.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 25.34, fim: 29.14, texto: 'Um ano depois, surge uma lei nova proibindo aquilo.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 29.14, fim: 31.38, texto: 'Aí vem a pergunta que assusta.'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 31.38, fim: 35.49, texto: 'Você pode ser punido pelo que fez antes da lei existir?'),
  FraseTranscricaoEstudos(paragrafo: 1, inicio: 35.49, fim: 40.56, texto: 'Guarde essa cena, porque o artigo primeiro responde exatamente isso.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 40.56, fim: 41.75, formato: FormatoFraseTranscricao.titulo, texto: 'Texto oficial.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 41.75, fim: 45.83, formato: FormatoFraseTranscricao.citacao, texto: 'Leia comigo o texto da lei, palavra por palavra.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 45.83, fim: 49.48, formato: FormatoFraseTranscricao.citacao, texto: 'Não há crime sem lei anterior que o defina.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 49.48, fim: 52.79, texto: 'Não há pena sem prévia cominação legal.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 52.79, fim: 55.00, texto: 'São só duas frases curtas.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 55.00, fim: 59.17, texto: 'Mas dentro delas moram duas proteções diferentes.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 59.17, fim: 60.95, texto: 'Guarde três palavras.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 60.95, fim: 62.06, formato: FormatoFraseTranscricao.topico, texto: 'Lei anterior.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 62.06, fim: 63.33, formato: FormatoFraseTranscricao.topico, texto: 'Crime definido.'),
  FraseTranscricaoEstudos(paragrafo: 2, inicio: 63.33, fim: 64.52, formato: FormatoFraseTranscricao.topico, texto: 'Pena prevista.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 64.52, fim: 67.29, formato: FormatoFraseTranscricao.titulo, texto: 'A ideia central, em linguagem simples.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 67.29, fim: 70.21, texto: 'Em palavras bem simples, funciona assim.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 70.21, fim: 73.42, texto: 'Primeiro a lei avisa, depois ela pode punir.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 73.42, fim: 78.39, texto: 'Ninguém pode ser surpreendido com um crime inventado depois do fato.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 78.39, fim: 82.84, texto: 'E ninguém pode receber uma pena que não estava escrita antes.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 82.84, fim: 88.60, texto: 'É o Estado dizendo, com antecedência, o que é proibido e qual é a consequência.'),
  FraseTranscricaoEstudos(paragrafo: 3, inicio: 88.60, fim: 92.40, texto: 'Sem esse aviso anterior, não há crime e não há pena.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 92.40, fim: 94.40, formato: FormatoFraseTranscricao.titulo, texto: 'Uma analogia do dia a dia.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 94.40, fim: 96.93, texto: 'Pense num jogo de futebol de rua.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 96.93, fim: 100.93, texto: 'Antes da partida, combinam as regras com todo mundo.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 100.93, fim: 105.77, texto: 'Vale gol de mão? Pode empurrar? Todo mundo sabe antes de jogar.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 105.77, fim: 109.53, texto: 'Seria injusto inventar uma regra no meio do jogo.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 109.53, fim: 113.37, texto: 'E punir quem fez algo que, até ali, era permitido.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 113.37, fim: 115.60, texto: 'Com a lei penal é igualzinho.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 115.60, fim: 119.90, texto: 'A regra precisa existir e ser conhecida antes da jogada.'),
  FraseTranscricaoEstudos(paragrafo: 4, inicio: 119.90, fim: 124.28, texto: 'Quem joga sem saber a regra não pode ser expulso por ela.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 124.28, fim: 126.45, formato: FormatoFraseTranscricao.titulo, texto: 'Desmontando as duas metades.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 126.45, fim: 129.93, texto: 'Agora vamos separar as duas frases do artigo.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 129.93, fim: 132.41, texto: 'A primeira metade fala do crime.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 132.41, fim: 135.74, texto: 'Não há crime sem lei anterior que o defina.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 135.74, fim: 140.39, texto: 'Definir é descrever a conduta proibida, com todas as letras.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 140.39, fim: 144.80, texto: 'Se a lei não descreveu antes, aquela conduta não é crime.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 144.80, fim: 147.12, texto: 'A segunda metade fala da pena.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 147.12, fim: 150.14, texto: 'Não há pena sem prévia cominação legal.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 150.14, fim: 153.94, texto: 'Cominação é a pena escrita na lei, antes do fato.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 153.94, fim: 158.50, texto: 'Não basta proibir, a lei também precisa anunciar a punição.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 158.50, fim: 161.14, texto: 'Crime sem lei anterior não existe.'),
  FraseTranscricaoEstudos(paragrafo: 5, inicio: 161.14, fim: 164.08, texto: 'Pena sem previsão anterior também não.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 164.08, fim: 165.82, formato: FormatoFraseTranscricao.titulo, texto: 'Os termos, um por um.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 165.82, fim: 168.81, texto: 'Vamos traduzir as palavras difíceis.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 168.81, fim: 173.37, texto: 'Anterior quer dizer que a lei já existia antes do fato.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 173.37, fim: 177.60, texto: 'Definir é dizer exatamente qual conduta é proibida.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 177.60, fim: 181.67, texto: 'Cominação legal é a pena prevista na própria lei.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 181.67, fim: 185.57, texto: 'Prévia é antes, com antecedência, sem surpresa.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 185.57, fim: 189.46, texto: 'E fato é aquilo que a pessoa fez no mundo real.'),
  FraseTranscricaoEstudos(paragrafo: 6, inicio: 189.46, fim: 195.52, texto: 'Juntando tudo, a lei avisa a conduta e a pena, antes de qualquer punição.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 195.52, fim: 197.97, formato: FormatoFraseTranscricao.titulo, texto: 'O caminho de decisão, sim ou não.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 197.97, fim: 201.68, texto: 'Quando cair um caso, percorra este caminho comigo.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 201.68, fim: 206.13, texto: 'Primeira pergunta, existia lei proibindo isso antes do fato?'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 206.13, fim: 209.61, texto: 'Se a resposta for não, pare aqui, não há crime.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 209.61, fim: 213.10, texto: 'Se a resposta for sim, faça a segunda pergunta.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 213.10, fim: 216.37, texto: 'A pena já estava escrita nessa lei anterior?'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 216.37, fim: 219.93, texto: 'Se a resposta for não, não há pena para aplicar.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 219.93, fim: 224.60, texto: 'Se as duas respostas forem sim, aí sim pode haver crime e pena.'),
  FraseTranscricaoEstudos(paragrafo: 7, inicio: 224.60, fim: 228.68, texto: 'Duas perguntas, nessa ordem, resolvem o artigo inteiro.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 228.68, fim: 230.45, formato: FormatoFraseTranscricao.titulo, texto: 'Comparando lado a lado.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 230.45, fim: 233.77, texto: 'Compare os dois lados para nunca confundir.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 233.77, fim: 239.10, texto: 'De um lado, o crime, que precisa de lei anterior definindo a conduta.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 239.10, fim: 243.88, texto: 'Do outro lado, a pena, que precisa de previsão legal anterior.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 243.88, fim: 246.58, texto: 'Crime olha para o que a pessoa fez.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 246.58, fim: 250.44, texto: 'Pena olha para a consequência que ela pode sofrer.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 250.44, fim: 253.45, texto: 'Um protege contra a proibição surpresa.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 253.45, fim: 256.69, texto: 'O outro protege contra a punição surpresa.'),
  FraseTranscricaoEstudos(paragrafo: 8, inicio: 256.69, fim: 261.40, texto: 'Os dois juntos formam a proteção completa do artigo primeiro.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 261.40, fim: 262.72, formato: FormatoFraseTranscricao.titulo, texto: 'Exemplo resolvido.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 262.72, fim: 265.71, texto: 'Vamos resolver um exemplo, passo a passo.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 265.71, fim: 269.15, texto: 'Em dois mil e vinte, uma conduta era permitida.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 269.15, fim: 274.20, texto: 'Em dois mil e vinte e um, uma lei nova passou a proibir essa conduta.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 274.20, fim: 278.36, texto: 'A pessoa fez a conduta em dois mil e vinte, antes da lei.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 278.36, fim: 281.95, texto: 'Pergunta um, existia lei anterior proibindo? Não.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 281.95, fim: 285.16, texto: 'Então não há crime, e a história acaba aqui.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 285.16, fim: 287.07, texto: 'Agora o exemplo contrário.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 287.07, fim: 291.60, texto: 'A lei já proibia e já previa a pena desde dois mil e dezenove.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 291.60, fim: 296.06, texto: 'A pessoa fez a conduta em dois mil e vinte, sabendo da regra.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 296.06, fim: 298.77, texto: 'Pergunta um, sim. Pergunta dois, sim.'),
  FraseTranscricaoEstudos(paragrafo: 9, inicio: 298.77, fim: 303.08, texto: 'Nesse caso, pode responder pelo crime e pela pena prevista.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 303.08, fim: 304.64, formato: FormatoFraseTranscricao.titulo, texto: 'Pegadinhas de prova.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 304.64, fim: 308.23, texto: 'Cuidado com as trocas que a prova adora fazer.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 308.23, fim: 312.13, texto: 'Primeira pegadinha, trocar anterior por posterior.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 312.13, fim: 317.35, texto: 'Lei posterior criando crime para fato antigo, isso o artigo proíbe.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 317.35, fim: 322.35, texto: 'Segunda pegadinha, dizer que basta a conduta ser errada ou feia.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 322.35, fim: 325.93, texto: 'Errado na moral não é crime sem lei definindo.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 325.93, fim: 330.30, texto: 'Terceira pegadinha, esquecer a segunda metade do artigo.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 330.30, fim: 334.59, texto: 'Muita gente lembra do crime e esquece da pena prevista.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 334.59, fim: 339.74, texto: 'Quarta pegadinha, achar que costume ou decisão de juiz cria crime.'),
  FraseTranscricaoEstudos(paragrafo: 10, inicio: 339.74, fim: 343.64, texto: 'Crime só nasce de lei, escrita e anterior ao fato.'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 343.64, fim: 346.38, formato: FormatoFraseTranscricao.titulo, texto: 'Perguntas para responder de cabeça.'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 346.38, fim: 350.05, texto: 'Agora pause na sua cabeça e responda sem olhar.'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 350.05, fim: 354.35, texto: 'Primeira pergunta, o que precisa existir antes do fato?'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 354.35, fim: 358.18, texto: 'Resposta, uma lei definindo a conduta como crime.'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 358.18, fim: 361.31, texto: 'Segunda pergunta, e para a pena existir?'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 361.31, fim: 365.92, texto: 'Resposta, a pena precisa estar prevista nessa lei anterior.'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 365.92, fim: 370.92, texto: 'Terceira pergunta, conduta feia, mas sem lei proibindo, é crime?'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 370.92, fim: 374.44, texto: 'Resposta, não, sem lei anterior não há crime.'),
  FraseTranscricaoEstudos(paragrafo: 11, inicio: 374.44, fim: 377.80, texto: 'Se você acertou as três, o artigo já é seu.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 377.80, fim: 379.58, formato: FormatoFraseTranscricao.titulo, texto: 'Onde as pessoas travam.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 379.58, fim: 382.29, texto: 'Repare onde quase todo mundo trava.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 382.29, fim: 386.24, texto: 'Trava um, confundir lei anterior com lei mais nova.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 386.24, fim: 390.97, texto: 'Conserto, anterior é antes do fato, sempre olhando para trás.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 390.97, fim: 395.77, texto: 'Trava dois, achar que a pena pode ser inventada no julgamento.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 395.77, fim: 399.95, texto: 'Conserto, a pena já vem escrita na lei, antes de tudo.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 399.95, fim: 404.37, texto: 'Trava três, decorar a frase sem entender as duas metades.'),
  FraseTranscricaoEstudos(paragrafo: 12, inicio: 404.37, fim: 409.40, texto: 'Conserto, crime de um lado, pena do outro, cada um com seu aviso.'),
  FraseTranscricaoEstudos(paragrafo: 13, inicio: 409.40, fim: 410.56, formato: FormatoFraseTranscricao.titulo, texto: 'Ensine de volta.'),
  FraseTranscricaoEstudos(paragrafo: 13, inicio: 410.56, fim: 414.60, texto: 'Agora ensine de volta, como se explicasse para um amigo.'),
  FraseTranscricaoEstudos(paragrafo: 13, inicio: 414.60, fim: 418.93, texto: 'Diga com suas palavras, ninguém pode ser punido de surpresa.'),
  FraseTranscricaoEstudos(paragrafo: 13, inicio: 418.93, fim: 422.61, texto: 'Primeiro a lei avisa o que é crime e qual é a pena.'),
  FraseTranscricaoEstudos(paragrafo: 13, inicio: 422.61, fim: 426.00, texto: 'Só depois disso ela pode punir quem descumprir.'),
  FraseTranscricaoEstudos(paragrafo: 13, inicio: 426.00, fim: 430.84, texto: 'Se você consegue explicar assim, sem ler, você aprendeu de verdade.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 430.84, fim: 431.84, formato: FormatoFraseTranscricao.titulo, texto: 'Para guardar.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 431.84, fim: 434.75, formato: FormatoFraseTranscricao.destaque, texto: 'Para guardar, repita a fórmula comigo.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 434.75, fim: 437.74, formato: FormatoFraseTranscricao.destaque, texto: 'Lei anterior definindo, crime possível.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 437.74, fim: 440.66, formato: FormatoFraseTranscricao.destaque, texto: 'Pena prevista antes, punição possível.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 440.66, fim: 443.80, formato: FormatoFraseTranscricao.destaque, texto: 'Sem aviso anterior, sem crime e sem pena.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 443.80, fim: 446.72, formato: FormatoFraseTranscricao.destaque, texto: 'Primeiro a lei avisa, depois ela pune.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 446.72, fim: 449.86, formato: FormatoFraseTranscricao.destaque, texto: 'Esse é o artigo primeiro do Código Penal.'),
  FraseTranscricaoEstudos(paragrafo: 14, inicio: 449.86, fim: 453.26, formato: FormatoFraseTranscricao.destaque, texto: 'Na próxima, a gente continua a partir daqui.'),
];

const tabelasLeiSecaCpArt1 = <int, TabelaTranscricaoEstudos>{
  8: TabelaTranscricaoEstudos(
    titulo: 'Artigo 1º do CP, as duas proteções',
    cabecalho: ['', 'O que precisa existir antes', 'Se faltar'],
    linhas: [
      ['Crime', 'Lei anterior definindo a conduta', 'Não há crime'],
      ['Pena', 'Pena prevista na lei anterior', 'Não há pena'],
    ],
  ),
};

const roteiroLeiSecaCpArt1 = '''Abertura. Pode alguém ser punido por algo que, quando fez, não era crime? Hoje é o artigo primeiro do Código Penal. Ele é a porta de entrada de todo o Direito Penal. E a resposta dele protege qualquer pessoa, inclusive você.

Uma cena da vida real. Imagine que hoje você faz algo totalmente permitido. Ninguém reclama, nenhuma lei proíbe, a vida segue normal. Um ano depois, surge uma lei nova proibindo aquilo. Aí vem a pergunta que assusta. Você pode ser punido pelo que fez antes da lei existir? Guarde essa cena, porque o artigo primeiro responde exatamente isso.

Texto oficial. Leia comigo o texto da lei, palavra por palavra. Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal. São só duas frases curtas. Mas dentro delas moram duas proteções diferentes. Guarde três palavras. Lei anterior. Crime definido. Pena prevista.

A ideia central, em linguagem simples. Em palavras bem simples, funciona assim. Primeiro a lei avisa, depois ela pode punir. Ninguém pode ser surpreendido com um crime inventado depois do fato. E ninguém pode receber uma pena que não estava escrita antes. É o Estado dizendo, com antecedência, o que é proibido e qual é a consequência. Sem esse aviso anterior, não há crime e não há pena.

Uma analogia do dia a dia. Pense num jogo de futebol de rua. Antes da partida, combinam as regras com todo mundo. Vale gol de mão? Pode empurrar? Todo mundo sabe antes de jogar. Seria injusto inventar uma regra no meio do jogo. E punir quem fez algo que, até ali, era permitido. Com a lei penal é igualzinho. A regra precisa existir e ser conhecida antes da jogada. Quem joga sem saber a regra não pode ser expulso por ela.

Desmontando as duas metades. Agora vamos separar as duas frases do artigo. A primeira metade fala do crime. Não há crime sem lei anterior que o defina. Definir é descrever a conduta proibida, com todas as letras. Se a lei não descreveu antes, aquela conduta não é crime. A segunda metade fala da pena. Não há pena sem prévia cominação legal. Cominação é a pena escrita na lei, antes do fato. Não basta proibir, a lei também precisa anunciar a punição. Crime sem lei anterior não existe. Pena sem previsão anterior também não.

Os termos, um por um. Vamos traduzir as palavras difíceis. Anterior quer dizer que a lei já existia antes do fato. Definir é dizer exatamente qual conduta é proibida. Cominação legal é a pena prevista na própria lei. Prévia é antes, com antecedência, sem surpresa. E fato é aquilo que a pessoa fez no mundo real. Juntando tudo, a lei avisa a conduta e a pena, antes de qualquer punição.

O caminho de decisão, sim ou não. Quando cair um caso, percorra este caminho comigo. Primeira pergunta, existia lei proibindo isso antes do fato? Se a resposta for não, pare aqui, não há crime. Se a resposta for sim, faça a segunda pergunta. A pena já estava escrita nessa lei anterior? Se a resposta for não, não há pena para aplicar. Se as duas respostas forem sim, aí sim pode haver crime e pena. Duas perguntas, nessa ordem, resolvem o artigo inteiro.

Comparando lado a lado. Compare os dois lados para nunca confundir. De um lado, o crime, que precisa de lei anterior definindo a conduta. Do outro lado, a pena, que precisa de previsão legal anterior. Crime olha para o que a pessoa fez. Pena olha para a consequência que ela pode sofrer. Um protege contra a proibição surpresa. O outro protege contra a punição surpresa. Os dois juntos formam a proteção completa do artigo primeiro.

Exemplo resolvido. Vamos resolver um exemplo, passo a passo. Em dois mil e vinte, uma conduta era permitida. Em dois mil e vinte e um, uma lei nova passou a proibir essa conduta. A pessoa fez a conduta em dois mil e vinte, antes da lei. Pergunta um, existia lei anterior proibindo? Não. Então não há crime, e a história acaba aqui. Agora o exemplo contrário. A lei já proibia e já previa a pena desde dois mil e dezenove. A pessoa fez a conduta em dois mil e vinte, sabendo da regra. Pergunta um, sim. Pergunta dois, sim. Nesse caso, pode responder pelo crime e pela pena prevista.

Pegadinhas de prova. Cuidado com as trocas que a prova adora fazer. Primeira pegadinha, trocar anterior por posterior. Lei posterior criando crime para fato antigo, isso o artigo proíbe. Segunda pegadinha, dizer que basta a conduta ser errada ou feia. Errado na moral não é crime sem lei definindo. Terceira pegadinha, esquecer a segunda metade do artigo. Muita gente lembra do crime e esquece da pena prevista. Quarta pegadinha, achar que costume ou decisão de juiz cria crime. Crime só nasce de lei, escrita e anterior ao fato.

Perguntas para responder de cabeça. Agora pause na sua cabeça e responda sem olhar. Primeira pergunta, o que precisa existir antes do fato? Resposta, uma lei definindo a conduta como crime. Segunda pergunta, e para a pena existir? Resposta, a pena precisa estar prevista nessa lei anterior. Terceira pergunta, conduta feia, mas sem lei proibindo, é crime? Resposta, não, sem lei anterior não há crime. Se você acertou as três, o artigo já é seu.

Onde as pessoas travam. Repare onde quase todo mundo trava. Trava um, confundir lei anterior com lei mais nova. Conserto, anterior é antes do fato, sempre olhando para trás. Trava dois, achar que a pena pode ser inventada no julgamento. Conserto, a pena já vem escrita na lei, antes de tudo. Trava três, decorar a frase sem entender as duas metades. Conserto, crime de um lado, pena do outro, cada um com seu aviso.

Ensine de volta. Agora ensine de volta, como se explicasse para um amigo. Diga com suas palavras, ninguém pode ser punido de surpresa. Primeiro a lei avisa o que é crime e qual é a pena. Só depois disso ela pode punir quem descumprir. Se você consegue explicar assim, sem ler, você aprendeu de verdade.

Para guardar. Para guardar, repita a fórmula comigo. Lei anterior definindo, crime possível. Pena prevista antes, punição possível. Sem aviso anterior, sem crime e sem pena. Primeiro a lei avisa, depois ela pune. Esse é o artigo primeiro do Código Penal. Na próxima, a gente continua a partir daqui.''';

const estudoLeiSecaCpArt1 = EstudoAudioPlayerEstudos(
  ideiaTitulo: 'Sem lei anterior, não há crime nem pena',
  ideiaCentral: 'Ninguém pode ser punido por conduta que nenhuma lei anterior definia como crime, e nenhuma pena existe sem previsão legal prévia.',
  ideiaComplemento: 'É o princípio da legalidade, na face da anterioridade. A lei precisa existir antes do fato, definindo o crime e cominando a pena. Lei nova que cria crime ou aumenta pena não alcança fato passado. A proteção vale para os dois lados: o fato proibido e a punição aplicada.',
  cornellPerguntas: [
    'O que precisa existir antes do fato para haver crime?',
    'E para haver pena, o que precisa existir antes?',
    'Conduta feia ou errada, mas sem lei proibindo, é crime?',
    'Lei nova pode punir fato antigo?',
    'Costume ou decisão de juiz cria crime?',
  ],
  cornellAnotacoes: [
    'Uma lei anterior definindo aquela conduta como crime, com todas as letras. Sem lei anterior, a conduta não é crime.',
    'A pena precisa estar prevista na lei anterior. Não basta proibir, a lei também anuncia a punição antes do fato.',
    'Não. Errado na moral não é crime sem lei definindo. Crime só nasce de lei escrita e anterior.',
    'Não. Lei posterior criando crime para fato antigo é exatamente o que o artigo primeiro proíbe.',
    'Não. Crime só nasce de lei. Costume e decisão de juiz não criam crime nem pena.',
  ],
  cornellSintese: 'Crime de um lado, pena do outro, cada um com seu aviso anterior. Primeiro a lei avisa o que é proibido e qual é a consequência, só depois ela pode punir.',
  formulaFrase: 'Lei anterior + conduta definida = crime\nLei anterior + pena prevista = pena',
  formulaExplicacao: 'Se falta uma das duas, a conta não fecha e não há punição. As duas travas precisam estar de pé ao mesmo tempo.',
  formulaPassos: ['A conduta estava proibida por lei? Se não estava, não há crime.', 'A lei é anterior ao fato? Se veio depois, não alcança o que já passou.', 'A pena estava prevista nessa lei? Se não estava, não há pena a aplicar.'],
  termos: [
    TermoEstudoPlayerEstudos(termo: 'Anterior', explicacao: 'Que já existia antes do fato. A lei precisa ser mais velha que a conduta, nunca criada depois para punir o passado.'),
    TermoEstudoPlayerEstudos(termo: 'Definir o crime', explicacao: 'Descrever na lei, com todas as letras, qual conduta é proibida. Se a lei não descreveu antes, aquela conduta não é crime.'),
    TermoEstudoPlayerEstudos(termo: 'Cominação legal', explicacao: 'A pena escrita na própria lei. Cominar é anunciar a punição com antecedência, para ninguém ser punido de surpresa.'),
    TermoEstudoPlayerEstudos(termo: 'Prévia', explicacao: 'Antes, com antecedência. A previsão da pena vem antes do fato, igual ao aviso da proibição.'),
    TermoEstudoPlayerEstudos(termo: 'Fato', explicacao: 'Aquilo que a pessoa fez no mundo real, na data em que fez. É contra essa data que se confere se a lei já existia.'),
    TermoEstudoPlayerEstudos(termo: 'Anterioridade da lei penal', explicacao: 'O nome deste princípio, que é a epígrafe do artigo primeiro. A lei penal só alcança fatos posteriores a ela.'),
  ],
  exemploTitulo: 'A mesma conduta, em datas diferentes',
  exemploTexto: 'Imagine vender o produto X. Em janeiro ela ainda não era crime. Em fevereiro, uma lei nova passa a defini-la como crime. Quem vendeu em janeiro não pode ser punido pela lei de fevereiro, porque ela não é anterior ao fato. Se a pessoa pratica a conduta depois que a lei já está vigente, aí sim pode responder pelo crime e pela pena previstos nela.',
);
