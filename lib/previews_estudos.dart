// Ferramenta de desenvolvimento, sem entrada no aplicativo
// de proposito: so abre no Widget Previewer do PC.
// Widget Preview oficial do Flutter para o Estudos Juridicos.
//
// Abrir no PC com: flutter widget-preview start
// As previews sao isoladas, sem plugin nativo, sem dart:io e sem
// chamada de rede, como pede a documentacao do Widget Previewer.
import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

import 'motion_cenas_estudos.dart';

const _vermelho = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);

Widget _moldura(Widget filho) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: _fundo,
      colorScheme: const ColorScheme.dark(primary: _vermelho),
    ),
    home: Scaffold(
      body: SafeArea(
        child: Padding(padding: const EdgeInsets.all(16), child: filho),
      ),
    ),
  );
}

@Preview(name: 'Card GenUI Professor', group: 'Professor', size: Size(390, 260))
Widget previewCardGenUiProfessor() {
  return _moldura(
    Card(
      color: _card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome_outlined, color: _vermelho),
                SizedBox(width: 8),
                Text(
                  'Ideia central',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Separe regra, excecao e consequencia antes de responder a questao.',
              style: TextStyle(height: 1.35),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.psychology_outlined),
              label: const Text('Questao rapida'),
            ),
          ],
        ),
      ),
    ),
  );
}

@Preview(name: 'Botao Praticar', group: 'Praticar', size: Size(390, 150))
Widget previewBotaoPraticar() {
  return _moldura(
    Container(
      height: 82,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white24),
      ),
      child: const Row(
        children: [
          Icon(Icons.help_outline, color: _vermelho, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Questoes',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Treine com gabarito comentado',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right),
        ],
      ),
    ),
  );
}

@Preview(name: 'Capa Vade Mecum', group: 'Vade Mecum', size: Size(390, 240))
Widget previewCapaVadeMecum() {
  return _moldura(
    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7F1D1D), _vermelho],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.balance_outlined, color: Colors.white, size: 34),
          SizedBox(height: 12),
          Text(
            'Vade Mecum',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'Leis, artigos e busca rapida',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    ),
  );
}

@Preview(name: 'Card Audioaulas', group: 'Audioaulas', size: Size(390, 220))
Widget previewCardAudioaulas() {
  return _moldura(
    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white24),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'DIREITO PENAL',
            style: TextStyle(
              color: Color(0xFFFBBF24),
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Acao clara, sem poluicao visual',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          Text(
            'Cena grande do tema, nome da area na capa e fio dourado.',
            style: TextStyle(color: Colors.white70, height: 1.35),
          ),
        ],
      ),
    ),
  );
}

@Preview(name: 'Estado de erro', group: 'Estados', size: Size(390, 220))
Widget previewEstadoErro() {
  return _moldura(
    Card(
      color: _card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.error_outline, color: Color(0xFFFBBF24)),
                SizedBox(width: 8),
                Text(
                  'Nao foi possivel abrir agora',
                  style: TextStyle(fontWeight: FontWeight.w400),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Erro detalhado aparece aqui, com causa e caminho de correcao.',
              style: TextStyle(color: Colors.white70, height: 1.35),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    ),
  );
}

// Cenas decorativas do flutter_motion_studio 0.5.0, fatia
// decorativa de 2026-12-26. Preview isolado nao entra na
// abertura do aplicativo, e cada preview mostra um componente
// so, shader incluido, para conferir no PC sem pesar tela real.
Widget _cenaMotion(Widget filho) {
  return _moldura(
    ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(height: 240, width: double.infinity, child: filho),
    ),
  );
}

@Preview(name: 'Aurora Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewAuroraMotion() {
  return _cenaMotion(
    const AuroraMotion(
      filho: Center(
        child: Text('Estudos Jurídicos',
            style: TextStyle(color: Colors.white, fontSize: 22)),
      ),
    ),
  );
}

@Preview(name: 'Fundo Seda Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewFundoSedaMotion() {
  return _cenaMotion(const FundoSedaMotion());
}

