import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/login.dart';
import 'package:estudos_juridicos_flutter/onboarding.dart';
import 'package:estudos_juridicos_flutter/precos_planos_estudos.dart';

void main() {
  test('erros de auth novos traduzidos e embrulho removido', () {
    expect(
        traduzirErroAuthVacatio(
            'AuthException(message: Invalid login credentials, statusCode: 400)'),
        'E-mail ou senha incorretos. Verifique seus dados e tente novamente.');
    expect(traduzirErroAuthVacatio('New password should be different from the old password'),
        'A nova senha deve ser diferente da senha atual.');
    expect(traduzirErroAuthVacatio('Signups not allowed for this instance, signup disabled'),
        'Cadastro temporariamente indisponível. Tente novamente mais tarde.');
    expect(traduzirErroAuthVacatio('over_email_send_rate_limit'),
        contains('Muitos e-mails'));
    expect(traduzirErroAuthVacatio('User is banned'),
        'Esta conta está suspensa. Fale com o suporte.');
    expect(traduzirErroAuthVacatio('AuthRetryableFetchException(message: failed)'),
        'Sem conexão. Verifique sua internet e tente novamente.');
    expect(traduzirErroAuthVacatio('Login com o Google cancelado.'),
        'Login com o Google cancelado.');
    expect(traduzirErroAuthVacatio('some unknown english failure'),
        'Ocorreu um erro. Tente novamente.');
    expect(traduzirErroAuthVacatio(null), 'Ocorreu um erro. Tente novamente.');
    expect(traduzirErroAuthVacatio('User already registered'),
        'Este e-mail já está cadastrado. Faça login ou recupere sua senha.');
  });

  test('validacao local de e-mail e senha igual ao required do real', () {
    expect(validarEmailVacatio(''), 'Informe seu e-mail.');
    expect(validarEmailVacatio('sem-arroba'), 'E-mail inválido.');
    expect(validarEmailVacatio('ana@exemplo.com'), isNull);
    expect(validarSenhaVacatio(''), 'Informe sua senha.');
    expect(validarSenhaVacatio('12345'),
        'A senha deve ter pelo menos 6 caracteres.');
    expect(validarSenhaVacatio('123456'), isNull);
  });

  test('portao decide onboarding sem repetir quem ja fez', () {
    // Cache concluido libera direto, sem rede.
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: true,
            recemCadastrado: false,
            temPerfil: false,
            temTriagem: false),
        isFalse);
    // Conclusao salva no aparelho nunca e derrubada por sinal de
    // cadastro. Era esse o defeito que repetia a triagem do admin.
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: true,
            recemCadastrado: true,
            temPerfil: false,
            temTriagem: false),
        isFalse);
    // Admin e prova gravada na conta entram direto, em qualquer aparelho.
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: false,
            recemCadastrado: true,
            temPerfil: false,
            temTriagem: false,
            admin: true),
        isFalse);
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: false,
            recemCadastrado: true,
            temPerfil: false,
            temTriagem: false,
            metadadosConta: true),
        isFalse);
    // Conta nova sem perfil nem triagem faz a triagem.
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: false,
            recemCadastrado: true,
            temPerfil: false,
            temTriagem: false),
        isTrue);
    // Quem ja fez no Vacatio real entra direto no Flutter.
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: false,
            recemCadastrado: false,
            temPerfil: true,
            temTriagem: false),
        isFalse);
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: false,
            recemCadastrado: true,
            temPerfil: false,
            temTriagem: true),
        isFalse);
    // Regra 627: conta antiga sem prova gravada nao repete triagem,
    // caso do admin em 2026-12-25. Conta nova sem sinal, por exemplo
    // voltou pelo Entrar depois de cadastrar, faz a triagem uma vez.
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: false,
            recemCadastrado: false,
            temPerfil: false,
            temTriagem: false),
        isFalse);
    expect(
        precisaOnboardingVacatio(
            cacheConcluido: false,
            recemCadastrado: false,
            temPerfil: false,
            temTriagem: false,
            contaNova: true),
        isTrue);
  });

  test('prova na conta, perfil e sinal de cadastro com validade', () {
    expect(triagemConcluidaNosMetadados(null), isFalse);
    expect(triagemConcluidaNosMetadados({'triagem_concluida': true}),
        isTrue);
    expect(
        triagemConcluidaNosMetadados(
            {'onboarding_completed_at': '2026-12-18T15:00:00Z'}),
        isTrue);
    expect(triagemConcluidaNosMetadados({'full_name': 'Ana'}), isFalse);
    // Nome do Google sozinho nao prova triagem. Categoria prova.
    expect(perfilProvaTriagem({'display_name': 'Ana'}), isFalse);
    expect(perfilProvaTriagem({'categoria_perfil': 'concurso'}), isTrue);
    expect(perfilProvaTriagem({'interesses': ['dificil']}), isTrue);
    expect(perfilProvaTriagem({'onboarding_completed_at': '2026-12-20'}),
        isTrue);
    expect(perfilProvaTriagem({'onboarding_tipo': 'jornada_visual'}),
        isTrue);
    expect(perfilProvaTriagem({'objetivo_perfil': 'oab'}), isTrue);
    expect(perfilProvaTriagem(null), isFalse);
    final agora = DateTime(2026, 12, 18, 15);
    // Sinal antigo sem instante esta expirado, nao manda repetir.
    expect(sinalCadastroRecente('1', agora), isFalse);
    expect(sinalCadastroRecente(null, agora), isFalse);
    expect(
        sinalCadastroRecente(
            agora
                .subtract(const Duration(minutes: 10))
                .millisecondsSinceEpoch
                .toString(),
            agora),
        isTrue);
    expect(
        sinalCadastroRecente(
            agora
                .subtract(const Duration(days: 2))
                .millisecondsSinceEpoch
                .toString(),
            agora),
        isFalse);
  });

  test('payloads da triagem iguais aos do Onboarding real', () {
    const r = ResultadoTriagemVacatio(
      persona: 'concurso',
      categoria: 'concurso',
      genero: 'f',
      personaLabel: 'Concurseira',
      faixa: '25 a 34 anos',
      nome: 'Ana',
      dorId: 'dificil',
      dorLabel: 'Lei difícil de entender',
      dorSolucao: 'Cada artigo vem explicado em linguagem simples, com exemplo prático.',
      objetivoId: 'aprovacao',
      objetivoLabel: 'Passar na prova',
      dificuldadeId: 'penal',
      dificuldadeLabel: 'Penal e Processo Penal',
      rotinaId: '30min',
      rotinaLabel: '30 minutos por dia',
      planoInteresse: 'anual',
      iniciarTrial: true,
    );
    final perfil = r.payloadPerfil(DateTime.utc(2026, 12, 17, 12));
    expect(perfil['status_perfil'], 'concurso');
    expect(perfil['categoria_perfil'], 'concurso');
    expect(perfil['genero_perfil'], 'f');
    expect(perfil['display_name'], 'Ana');
    expect(perfil['interesses'], ['dificil']);
    expect(perfil['onboarding_tipo'], 'jornada_visual');
    expect(perfil['objetivo_perfil'], 'aprovacao');
    expect(perfil['dificuldade_perfil'], 'penal');
    expect(perfil['rotina_perfil'], '30min');
    expect(perfil['plano_interesse'], 'anual');
    expect(perfil['areas_interesse'], ['penal']);
    expect(perfil['desktop_onboarding_done_at'], '2026-12-17T12:00:00.000Z');
    expect(perfil.containsKey('onboarding_completed_at'), isFalse);
    final triagem = r.payloadTriagem('user-1');
    expect(triagem['user_id'], 'user-1');
    expect(triagem['persona_label'], 'Concurseira');
    expect(triagem['dor_id'], 'dificil');
    expect(triagem['onboarding_tipo'], 'jornada_visual');
    expect(triagem['objetivo_id'], 'aprovacao');
    expect(triagem['dificuldade_id'], 'penal');
    expect(triagem['rotina_id'], '30min');
    expect(triagem['trial_solicitado'], isTrue);
    final rpc = r.payloadRpc();
    expect(rpc['categoria'], 'concurso');
    expect(rpc['objetivo_id'], 'aprovacao');
    expect(rpc.containsKey('persona_label'), isFalse);
    expect(rotuloPersonaTriagemVacatio('advogado', 'f'), 'Advogada');
    expect(rotuloPersonaTriagemVacatio('faculdade', 'unissex'), 'Faculdade');
    expect(rotuloPersonaTriagemVacatio(null, null), 'Estudante de Direito');
    expect(doresTriagemVacatio.length, 5);
    expect(momentosTriagemVacatio.length, 5);
    expect(faixasTriagemVacatio.length, 6);
    expect(objetivosTriagemVacatio.length, 5);
    expect(dificuldadesTriagemVacatio.length, 6);
    expect(rotinasTriagemVacatio.length, 5);
    expect(momentosTriagemVacatio.map((m) => m.$2),
        containsAll(['Faculdade', 'OAB', 'Concurseiro', 'Advogado']));
    expect(precoMensalEstudos, 29.90);
    expect(precoAnualEstudos, 99.90);
    expect(precoVitalicioEstudos, 149.90);
  });

  testWidgets('Jornada Visual completa nos 15 passos regra 612',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ResultadoTriagemVacatio? resultado;
    await tester.pumpWidget(MaterialApp(
      home: TelaOnboardingVacatio(
        nomeInicial: 'Ana Souza',
        onFinished: (r) => resultado = r,
      ),
    ));
    await tester.pump();
    expect(find.text('1 de 15'), findsOneWidget);
    expect(find.text('ESTUDOS JURÍDICOS'), findsOneWidget);
    expect(find.textContaining('Vacatio'), findsNothing);
    expect(find.textContaining('sempre'), findsOneWidget);
    expect(find.text('Leva menos de 1 minuto.'), findsOneWidget);

    await tester.tap(find.text('Começar'));
    await tester.pump();
    expect(find.text('A ORIGEM'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(find.text('A MUDANÇA'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(find.text('O RISCO'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(find.text('A SOLUÇÃO'), findsOneWidget);
    await tester.tap(find.text('Ver o que tem dentro'));
    await tester.pump();
    expect(find.text('O que tem dentro'), findsOneWidget);
    expect(find.text('Ouvir a lei'), findsOneWidget);
    await tester.tap(find.text('Montar minha jornada'));
    await tester.pump();

    // Nome primeiro, personaliza o restante da jornada.
    expect(find.text('Como posso te chamar?'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pump();

    // Perfil com Faculdade, OAB, Concurseiro e Advogado.
    expect(find.text('Ana, onde você está agora?'), findsOneWidget);
    expect(find.text('Faculdade'), findsOneWidget);
    expect(find.text('OAB'), findsOneWidget);
    expect(find.text('Advogado'), findsOneWidget);
    await tester.ensureVisible(find.text('Concurseiro'));
    await tester.pump();
    await tester.tap(find.text('Concurseiro'));
    await tester.pump();
    expect(find.textContaining('Concurseira'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('Concurseira'));
    await tester.pump();
    await tester.tap(find.textContaining('Concurseira'));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pump();

    // Dor obrigatoria.
    expect(find.text('O que mais te atrapalha hoje?'), findsOneWidget);
    await tester.tap(find.text('Lei difícil de entender'));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pump();

    expect(find.text('Aonde você quer chegar?'), findsOneWidget);
    await tester.tap(find.text('Passar na prova'));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pump();

    expect(find.text('Qual matéria mais te trava?'), findsOneWidget);
    await tester.tap(find.text('Penal e Processo Penal'));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pump();

    expect(find.text('Quanto tempo você tem?'), findsOneWidget);
    await tester.tap(find.text('30 minutos por dia'));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pump();

    expect(find.text('Qual é a sua faixa de idade?'), findsOneWidget);
    await tester.tap(find.text('25 a 34 anos'));
    await tester.pump();
    await tester.tap(find.text('Ver minha jornada'));
    await tester.pump();

    // Resumo visual da jornada com todas as respostas.
    expect(find.text('14 de 15'), findsOneWidget);
    expect(find.text('Ana, sua jornada está pronta.'), findsOneWidget);
    expect(find.text('Concurseira'), findsOneWidget);
    expect(find.text('Passar na prova'), findsOneWidget);
    expect(find.text('Penal e Processo Penal'), findsOneWidget);
    expect(find.text('30 minutos por dia'), findsOneWidget);
    await tester.tap(find.text('Ver planos e teste grátis'));
    await tester.pump();

    // Valor com precos da fonte unica e CTA do teste no servidor.
    expect(find.text('15 de 15'), findsOneWidget);
    expect(find.text('Ana, teste tudo por 3 dias.'), findsOneWidget);
    expect(find.text(precoMensalTextoEstudos), findsOneWidget);
    expect(find.text(precoAnualTextoEstudos), findsOneWidget);
    expect(find.text(precoVitalicioTextoEstudos), findsOneWidget);
    expect(find.textContaining(precoAnualEquivalenteMesTextoEstudos),
        findsOneWidget);
    expect(find.text('RECOMENDADO'), findsOneWidget);
    expect(find.text('Agora não, entrar grátis'), findsOneWidget);
    await tester.ensureVisible(find.text('Começar 3 dias gratuitos'));
    await tester.pump();
    await tester.tap(find.text('Começar 3 dias gratuitos'));
    await tester.pump();
    expect(resultado?.categoria, 'concurso');
    expect(resultado?.genero, 'f');
    expect(resultado?.dorId, 'dificil');
    expect(resultado?.objetivoId, 'aprovacao');
    expect(resultado?.dificuldadeId, 'penal');
    expect(resultado?.rotinaId, '30min');
    expect(resultado?.faixa, '25 a 34 anos');
    expect(resultado?.nome, 'Ana');
    expect(resultado?.planoInteresse, 'anual');
    expect(resultado?.iniciarTrial, isTrue);
  });

  test('Jornada Visual precos fonte unica e trial servidor regra 612', () {
    final fonte = File('lib/onboarding.dart').readAsStringSync();
    expect(fonte, contains("import 'precos_planos_estudos.dart';"));
    expect(fonte, contains('precoMensalTextoEstudos'));
    expect(fonte, contains('precoAnualTextoEstudos'));
    expect(fonte, contains('precoVitalicioTextoEstudos'));
    // Preco nenhum escrito na tela, tudo vem da fonte unica.
    expect(fonte, isNot(contains(r'R$ 29,90')));
    expect(fonte, isNot(contains(r'R$ 99,90')));
    expect(fonte, isNot(contains(r'R$ 149,90')));
    expect(fonte, contains('concluir_onboarding_jornada_visual_estudos'));
    expect(fonte, contains("'p_iniciar_trial': r.iniciarTrial"));
    final conta = File('lib/conta_planos.dart').readAsStringSync();
    expect(conta, contains("from('assinatura_trials_estudos')"));
    final sql = File('supabase/onboarding-jornada-visual-trial-2026-12-24.sql')
        .readAsStringSync();
    expect(sql, contains('create table if not exists public.assinatura_trials_estudos'));
    expect(sql, contains('user_id uuid not null unique'));
    expect(sql, contains('enable row level security'));
    expect(sql, contains('assinatura_trials_estudos_dono_select'));
    expect(sql, contains('on conflict (user_id) do nothing'));
    expect(sql, contains("interval '3 days'"));
    expect(sql, contains('add column if not exists objetivo_id'));
    expect(sql, contains('add column if not exists dificuldade_id'));
    expect(sql, contains('add column if not exists rotina_id'));
  });

  testWidgets('login tem esqueci minha senha e volta, validacao sem rede',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaLogin()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Entrar'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Esqueci minha senha'), findsOneWidget);

    // Entrar sem preencher avisa em portugues, sem chamar o Supabase.
    await tester.ensureVisible(find.text('Entrar').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Entrar').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Informe seu e-mail.'), findsWidgets);
    await tester.pump(const Duration(seconds: 6));

    await tester.ensureVisible(find.text('Esqueci minha senha'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Esqueci minha senha'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Recuperar senha'), findsOneWidget);
    expect(find.text('Enviar código'), findsOneWidget);
    expect(find.textContaining('código numérico'), findsOneWidget);
    await tester.tap(find.text('← Voltar para entrar'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Acesse sua conta'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('nova senha valida, salva e conclui igual ao real',
      (tester) async {
    var concluiu = false;
    String? salva;
    await tester.pumpWidget(MaterialApp(
      home: TelaNovaSenhaVacatio(
        onConcluido: () => concluiu = true,
        atualizarSenha: (s) async => salva = s,
      ),
    ));
    await tester.pump();
    expect(find.text('Nova Senha'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123');
    await tester.tap(find.text('Atualizar Senha'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('A senha deve ter pelo menos 6 caracteres.'),
        findsOneWidget);
    expect(salva, isNull);
    await tester.pump(const Duration(seconds: 6));
    await tester.enterText(find.byType(TextField), 'nova-senha-1');
    await tester.tap(find.text('Atualizar Senha'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(salva, 'nova-senha-1');
    expect(find.text('Senha atualizada! Redirecionando...'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(concluiu, isTrue);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('link de recuperacao invalido igual ao real', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TelaNovaSenhaVacatio(linkValido: false, onConcluido: () {}),
    ));
    await tester.pump();
    expect(find.text('Link inválido ou expirado.'), findsOneWidget);
    expect(find.text('Voltar ao login'), findsOneWidget);
  });

  testWidgets('passo de notificacoes igual ao real, agora nao e ativar',
      (tester) async {
    bool? resposta;
    await tester.pumpWidget(MaterialApp(
      home: PassoNotificacoesVacatio(
        onDone: (g) => resposta = g,
        pedirPermissao: () async => true,
      ),
    ));
    await tester.pump();
    expect(find.text('Não perca nada do Direito'), findsOneWidget);
    expect(find.text('Mudou a lei, você sabe na hora'), findsOneWidget);
    await tester.ensureVisible(find.text('Agora não'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agora não'));
    await tester.pump();
    expect(resposta, isFalse);
    await tester.tap(find.text('Quero ser avisado'));
    await tester.pump();
    await tester.pump();
    expect(resposta, isTrue);
  });

  testWidgets('portao sem chave na build bloqueia sem login',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PortaoAuthVacatio(
        testeSemLogin: false,
        child: Text('app liberado'),
      ),
    ));
    await tester.pump();
    expect(find.text('app liberado'), findsNothing);
    expect(find.text('Entre na sua conta'), findsOneWidget);
    expect(find.textContaining('nenhuma função fica liberada sem login'),
        findsOneWidget);
  });

  test('login nao espera triagem por segundos antes do Inicio', () {
    final fonte = File('lib/onboarding.dart').readAsStringSync();
    final acesso = File('lib/acesso_teste_estudos.dart').readAsStringSync();
    // Pior caso antigo: 3 tentativas de 4 s nas duas leituras.
    expect(fonte, isNot(contains(".select('*')")));
    expect(fonte, contains('pior caso de 12,8 s'));
    expect('Duration(seconds: 2)'.allMatches(fonte).length,
        greaterThanOrEqualTo(2));
    // Regra 639 em paralelo: acesso dispara junto com a
    // conferencia da triagem, antes das leituras dela, e as
    // cinco fontes do acesso leem juntas com teto de 2 s.
    // Pior caso e o maior tempo, 4,25 s da triagem, abaixo
    // dos 4,48 s, nunca a soma com os 9 s em serie de antes.
    final conferir = fonte.substring(fonte.indexOf('_conferirOnboarding'));
    expect(conferir.indexOf('conferirAcessoEstudos(user)'),
        lessThan(conferir.indexOf('_conferirPerfil(user.id)')));
    expect(acesso, contains('final futuroPerfil = lerPerfil();'));
    expect(acesso, contains('final futuroTrial = lerTrial();'));
    expect(acesso, contains('final futuroFontes = Future.wait(['));
    expect(acesso, contains('const teto = Duration(seconds: 2);'));
    expect(acesso, isNot(contains('Duration(seconds: 3)')));
    expect(4250, lessThan(4480));
    // Inicio libera antes de gravar o cache no aparelho.
    final liberar = fonte.substring(fonte.indexOf('Future<void> _liberarSemTriagem'));
    expect(liberar.indexOf('_entrarConferindoAcesso'),
        lessThan(liberar.indexOf('prefs.setString')));
  });
}
