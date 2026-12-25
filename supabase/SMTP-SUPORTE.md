# SMTP real do Suporte, Estudos Jurídicos

Regra 526, ativada pela regra 531. Estado em 2026-12-23 a noite:
Resend gratuito ativo na VPS Estudos, dominio direitoprime.com.br
verificado na regiao Sao Paulo, chave so de envio restrita ao dominio
gravada direto no servidor sem passar pelo chat, SMTP
smtp.resend.com porta 587 usuario resend, remetente
suporte@direitoprime.com.br e nome Equipe Estudos Juridicos. Teste
para o proprio Wesley em 2026-12-23 as 21h15: chamado de teste numero
3, fila tipo recebido marcada enviado com 1 tentativa e erro vazio.
Chegada na caixa e remetente visto no Gmail conferem na caixa dele.
Nunca declarar e-mail enviado sem a fila marcando `enviado`. Captura
de chave so de envio confere por autenticacao SMTP, nunca por rota da
API que pede acesso total, que devolve 403 com a chave certa.

## Receber não é enviar

`suporte@direitoprime.com.br` e `contato@direitoprime.com.br` recebem
pelo Cloudflare Email Routing, que encaminha para o Gmail do Wesley.
Email Routing não envia. Enviar como `suporte@` precisa de um provedor
de envio. O DNS conferido em 2026-12-23 já tem MX da Cloudflare na raiz,
SPF único na raiz com `include:_spf.mx.cloudflare.net` e DKIM do
recebimento. Não apagar MX da raiz e não criar segundo SPF na raiz.

## Rota recomendada, gratuita

Resend, plano Free conferido na página oficial em 2026-12-23:
3.000 e-mails por mês, teto de 100 por dia, 3 domínios, sem cartão.
SMTP oficial em `smtp.resend.com`, porta 587 com STARTTLS ou 465 com
TLS, usuário `resend`, senha igual à chave de API da conta. Encaixa na
função atual sem trocar código, só mudam as variáveis do servidor.
Fontes: https://resend.com/pricing e https://resend.com/docs/send-with-smtp

Alternativas conferidas: Brevo Free, 300 e-mails por dia, também com
SMTP, mas a conta passa por aprovação de envio. Cloudflare Email
Sending só envia para qualquer pessoa no Workers Paid, mínimo de
US$ 5 por mês com 3.000 e-mails incluídos, e é só para e-mail
transacional, sem novidades. Para suporte e depois novidades do
`contato@`, o Resend gratuito cobre os dois no mesmo domínio.

## Passo a passo depois do ok do Wesley

1. Criar a conta gratuita no Resend com o e-mail do Wesley e adicionar
   o domínio `direitoprime.com.br` na região mais perto do Brasil que a
   conta oferecer.
2. O Resend mostra os registros de verificação. Criar no Cloudflare
   exatamente os que ele mostrar, sem mexer no MX da raiz:
   DKIM em `resend._domainkey`, e MX mais SPF no subdomínio `send`,
   que é o caminho de retorno. Como o SPF do Resend fica no subdomínio
   `send`, o SPF único da raiz continua como está e o recebimento do
   Email Routing não quebra.
3. DMARC: hoje não existe registro. Criar `_dmarc` começando leve,
   `v=DMARC1; p=none; rua=mailto:suporte@direitoprime.com.br`, só
   observando relatório por algumas semanas. Nunca `p=reject` no
   escuro. Subir para `quarantine` e depois `reject` só com relatório
   limpo.
4. Criar a chave de API do Resend e gravar direto no servidor, nunca
   no chat, no GitHub ou em arquivo do projeto. No arquivo de ambiente
   da VPS Estudos, com backup antes e permissão 600:
   `SMTP_HOST=smtp.resend.com`, `SMTP_PORT=587`, `SMTP_USER=resend`,
   `SMTP_PASS` com a chave, `SMTP_ADMIN_EMAIL=suporte@direitoprime.com.br`,
   `SMTP_SENDER_NAME=Equipe Estudos Jurídicos`. Chave com cifrão ou
   caractere especial vai entre aspas simples, lição do Asaas.
5. Recriar só o contêiner `estudos-functions` e conferir saudável,
   sem imprimir a chave.
6. Teste primeiro para o próprio Wesley, nunca para cliente novo antes
   do teste dele: abrir chamado de teste, conferir a fila marcando
   `enviado`, o e-mail chegando com remetente visível
   `suporte@direitoprime.com.br`, nome Equipe Estudos Jurídicos, e a
   resposta caindo de volta pelo Email Routing. Só então declarar
   funcionando.
7. Novidades do `contato@` usam o mesmo domínio verificado, mudando só
   o remetente visível quando essa frente for criada. Respeitar o teto
   gratuito de 100 por dia somando suporte e novidades.

## Trava contra duplicar e contra tentar para sempre

A fila já nasce com unicidade por mensagem e tipo nas RPC, a função
reivindica o item antes de enviar e manda chave de idempotência igual
ao id do item em toda tentativa. Erro permanente, DNS, login recusado,
destinatário recusado ou resposta 5xx, para na hora com motivo legível
gravado. Erro passageiro tenta até 5 vezes pelo cron de 5 em 5 minutos.

## Logo redondo no e-mail e foto ao lado do remetente

Ordem de Wesley em 2026-12-23: logo de bola redonda mesmo do icone
como foto da Equipe Estudos Juridicos. Feito e provado:

1. Logo oficial `assets/images/logo-redondo-icone.png`, 192 por 192,
   publicado no R2 `aplicativo-midias` em
   `https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/marca/logo-redondo-email.png`,
   conferido abrindo com resposta 200.
2. Topo de todo e-mail automatico do suporte, confirmacao de chamado,
   resposta da equipe e avisos ao admin: logo redondo de 64 por 64 com
   texto alternativo, nome Equipe Estudos Juridicos ao lado e
   suporte@direitoprime.com.br embaixo, tabela simples para celular e
   computador. Teste para Wesley em 2026-12-23 as 21h34, chamado de
   teste numero 3, fila recebido marcado enviado com 1 tentativa e
   erro vazio. Chegada e visual conferem na caixa dele.

Foto ao lado do remetente na lista da caixa de entrada e outra coisa,
chama BIMI. Exigencias conferidas na ajuda oficial do Google em
2026-12-23: DMARC em `p=quarantine` ou `p=reject` com `pct=100`, hoje
esta `p=none`, logo em SVG Tiny PS quadrado de no minimo 96 por 96 e
ate 32 KB hospedado em HTTPS, registro TXT em
`default._bimi.direitoprime.com.br` e, no Gmail, certificado de marca
pago VMC, para marca registrada, ou CMC, para logo em uso publico no
dominio ha pelo menos 12 meses. Sem certificado pago o Gmail nao
mostra a foto pelo BIMI, nao prometer. O logo atual e ilustracao
detalhada em imagem, nao vetor, entao o SVG Tiny PS fiel precisa de
versao vetorial simplificada da marca, decisao e custo separados.
Caminho gratuito deixado pronto: manter DMARC observando relatorio,
subir para quarantine so com relatorio limpo para nao quebrar entrega,
depois publicar o TXT
`v=BIMI1; l=https://direitoprime.com.br/bimi/logo.svg; a=https://direitoprime.com.br/bimi/certificado.pem`
quando houver SVG e certificado. Gravatar e frente separada do Gmail
manual e nao garante foto para quem recebe.
Fonte: https://support.google.com/a/answer/10911320