@Preview(name: 'Amanhecer Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewAmanhecerMotion() {
  return _cenaMotion(const AmanhecerMotion());
}

@Preview(name: 'Genesis Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewGenesisMotion() {
  return _cenaMotion(
    const ColoredBox(
      color: Color(0xFF101418),
      child: GenesisMotion(particulas: 1200),
    ),
  );
}

@Preview(
    name: 'Figura Particulas Motion',
    group: 'Cenas Motion',
    size: Size(390, 300))
Widget previewFiguraParticulasMotion() {
  return _cenaMotion(
    const ColoredBox(
      color: Color(0xFF101418),
      child: FiguraParticulasMotion(
        figura: FiguraParticulasEstudos.texto('DIREITO'),
        quantidade: 1400,
        rotuloSemantico: 'Direito em particulas',
      ),
    ),
  );
}

@Preview(name: 'Tinta Agua Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewTintaAguaMotion() {
  return _cenaMotion(const TintaAguaMotion());
}

@Preview(
    name: 'Curvas Nivel Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewCurvasNivelMotion() {
  return _cenaMotion(const CurvasNivelMotion(mostrarPicos: false));
}

@Preview(name: 'Anel Texto Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewAnelTextoMotion() {
  return _cenaMotion(
    const ColoredBox(
      color: Color(0xFF101418),
      child: AnelTextoMotion(
        'ESTUDOS JURIDICOS ',
        estilo: TextStyle(color: Colors.white, fontSize: 30),
        filho: Icon(Icons.balance_outlined, color: _vermelho, size: 54),
      ),
    ),
  );
}

@Preview(
    name: 'Globo Plasma Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewGloboPlasmaMotion() {
  return _cenaMotion(
    const ColoredBox(color: Color(0xFF101418), child: GloboPlasmaMotion()),
  );
}

@Preview(
    name: 'Globo Pontos Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewGloboPontosMotion() {
  return _cenaMotion(
    const ColoredBox(
      color: Colors.white,
      child: GloboPontosMotion(pontos: 1400, rotuloSemantico: 'Globo'),
    ),
  );
}

@Preview(
    name: 'Caleidoscopio Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewCaleidoscopioMotion() {
  return _cenaMotion(
    const CaleidoscopioMotion(
      filho: ColoredBox(
        color: Color(0xFF7F1D1D),
        child: Center(
          child: Icon(Icons.balance_outlined, color: Colors.white, size: 64),
        ),
      ),
    ),
  );
}

@Preview(
    name: 'Carta Abrindo Motion', group: 'Cenas Motion', size: Size(390, 340))
Widget previewCartaAbrindoMotion() {
  return _moldura(
    const Center(
      child: CartaAbrindoMotion(
        aberta: true,
        filho: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Resumo do dia: artigo, ideia central e pegadinhas.',
            style: TextStyle(color: Color(0xFF402B12), height: 1.4),
          ),
        ),
      ),
    ),
  );
}

@Preview(name: 'Cena Clima Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewCenaClimaMotion() {
  return _cenaMotion(
    const CenaClimaMotion(clima: ClimaEstudos.chuva, noite: true),
  );
}

@Preview(
    name: 'Flor Respiracao Motion',
    group: 'Cenas Motion',
    size: Size(390, 340))
Widget previewFlorRespiracaoMotion() {
  return _moldura(const Center(child: FlorRespiracaoMotion(tamanho: 220)));
}

@Preview(
    name: 'Painel Letras Motion', group: 'Cenas Motion', size: Size(390, 220))
Widget previewPainelLetrasMotion() {
  return _moldura(
    const Center(child: PainelLetrasMotion(texto: 'OAB 2026')),
  );
}

@Preview(
    name: 'Harpa Cordas Motion', group: 'Cenas Motion', size: Size(390, 300))
Widget previewHarpaCordasMotion() {
  return _cenaMotion(
    const ColoredBox(color: Color(0xFF101418), child: HarpaCordasMotion()),
  );
}
