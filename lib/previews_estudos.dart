// Widget Preview oficial do Flutter para o Estudos Juridicos.
//
// Abrir no PC com: flutter widget-preview start
// As previews sao isoladas, sem plugin nativo, sem dart:io e sem
// chamada de rede, como pede a documentacao do Widget Previewer.
import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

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
