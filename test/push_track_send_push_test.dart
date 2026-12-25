import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 546 jurisprudencia sem funcao de refino', () {
    final tela = File('lib/jurisprudencia_profunda.dart').readAsStringSync();
    expect(tela.contains('jurisprudencia-refinar'), isFalse);
    expect(tela.contains('ementaRefinada.isNotEmpty'), isTrue);
  });

  test('regra 546 push-track dono so escreve o seu', () {
    final funcao =
        File('supabase/functions/push-track/index.ts').readAsStringSync();
    expect(funcao.contains('getUser'), isTrue);
    expect(funcao.contains('user_id: userId'), isTrue);
    expect(funcao.contains('ja_registrado'), isTrue);
    final sql = File('supabase/push-track-send-push-2026-12-23.sql')
        .readAsStringSync();
    expect(sql.contains('enable row level security'), isTrue);
    expect(sql.contains('push_aberturas_insert_dono'), isTrue);
  });

  test('regra 546 send-push caminho novo sem credencial nao queima trava',
      () {
    final funcao =
        File('supabase/functions/send-push/index.ts').readAsStringSync();
    expect(funcao.contains('push-boletins'), isTrue);
    expect(funcao.contains('sem_credencial_fcm'), isTrue);
    expect(funcao.contains('so_para_voce'), isTrue);
    expect(funcao.contains('push_envios_gerais'), isTrue);
  });

  test('preparo push 2026-12-24 registro, canais e abertura', () {
    final conta = File('lib/conta_servicos.dart').readAsStringSync();
    expect(conta.contains('registrar_device_token'), isTrue);
    expect(conta.contains('garantirCanais'), isTrue);
    expect(conta.contains('aoTocarCaminho'), isTrue);
    final sql = File('supabase/push-registro-token-2026-12-24.sql')
        .readAsStringSync();
    expect(sql.contains('grant select on public.device_tokens'), isTrue);
    expect(sql.contains('device_tokens_select_dono'), isTrue);
    final deep = File('lib/deep_links.dart').readAsStringSync();
    expect(deep.contains("'boletim:\$boletimId'"), isTrue);
    final boletins =
        File('supabase/functions/push-boletins/index.ts').readAsStringSync();
    expect(boletins.contains('campaign_id'), isTrue);
    expect(boletins.contains('.eq("status", "falho")'), isTrue);
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle.contains('com.google.gms.google-services'), isTrue);
    expect(gradle.contains('google-services.json'), isTrue);
  });

  test('preparo push 2026-12-24 secret, canal, credencial e logs', () {
    final workflow =
        File('.github/workflows/build-apk.yml').readAsStringSync();
    // Dois nomes de secret, conteudo colado direto ou base64.
    expect(workflow.contains('secrets.GOOGLE_SERVICES_JSON'), isTrue);
    expect(workflow.contains('secrets.GOOGLE_SERVICES_JSON_BASE64'), isTrue);
    expect(workflow.contains('sem o pacote oficial'), isTrue);
    final gitignore = File('.gitignore').readAsStringSync();
    expect(gitignore.contains('android/app/google-services.json'), isTrue);
    expect(gitignore.contains('*service-account*.json'), isTrue);
    final fcm = File('supabase/functions/_shared/fcm.ts').readAsStringSync();
    expect(
        fcm.contains('FCM_ESTUDOS_SERVICE_ACCOUNT_JSON_BASE64'), isTrue);
    expect(fcm.contains('PRIVATE KEY'), isTrue);
    expect(fcm.contains('logPush'), isTrue);
    final boletins =
        File('supabase/functions/push-boletins/index.ts').readAsStringSync();
    expect(boletins.contains('boletins_estudos'), isTrue);
    expect(boletins.contains('noticias_estudos'), isTrue);
    expect(boletins.contains('credencial_fcm_recusada'), isTrue);
    final geral =
        File('supabase/functions/send-push/index.ts').readAsStringSync();
    expect(geral.contains('campaign_id: automacao'), isTrue);
    expect(geral.contains('credencial_fcm_recusada'), isTrue);
  });
}
