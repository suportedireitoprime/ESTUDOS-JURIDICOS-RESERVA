// Capa da lei mini embutida na build, ordem de Wesley em
// 2026-12-23: as 51 capas lei-cover-*.webp em 800px,
// 1.821.582 bytes no total, moram em assets/capas-leis-mini
// e abrem na hora, sem rede e sem piscada. Os originais
// 1280px continuam no R2 aplicativo-midias em capas-leis/ e
// no disco em assets/capas-leis. O mapa id -> capa e o
// COVER_MAP de leiTheme.ts, com o mesmo fallback para a
// capa default.
import 'package:material_ui/material_ui.dart';

import 'conteudo_remoto.dart' show urlR2Conteudo;
import 'zoom_entrada_capa.dart';

/// COVER_MAP do real (leiTheme.ts), chaves em minusculas.
const mapaCapasLeiVacatio = <String, String>{
  'cp': 'cp',
  'codigo-penal': 'cp',
  'codigo_penal': 'cp',
  'cp_codigo_penal': 'cp',
  'cpc': 'cpc',
  'codigo-processo-civil': 'cpc',
  'codigo_processo_civil': 'cpc',
  'cpc_codigo_processo_civil': 'cpc',
  'cc': 'cc',
  'codigo-civil': 'cc',
  'codigo_civil': 'cc',
  'cc_codigo_civil': 'cc',
  'clt': 'clt',
  'consolidacao-leis-trabalho': 'clt',
  'clt_consolidacao_leis_trabalho': 'clt',
  'cdc': 'cdc',
  'codigo-defesa-consumidor': 'cdc',
  'codigo-consumidor': 'cdc',
  'cdc_codigo_defesa_consumidor': 'cdc',
  'ctn': 'ctn',
  'codigo-tributario-nacional': 'ctn',
  'codigo-tributario': 'ctn',
  'ctn_codigo_tributario_nacional': 'ctn',
  'ctb': 'ctb',
  'codigo-transito-brasileiro': 'ctb',
  'codigo-transito': 'ctb',
  'ctb_codigo_transito_brasileiro': 'ctb',
  'ce': 'ce',
  'codigo-eleitoral': 'ce',
  'ce_codigo_eleitoral': 'ce',
  'cpm': 'cpm',
  'codigo-penal-militar': 'cpm',
  'cpm_codigo_penal_militar': 'cpm',
  'cpp': 'cpp',
  'codigo-processo-penal': 'cpp',
  'cpp_codigo_processo_penal': 'cpp',
  'cppm': 'cppm',
  'codigo-processo-penal-militar': 'cppm',
  'cppm_codigo_processo_penal_militar': 'cppm',
  'cflor': 'cflor',
  'codigo-florestal': 'cflor',
  'cflor_codigo_florestal': 'cflor',
  'ccom': 'ccom',
  'codigo-comercial': 'ccom',
  'ccom_codigo_comercial': 'ccom',
  'cba': 'cba',
  'codigo-brasileiro-aeronautica': 'cba',
  'codigo-aeronautica': 'cba',
  'cba_codigo_brasileiro_aeronautica': 'cba',
  'cagua': 'cagua',
  'codigo-aguas': 'cagua',
  'cagua_codigo_aguas': 'cagua',
  'cmin': 'cmin',
  'codigo-minas': 'cmin',
  'codigo-mineracao': 'cmin',
  'cmin_codigo_minas': 'cmin',
  'ctel': 'ctel',
  'codigo-telecomunicacoes': 'ctel',
  'codigo-brasileiro-telecomunicacoes': 'ctel',
  'ctel_codigo_telecomunicacoes': 'ctel',
  'cf88': 'cf88',
  'cf': 'cf88',
  'constituicao': 'cf88',
  'constituicao-federal': 'cf88',
  'constituicao-1988': 'cf88',
  'cf_constituicao_federal': 'cf88',
  'cf1824': 'cf1824',
  'constituicao-1824': 'cf1824',
  'cf1891': 'cf1891',
  'constituicao-1891': 'cf1891',
  'cf1934': 'cf1934',
  'constituicao-1934': 'cf1934',
  'cf1937': 'cf1937',
  'constituicao-1937': 'cf1937',
  'cf1946': 'cf1946',
  'constituicao-1946': 'cf1946',
  'cf1967': 'cf1967',
  'constituicao-1967': 'cf1967',
  'cf1969': 'cf1969',
  'constituicao-1969': 'cf1969',
  'ec-01-69': 'cf1969',
  'eca': 'eca',
  'estatuto-eca': 'eca',
  'estatuto-crianca-adolescente': 'eca',
  'eca_estatuto_crianca_adolescente': 'eca',
  'ei': 'ei',
  'estatuto-idoso': 'ei',
  'estatuto-pessoa-idosa': 'ei',
  'ei_estatuto_idoso': 'ei',
  'epd': 'epd',
  'estatuto-pessoa-deficiencia': 'epd',
  'estatuto-pcd': 'epd',
  'epd_estatuto_pessoa_deficiencia': 'epd',
  'eir': 'eir',
  'estatuto-igualdade-racial': 'eir',
  'eir_estatuto_igualdade_racial': 'eir',
  'ec': 'ec',
  'estatuto-cidade': 'ec',
  'ec_estatuto_cidade': 'ec',
  'ed': 'ed',
  'estatuto-desarmamento': 'ed',
  'ed_estatuto_desarmamento': 'ed',
  'eoab': 'eoab',
  'estatuto-oab': 'eoab',
  'eoab_estatuto_oab': 'eoab',
  'ej': 'ej',
  'estatuto-juventude': 'ej',
  'ej_estatuto_juventude': 'ej',
  'em': 'em',
  'estatuto-militares': 'em',
  'em_estatuto_militares': 'em',
  'eme': 'eme',
  'estatuto-mpe': 'eme',
  'estatuto-microempresa': 'eme',
  'estatuto-micro-empresa': 'eme',
  'emet': 'emet',
  'estatuto-metropole': 'emet',
  'emet_estatuto_metropole': 'emet',
  'emig': 'emig',
  'estatuto-migrante': 'emig',
  'lei-migracao': 'emig',
  'emig_estatuto_migrante': 'emig',
  'emus': 'emus',
  'estatuto-museus': 'emus',
  'emus_estatuto_museus': 'emus',
  'epc': 'epc',
  'estatuto-cancer': 'epc',
  'estatuto-pessoa-cancer': 'epc',
  'epc_estatuto_cancer': 'epc',
  'eref': 'eref',
  'estatuto-refugiado': 'eref',
  'estatuto-refugiados': 'eref',
  'eref_estatuto_refugiado': 'eref',
  'et': 'et',
  'estatuto-torcedor': 'et',
  'et_estatuto_torcedor': 'et',
  'eterra': 'eterra',
  'estatuto-terra': 'eterra',
  'eterra_estatuto_terra': 'eterra',
  'eind': 'eind',
  'estatuto-indio': 'eind',
  'estatuto-indigena': 'eind',
  'eind_estatuto_indio': 'eind',
  'ced1995': 'ced1995',
  'codigo-etica-oab-1995': 'ced1995',
  'codigo-etica-1995': 'ced1995',
  'ced2015': 'ced2015',
  'ced': 'ced2015',
  'codigo-etica-oab-2015': 'ced2015',
  'codigo-etica-oab': 'ced2015',
  'codigo-etica': 'ced2015',
  'ces': 'ces',
  'codigo-etica-servidor': 'ces',
  'ces_codigo_etica_servidor': 'ces',
  'l8112': 'l8112',
  'lei-8112': 'l8112',
  'lei-servidor': 'l8112',
  'estatuto-servidor-uniao': 'l8112',
  'l8112_servidor_publico': 'l8112',
  'la': 'la',
  'lei-arbitragem': 'la',
  'la_arbitragem': 'la',
  'laa': 'laa',
  'lei-abuso-autoridade': 'laa',
  'laa_abuso_autoridade': 'laa',
  'lace': 'lace',
  'lei-anticorrupcao': 'lace',
  'lei-anticorrupcao-empresarial': 'lace',
  'lace_anticorrupcao': 'lace',
  'estatuto-policial': 'cp',
  'eggm': 'ed',
  'emot': 'default',
};

