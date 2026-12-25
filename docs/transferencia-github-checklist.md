# Transferência do repositório Estudos Jurídicos para WN7CORP

Atualizado em 2026-12-18 depois do aceite da transferência.

## Estado conferido
1. Repositório principal: WN7CORP/estudos-juridicos-flutter, privado, branch main.
2. Commit local mais recente antes desta build: 135ebf0, versão 1.42, build 131.
3. Origin do clone atualizado para WN7CORP. A pasta do PC é a pasta de trabalho do preview e não expôs um arquivo .git/config legível para troca de origin.
4. Variável BUILD_NUMERO conferida no repositório com valor 131. Arquivo BUILD_NUMERO alinhado para 131 no PC e no clone.
5. Workflows Android e web ativos no repositório transferido.

## Segredos conferidos por nome, sem valores
Presentes no repositório transferido:
1. ANDROID_KEYSTORE_BASE64
2. ANDROID_KEYSTORE_PASSWORD
3. ANDROID_KEY_ALIAS
4. ANDROID_KEY_PASSWORD
5. APPLE_APP_STORE_CONNECT_KEY_ID
6. APPLE_APP_STORE_CONNECT_KEY_P8_BASE64
7. GOOGLE_SERVICES_JSON
8. SUPABASE_ANON_KEY

Ausentes e ainda necessários para função completa:
1. GOOGLE_MAPS_API_KEY, sem ele a build compila com chave vazia e Lugares pode não funcionar.
2. CLOUDFLARE_API_TOKEN, sem ele a prévia Cloudflare do workflow web é pulada.
3. CLOUDFLARE_ACCOUNT_ID, sem ele a prévia Cloudflare do workflow web é pulada.

Nenhum valor de segredo foi colocado neste arquivo, no chat ou no commit.

## Pages e Worker
1. O repositório Pages continua em suportedireitoprime/estudos-juridicos-flutter-pages, público, branch main, Pages com status built.
2. O workflow web gera artefato e, quando os segredos Cloudflare existirem, publica a prévia vacatio-flutter-previa.
3. O workflow web atual não publica sozinho no repositório Pages. Depois da build web verde, o artefato precisa ser publicado no Pages e o domínio direitoprime.com.br conferido pelo Worker principal.
4. Não apagar repositório antigo, Pages ou Worker antes de APK, AAB e site novos conferidos.

## Build 131
1. Subir o local atualizado para o GitHub antes de disparar.
2. Disparar Android e web no mesmo número 131.
3. Acompanhar até verde. Se der erro, numerar como build 131 erro 1, erro 2 e seguintes, corrigir a causa e redisparar.
4. Baixar e conferir APK por arquitetura, AAB, artefato web, Pages e domínio.
5. Mason confere instalação, login e fluidez no Galaxy.
