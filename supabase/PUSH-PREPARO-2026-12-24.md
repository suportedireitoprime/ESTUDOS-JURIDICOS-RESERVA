# Push Estudos Jurídicos, preparo de 2026-12-24

Estado: código, servidor e banco preparados. Nenhum push de teste foi enviado e nenhuma build foi disparada nesta frente. Faltam 2 arquivos do Firebase, um para a build e um para o servidor. São arquivos diferentes e um não substitui o outro.

## Arquivo 1, google-services.json, vai para o GitHub

Serve para o aplicativo Android inicializar o Firebase e gerar o token do aparelho. Sem ele a build sai sem push e avisa no log.

1. Abrir o Firebase Console e entrar no projeto direito-prime.
2. Abrir Configurações do projeto, na engrenagem.
3. Na parte Seus apps, abrir o app Android com o pacote br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456. Se esse app Android não existir, criar com esse pacote exato, sem trocar letra nenhuma.
4. Baixar o google-services.json desse app.
5. Abrir o GitHub no repositório suportedireitoapp-commits/ESTUDOS-JURIDICOS.
6. Abrir Settings, Secrets and variables, Actions, New repository secret.
7. Nome do secret: GOOGLE_SERVICES_JSON
8. Valor: abrir o google-services.json baixado, copiar o conteúdo inteiro e colar direto no campo do secret. Não colar no chat.
9. Salvar com Add secret e avisar só o nome, GOOGLE_SERVICES_JSON criado.

Conferência automática na próxima build ordenada: o workflow aceita GOOGLE_SERVICES_JSON com o conteúdo colado e também GOOGLE_SERVICES_JSON_BASE64 em base64. Ele confere projeto e pacote oficial e para a build se o pacote estiver errado. O valor nunca sai no log.

## Arquivo 2, chave da conta de serviço, vai para o servidor

Serve para o servidor enviar pelo FCM. É a chave privada, nunca vai para o GitHub, para o aplicativo ou para o chat.

1. No mesmo projeto direito-prime do Firebase Console, abrir Configurações do projeto.
2. Abrir a aba Contas de serviço.
3. Clicar em Gerar nova chave privada e confirmar em Gerar chave.
4. O navegador baixa um arquivo JSON da conta de serviço. Não abrir, não copiar o conteúdo e não mandar no chat.
5. Entregar esse arquivo só pela captura segura que o Muse abrir, ou colocar direto no destino do servidor indicado pelo Muse na hora. O destino final é a variável FCM_ESTUDOS_SERVICE_ACCOUNT_JSON_BASE64 no arquivo /home/ubuntu/supabase-estudos/.env da VPS Estudos, permissão 600, com o arquivo inteiro em base64 em uma linha.
6. Depois que a variável entrar, recriar só o contêiner estudos-functions para ele ler o ambiente novo. Nenhum outro contêiner precisa reiniciar.
7. Conferência sem enviar nada: nome da variável presente no ambiente, função respondendo sem_credencial_fcm some do caminho e log de contagem aparece no estudos-functions. Push de teste só depois, só para Wesley, com somente_user_id, e só com ordem dele.

## O que já está pronto

1. Plugin com.google.gms.google-services versão 4.6.0 declarado e aplicado só quando android/app/google-services.json existir, para a build não quebrar antes do arquivo entrar. Pacote .teste sem cliente no arquivo não trava o debug.
2. firebase_core 5.3.0 e firebase_messaging 17.2.0 no pubspec, token por register e onRegistered, registro na abertura logada, na troca de conta, na troca de token e depois da permissão em contexto.
3. RPC registrar_device_token no estudos-db, user_id vindo do JWT, token de outra conta no mesmo aparelho passa para a conta atual. RLS ligado nas 4 tabelas do push e grants fechados para anon, conferidos no banco.
4. Canais criados na abertura sem pedir permissão: estudos_juridicos_push, boletins_estudos, noticias_estudos, suporte_estudos, lembrete_estudo e downloads_offline. Servidor manda boletim em boletins_estudos e notícia em noticias_estudos.
5. Funções push-boletins, send-push e push-track no servidor Estudos, trava de um envio por pessoa, falho pode tentar de novo, enviado e pendente nunca repetem, token morto invalidado, abertura registrada por pessoa.
6. Sem credencial, ou com credencial recusada, nenhuma função reivindica envio e nenhuma trava queima. Log de contagem sem token e sem identificar pessoa.
7. Vigia push-boletins-10min ativo no pg_cron do estudos-db, um chamador só.