/// getLeiCover do real: mapa, depois sem prefixo lei-/codigo-/estatuto-,
/// senao capa default.
String chaveCapaLeiVacatio(String? id) {
  final chave = (id ?? '').toLowerCase().trim();
  if (chave.isEmpty) return 'default';
  final direta = mapaCapasLeiVacatio[chave];
  if (direta != null) return direta;
  final limpa = chave.replaceFirst(RegExp(r'^(lei|codigo|estatuto)-'), '');
  return mapaCapasLeiVacatio[limpa] ?? 'default';
}

/// Caminho interno da capa no bucket aplicativo-midias, a
/// mesma convencao do conteudo_remoto: assets/capas-leis/x
/// vira capas-leis/x no R2.
String caminhoCapaLeiVacatio(String? id) =>
    'capas-leis/lei-cover-${chaveCapaLeiVacatio(id)}.webp';

/// URL publica da capa da lei no R2 aplicativo-midias.
String urlCapaLeiVacatio(String? id) =>
    urlR2Conteudo(caminhoCapaLeiVacatio(id));

/// Reserva local essencial, capa default mini empacotada.
const assetCapaLeiDefault =
    'assets/capas-leis-mini/lei-cover-default.webp';

/// Capa mini embutida da lei, 800px, abre sem rede.
String assetCapaLeiMini(String? id) =>
    'assets/capas-leis-mini/lei-cover-${chaveCapaLeiVacatio(id)}.webp';

/// Capa da lei mini embutida na build, regra 486: abre no
/// mesmo quadro, sem baixar do R2 e sem reserva generica
/// piscando antes da capa certa. Entrada elegante igual as
/// capas de funcao pelo ZoomEntradaCapa unico, object-cover
/// object-top no celular e center no desktop. Sem
/// cacheWidth: o arquivo ja nasce em 800px e o precache dos
/// paineis aquece o mesmo provedor das capas principais.
class CapaLeiVacatio extends StatelessWidget {
  const CapaLeiVacatio({super.key, required this.leiId, this.desktop = false});
  final String leiId;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final alinhamento = desktop ? Alignment.center : Alignment.topCenter;
    return ZoomEntradaCapa(
      alinhamento: alinhamento,
      child: Image.asset(
        assetCapaLeiMini(leiId),
        key: Key('capa-lei-$leiId'),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        alignment: alinhamento,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => Image.asset(
          assetCapaLeiDefault,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          alignment: alinhamento,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
  }
}
