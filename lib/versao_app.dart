// Versao visivel do aplicativo, leve, separada de
// suporte_sobre.dart na leva deferred de 2026-12-23.
const versaoAppVacatio = '1.58';
const buildAppVacatio = String.fromEnvironment('BUILD_NUMERO');
const versaoComBuildVacatio =
    buildAppVacatio == '' ? versaoAppVacatio : '$versaoAppVacatio, build #$buildAppVacatio';