## O que falta, na ordem

1. Wesley criar o secret GOOGLE_SERVICES_JSON no repositório novo, passo do Arquivo 1.
2. Wesley gerar a chave da conta de serviço e entregar pela captura segura, passo do Arquivo 2.
3. Muse gravar a credencial direto no .env da VPS, recriar só o estudos-functions e conferir nome da variável e log, sem valor no chat.
4. Build nova só com ordem de Wesley, com o secret já presente, para o token nascer no Galaxy dele.
5. Wesley abrir o aplicativo logado, permitir notificação e o token registrar na conta dele. Conferir contagem em device_tokens sem mostrar o token.
6. Teste de push só para Wesley, com somente_user_id, depois da ordem dele. Nada para todos em teste.

## Roteiro leigo conferido em 2026-12-24, só os 2 arquivos que faltam

Conferido neste documento: repositório suportedireitoapp-commits/ESTUDOS-JURIDICOS, secret GOOGLE_SERVICES_JSON, projeto Firebase direito-prime e destino do servidor FCM_ESTUDOS_SERVICE_ACCOUNT_JSON_BASE64 em /home/ubuntu/supabase-estudos/.env com permissão 600. Nenhum valor foi pedido no chat e nenhum teste foi enviado.

### Sua parte, Wesley, arquivo 1, vai para o GitHub

1. Abrir o Firebase Console, entrar no projeto direito-prime.
2. Clicar na engrenagem, Configurações do projeto.
3. Em Seus apps, abrir o app Android do pacote oficial. Se não existir, criar com o pacote exato do Arquivo 1 acima, sem trocar letra.
4. Baixar o google-services.json.
5. Abrir o GitHub, repositório suportedireitoapp-commits/ESTUDOS-JURIDICOS, Settings, Secrets and variables, Actions, New repository secret.
6. Nome: GOOGLE_SERVICES_JSON. Valor: conteúdo inteiro do arquivo baixado, colado só nesse campo. Nunca no chat.
7. Clicar em Add secret e avisar só isto: GOOGLE_SERVICES_JSON criado.

### Sua parte, Wesley, arquivo 2, vai para o servidor

1. No mesmo projeto direito-prime, Configurações do projeto, aba Contas de serviço.
2. Clicar em Gerar nova chave privada e confirmar em Gerar chave. Baixa um arquivo JSON.
3. Não abrir o arquivo, não copiar o conteúdo e não mandar no chat nem no GitHub.
4. Entregar só pela captura segura que o Muse abrir na hora, com destino direto no servidor. Avisar só isto: chave gerada.

### Parte do Muse depois que você avisar

1. Gravar a chave direto na variável FCM_ESTUDOS_SERVICE_ACCOUNT_JSON_BASE64 do .env da VPS Estudos, permissão 600, sem valor no chat, no relatório ou na memória.
2. Recriar só o contêiner estudos-functions e conferir nome da variável e log de contagem, sem enviar push.
3. Build nova só com sua ordem expressa, já com o secret presente.
4. Você instala no Galaxy, abre logado, permite notificação e o token registra na sua conta. Conferir só a contagem, sem mostrar token.
5. Push de teste só para você, com somente_user_id, e só com sua ordem. Nada para todos em teste.

### Decisão que falta

Nenhuma decisão nova de produto. Falta só você fazer os 2 arquivos acima quando quiser ligar o push, e depois ordenar a build e o teste só para você.
