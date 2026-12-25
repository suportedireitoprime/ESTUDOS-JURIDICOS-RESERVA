// Internas e funcoes soltas: Chat anexo e ditado, Dicionario voz,
// Resumos geracao, Horus em Configuracoes, apresentacao do livro,
// normas e residuo Aprender fora sem tirar Praticar e Estudar.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/chat_juridico.dart';
import 'package:estudos_juridicos_flutter/conta_planos.dart';
import 'package:estudos_juridicos_flutter/dicionario.dart';
import 'package:estudos_juridicos_flutter/estudo.dart';
import 'package:estudos_juridicos_flutter/internas_normas.dart';
import 'package:estudos_juridicos_flutter/main.dart' show rotasAlunoVacatio;
import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:estudos_juridicos_flutter/voz_vacatio.dart';

class DitadoFake implements DitadoVozVacatio {
  DitadoFake(this.texto);
  final String texto;
  bool _ouvindo = false;
  @override
  bool get ouvindo => _ouvindo;
  @override
  Future<void> alternar({
    required void Function(String parcial) aoParcial,
    required void Function(String textoFinal) aoFinal,
    required void Function(String mensagem) aoErro,
  }) async {
    _ouvindo = true;
    aoParcial(texto);
    _ouvindo = false;
    aoFinal(texto);
  }

  @override
  Future<void> parar() async => _ouvindo = false;
}

