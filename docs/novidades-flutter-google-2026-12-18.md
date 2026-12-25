# Novidades Flutter e Google no Estudos Juridicos

Data da auditoria: 2026-12-18.
Flutter fixado: 3.50.3. Dart do lock: 3.14.3.
Regra de arquivo novo: usar material_ui, nunca material.dart nem cupertino.dart do SDK.

## Lista

1. Impeller Android: ligado pelo padrao do Flutter em Android API 29 ou maior, com fallback OpenGL quando Vulkan nao serve. Nao existe opt-out no projeto e os workflows nao usam --no-enable-impeller. Fluidez real so Mason confirma no Galaxy.
2. WebAssembly no Pages e site: build web com flutter build web --wasm --release. O Flutter gera Wasm para navegador compativel e JavaScript de reserva. Multithread so com cabecalhos proprios do servidor, sem cabecalho roda sem multithread.
3. GenUI no Professor: o pacote genui foi descontinuado. O substituto atual e A2UI com a2ui_core, a2ui_flutter e a2ui_agent. O Professor ganhou Cards do Professor com catalogo fechado Column, Row, Card, Text, Divider e Button. Sem Image, Video, AudioPlayer, TextField ou openUrl pelo modelo.
4. Firebase AI Logic: alternativa ao OmniRoute somente para os cards do Professor. Padrao desligado no Remote Config em funcao_firebase_ai_professor. Modelo vem de firebase_ai_modelo_professor, limite local vem de firebase_ai_limite_dia_professor. A tela avisa quota e pede confirmacao antes de chamar. Sem google-services.json, GoogleService-Info.plist, App Check e modelo vigente, nao declara conectado.
5. Dart Cloud Functions: avaliado e nao migrado agora. Ainda experimental, exige Firebase CLI recente, experimento dartfunctions, plano Blaze para deploy e tem limitacao de onCall pelo cliente e de exibicao no console Firebase. O backend principal continua Supabase Estudos na VPS. Scaffold isolado so com aprovacao de projeto Firebase, Blaze e custo.
6. Multi-janela desktop: a API nativa de windowing estava experimental e restrita ao canal main. O projeto nao tem windows, macos ou linux, o desktop atual e Flutter Web. A rota estavel aplicada abre segunda janela ou aba do navegador com rota propria em Ferramentas desktop e no Professor desktop. Rotas fechadas: Professor, Questoes, Flashcards, Vade Mecum, Biblioteca, Videoaulas, Resumos e Mapas Mentais.
7. Widget Preview: previews isoladas em lib/previews_estudos.dart. Abrir com flutter widget-preview start. Sem plugin nativo, sem dart:io e sem rede nas previews.
8. Agentic Hot Reload: fluxo do PC continua preview leve com vigia. Salvar lib dispara hot reload quando a mudanca permite. Mudanca em main, inicializador global, asset ou pubspec pede hot restart ou relancar pelo bat. Nao fechar a janela preta do preview, minimizar. Setinha da barrinha recarrega a pagina inteira e pode dar tela branca.
9. Hybrid Composition e HCPP: AndroidManifest com io.flutter.embedding.android.EnableHcpp true. HCPP e experimental, pede Android API 34 ou maior, Vulkan e Impeller. Fora disso o Flutter volta sozinho para a estrategia anterior. Beneficia platform view como Maps e YouTube. PDF com pdfrx nao deve ser prometido como platform view igual.
10. Swift Package Manager no iOS: pubspec com flutter config enable-swift-package-manager true e projeto iOS ja com FlutterGeneratedPluginSwiftPackage. Prova de build iOS exige Mac ou CI Apple.

## Ativacao Firebase AI, quando Mason mandar ligar

1. Criar ou escolher projeto Firebase do Estudos Juridicos.
2. Registrar Android com o applicationId atual e iOS com o bundle atual.
3. Colocar google-services.json em android/app e GoogleService-Info.plist em ios/Runner, sem segredo no chat.
4. Ativar Firebase AI Logic e a API do provedor escolhido no console.
5. Configurar App Check: Play Integrity no Android, DeviceCheck ou App Attest no iOS e reCAPTCHA na web.
6. No Remote Config, definir firebase_ai_modelo_professor com modelo vigente, firebase_ai_limite_dia_professor com limite pequeno e so depois funcao_firebase_ai_professor true.
7. Testar uma chamada com confirmacao, conferir quota e custo no console e so entao ampliar.

## Fontes oficiais consultadas

- Flutter Impeller: https://docs.flutter.dev/perf/impeller
- Flutter WebAssembly: https://docs.flutter.dev/platform-integration/web/wasm
- Flutter GenUI: https://docs.flutter.dev/ai/genui/get-started
- A2UI Flutter: https://pub.dev/packages/a2ui_flutter
- Firebase AI Logic: https://firebase.google.com/docs/ai-logic/get-started
- Dart Cloud Functions: https://firebase.google.com/docs/functions/start-dart
- Widget Previewer: https://docs.flutter.dev/tools/widget-previewer
- Hot Reload: https://docs.flutter.dev/tools/hot-reload
- Platform Views e HCPP: https://docs.flutter.dev/platform-integration/android/platform-views
- Swift Package Manager: https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers
