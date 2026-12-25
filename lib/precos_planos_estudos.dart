/// Fonte unica dos precos publicos do Estudos Juridicos.
///
/// Conferido em 2026-12-23 contra a tabela ativa `asaas_planos`
/// do backend Estudos: mensal 29,90, anual 99,90 e vitalicio
/// 149,90. Landing, planos do aplicativo, checkout e documentos
/// legais leem daqui para nunca divergirem entre si. Ordem de
/// Wesley em 2026-12-23, regra 495: Apple e Android tem os
/// mesmos tres precos, sem preco de loja divergente em tela.
const precoMensalEstudos = 29.90;
const precoAnualEstudos = 99.90;
const precoVitalicioEstudos = 149.90;

const precoMensalTextoEstudos = r'R$ 29,90';
const precoAnualTextoEstudos = r'R$ 99,90';
const precoVitalicioTextoEstudos = r'R$ 149,90';
const precoAnualEquivalenteMesTextoEstudos = r'R$ 8,33';

const valoresPlanosEstudos = <String, double>{
  'mensal': precoMensalEstudos,
  'anual': precoAnualEstudos,
  'vitalicio': precoVitalicioEstudos,
};