Widget envolver(Widget filho) => MaterialApp(home: filho);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('aprender fora, praticar e estudar preservados', () {
    expect(secoesEstudo.map((s) => s.titulo), isNot(contains('Aprender')));
    expect(secoesEstudo.map((s) => s.titulo), contains('Praticar'));
    expect(rotasAlunoVacatio.where((r) => r.startsWith('/aprender')), isEmpty);
    expect(rotasAlunoVacatio, contains('/praticar'));
    expect(rotasAlunoVacatio, contains('/estudos'));
    expect(rotasAlunoVacatio, contains('/apresentacao/:id'));
    expect(rotasAlunoVacatio, contains('/normas/:slug'));
    expect(telaDaSecao('Praticar'), isA<TelaQuestoes>());
  });

  test('anexo: mime, parte multimodal e previa do real', () {
    expect(mimeAnexoChatJuridico('foto.JPG'), 'image/jpeg');
    expect(mimeAnexoChatJuridico('prova.pdf'), 'application/pdf');
    expect(mimeAnexoChatJuridico('audio.m4a'), 'audio/mp4');
    const img = AnexoChatJuridico(
        mime: 'image/jpeg', dadosBase64: 'abc', nome: 'foto.jpg');
    expect(parteAnexoChatJuridico(img)['type'], 'image_url');
    const pdf = AnexoChatJuridico(
        mime: 'application/pdf', dadosBase64: 'abc', nome: 'prova.pdf');
    expect(parteAnexoChatJuridico(pdf)['type'], 'file');
    const audio = AnexoChatJuridico(
        mime: 'audio/mpeg', dadosBase64: 'abc', nome: 'audio.mp3');
    expect(parteAnexoChatJuridico(audio)['type'], 'input_audio');
    final previa = previaDeRespostaAnexo(
        'DESCRICAO: Foto de uma prova. || SUGESTOES: Fazer resumo | Corrigir',
        img);
    expect(previa.descricao, 'Foto de uma prova.');
    expect(previa.sugestoes, ['Fazer resumo', 'Corrigir']);
  });

  testWidgets('chat anexo pdf com previa, sugestao e envio',
      (tester) async {
    List<MensagemChatJuridico>? historicoEnviado;
    await tester.pumpWidget(envolver(TelaChatJuridico(
      verificarAcesso: () async =>
          const AcessoChatJuridico(logado: true, premium: true),
      enviarMensagem: (historico, analise) async {
        historicoEnviado = historico;
        return const RespostaChatJuridico('Resumo do documento.');
      },
      escolherAnexo: (tipo) async => const AnexoChatJuridico(
          mime: 'application/pdf',
          dadosBase64: 'abc',
          nome: 'prova.pdf'),
      analisarAnexo: (anexo) async => const PreviaAnexoChatJuridico(
        carregando: false,
        descricao: 'Prova de Direito Penal.',
        sugestoes: sugestoesPadraoAnexoChat,
      ),
    )));
    await tester.pump();
    await tester.tap(find.byTooltip('Anexar arquivo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Câmera'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
    // Build 155 tirou o anexo de audio do menu do chat.
    expect(find.text('Áudio'), findsNothing);
    await tester.tap(find.byKey(const Key('chat-anexo-pdf')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Identificado:'), findsOneWidget);
    expect(find.textContaining('Prova de Direito Penal.'), findsOneWidget);
    expect(find.text('prova.pdf'), findsOneWidget);
    await tester.tap(find.text('Fazer resumo'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(historicoEnviado!.last.anexo?.nome, 'prova.pdf');
    expect(historicoEnviado!.last.texto, 'Fazer resumo');
    expect(find.text('Resumo do documento.'), findsOneWidget);
  });

  testWidgets('chat ditado preenche o campo', (tester) async {
    await tester.pumpWidget(envolver(TelaChatJuridico(
      verificarAcesso: () async =>
          const AcessoChatJuridico(logado: true, premium: true),
      ditado: DitadoFake('o que é habeas corpus'),
    )));
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-microfone')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final campo = tester.widget<TextField>(
        find.byKey(const Key('chat-juridico-campo')));
    expect(campo.controller!.text, 'o que é habeas corpus');
  });

  testWidgets('dicionario busca por voz preenche a busca', (tester) async {
    await tester.pumpWidget(
        envolver(Scaffold(body: TelaDicionario(ditado: DitadoFake('usucapião')))));
    await tester.pump();
    await tester.tap(find.byKey(const Key('dicionario-busca-voz')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('usucapião'), findsWidgets);
  });

  test('resumos prompt e json do gerarViaOmni', () {
    const resumo = ResumoJuridico(
        id: '1',
        area: 'Penal',
        tema: 'Crimes',
        subtema: 'Furto',
        markdown: 'Texto');
    expect(promptMetodologiaResumo(resumo, 'cornell'),
        contains('Método Cornell'));
    expect(promptMetodologiaResumo(resumo, 'feynman'),
        contains('Técnica Feynman'));
    final json = jsonMetodologiaResumo(
        '```json\n{"conceito":"Furto","explicacao_simples":"Pegar o alheio"}\n```');
    expect(json['conceito'], 'Furto');
  });

  testWidgets('resumos gera metodo que falta e mostra', (tester) async {
    const resumo = ResumoJuridico(
        id: 'r1',
        area: 'Penal',
        tema: 'Crimes',
        subtema: 'Furto',
        markdown: 'Texto do resumo');
    var gerou = '';
    await tester.pumpWidget(envolver(LeitorResumoJuridico(
      resumo: resumo,
      metodoInicial: 'cornell',
      carregarMetodologias: (id) async => const MetodologiasResumo(),
      gerarMetodologia: (r, metodo) async {
        gerou = metodo;
        return {
          'palavras_chave': ['furto'],
          'perguntas': [
            {'pergunta': 'O que é furto?', 'resposta': 'Subtrair coisa alheia.'}
          ],
          'anotacoes': [
            {'topico': 'Conceito', 'conteudo': 'Art. 155 do CP.'}
          ],
          'resumo_geral': 'Furto é subtrair coisa alheia móvel.',
        };
      },
    )));
    await tester.pumpAndSettle();
    expect(gerou, 'cornell');
    expect(find.textContaining('Furto é subtrair'), findsWidgets);
  });

  testWidgets('resumos falha de geracao mostra estado honesto',
      (tester) async {
    const resumo = ResumoJuridico(
        id: 'r2',
        area: 'Penal',
        tema: 'Crimes',
        subtema: 'Furto',
        markdown: 'Texto');
    await tester.pumpWidget(envolver(LeitorResumoJuridico(
      resumo: resumo,
      carregarMetodologias: (id) async => const MetodologiasResumo(),
      gerarMetodologia: (r, metodo) async =>
          throw const GeracaoMetodoResumoException(
              'Não foi possível gerar agora. Tente novamente.'),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cornell'));
    await tester.pumpAndSettle();
    expect(find.text('Gerar com IA'), findsOneWidget);
    await tester.tap(find.byKey(const Key('resumo-gerar-cornell')));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível gerar agora. Tente novamente.'),
        findsOneWidget);
    expect(find.text('Gerar com IA'), findsOneWidget);
  });

  testWidgets('configuracoes abre horus completo em ajustes',
      (tester) async {
    await tester.pumpWidget(envolver(const TelaConfiguracoesVacatio()));
    await tester.pump();
    await tester.tap(find.text('Horus no WhatsApp'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Ajustes do Horus'), findsOneWidget);
  });

  testWidgets('apresentacao do livro com slides e acoes', (tester) async {
    await tester.pumpWidget(envolver(TelaApresentacaoLivro(
      apresentacaoId: 'abc',
      carregar: (id) async => const DadosApresentacao(
        id: 'abc',
        titulo: 'Direito Penal em slides',
        slides: [
          SlideApresentacao(indice: 0),
          SlideApresentacao(indice: 1),
        ],
        curtidas: 3,
        comentarios: [
          ComentarioApresentacao(
              id: 'c1', texto: 'Muito bom', criadoEm: '2026-12-17T10:00:00Z'),
        ],
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Direito Penal em slides'), findsOneWidget);
    expect(find.textContaining('Slide 1 de 2'), findsWidgets);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Salvar'), findsOneWidget);
    await tester.tap(find.byTooltip('Próximo slide'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Slide 2 de 2'), findsWidgets);
  });

  testWidgets('normas lista, busca e detalhe', (tester) async {
    await tester.pumpWidget(envolver(TelaOutrasNormas(
      slug: 'leis',
      carregar: (tipo) async => const [
        NormaVacatio(
          id: 'n1',
          tipoAto: 'Lei',
          numeroAto: 'Lei nº 15.000/2026',
          ementa: 'Dispõe sobre estudo jurídico.',
          dataDou: '2026-12-17',
          textoCompleto: 'Art. 1º Fica instituído o estudo.\n\nArt. 2º Vigora já.',
          explicacao: 'Explicação simples da lei.',
        ),
        NormaVacatio(
          id: 'n2',
          tipoAto: 'Lei',
          numeroAto: 'Lei nº 15.001/2026',
          ementa: 'Outra ementa.',
          dataDou: '2026-12-16',
        ),
      ],
    )));
    await tester.pumpAndSettle();
    expect(find.text('Leis Ordinárias'), findsWidgets);
    expect(find.text('2 atos'), findsOneWidget);
    expect(find.text('Lei nº 15.000/2026'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('normas-busca')), '15.001');
    await tester.pumpAndSettle();
    expect(find.text('1 ato'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('normas-busca')), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lei nº 15.000/2026'));
    await tester.pumpAndSettle();
    expect(find.text('Inteiro Teor'), findsOneWidget);
    expect(find.textContaining('Art. 1º'), findsOneWidget);
  });

  testWidgets('normas slug invalido igual ao real', (tester) async {
    await tester.pumpWidget(
        envolver(const TelaOutrasNormas(slug: 'inexistente')));
    await tester.pump();
    expect(find.text('Categoria inválida.'), findsOneWidget);
  });
}
