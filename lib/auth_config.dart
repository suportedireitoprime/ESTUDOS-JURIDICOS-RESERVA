// Estudos Juridicos usa somente o Supabase novo da VPS.
// A chave publica nova entra pela build e pelo preview, sem segredo aqui.
// O Client ID abaixo e o OAuth Web publico do cliente Google separado
// do Estudos, o mesmo configurado no provedor Google do Supabase novo.
// Ele e a audiencia do idToken nativo: se divergir do cliente do
// Supabase, o seletor abre, a pessoa escolhe a conta e o Supabase
// recusa o token por audiencia diferente. Nenhum segredo aqui.
const supabaseUrlVacatio = 'https://api-estudos.direitoprime.com.br';
const supabaseAnonKeyVacatio = String.fromEnvironment('SUPABASE_ANON_KEY');
const googleWebClientIdVacatio =
    '1099228641135-ercuuds9lvrgel1ilgne82fssucltacv.apps.googleusercontent.com';

// Retorno do OAuth pelo navegador, iOS e reserva do Android. Precisa estar
// liberado no Supabase em Authentication, URL Configuration, Redirect URLs.
const authRedirectVacatio = 'br.com.vacatio.flutter://auth-callback';

/// Estudos Teste, pacote .teste do debug no Galaxy, tem retorno
/// proprio. Sem isso o navegador devolve o login para o aplicativo
/// oficial, que registra o mesmo esquema, e a sessao nao chega no
/// teste. Os dois retornos precisam estar liberados no Supabase em
/// Authentication, URL Configuration, Redirect URLs.
const authRedirectTesteVacatio =
    'br.com.vacatio.flutter.teste://auth-callback';

String authRedirectParaPacoteVacatio(String packageName) =>
    packageName.endsWith('.teste')
        ? authRedirectTesteVacatio
        : authRedirectVacatio;

/// Sem a chave publica na build o login nao pode ser tentado. Quem
/// chama deve avisar, nunca liberar area logada por falta de chave.
const supabaseConfiguradoVacatio = supabaseAnonKeyVacatio != '';

/// Alias sem nome da fundacao, regra 597 teto so cai.
String get chaveAnonEstudos => supabaseAnonKeyVacatio;
