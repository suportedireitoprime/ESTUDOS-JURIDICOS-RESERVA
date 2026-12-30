import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'tema_estudos.dart'
    show
        AlternanciaDesempenhoEstudos,
        LinhaDesempenhoEstudos,
        ModoDesempenhoEstudos,
        leadingBotaoVoltarEstudos,
        larguraLeadingBotaoVoltarEstudos;

import 'estudos_dados.dart' show SessaoEstudoVacatio;

const _principalDesempenho = Color(0xFFE61942);
const _cardDesempenho = Color(0xFF2E3036);
const _mutedDesempenho = Color(0xFF9E9E9E);
const _bordaDesempenho = Color(0x1FFFFFFF);

class EixoDesempenhoInicio {
  const EixoDesempenhoInicio(this.rotulo, this.valor, this.detalhe);
  final String rotulo;
  final double valor;
  final String detalhe;
}

DateTime _diaDesempenho(DateTime d) => DateTime(d.year, d.month, d.day);

List<EixoDesempenhoInicio> eixosDesempenhoInicio({
  required List<SessaoEstudoVacatio> sessoes,
  required DateTime agora,
  required int atividadesHoje,
  required int metaDiaria,
  required int sequencia,
}) {
  int totalModo(String modo) => sessoes
      .where((s) => s.mode == modo)
      .fold(0, (soma, s) => soma + math.max(0, s.total));
  int acertosModo(String modo) => sessoes
      .where((s) => s.mode == modo)
      .fold(0, (soma, s) => soma + math.max(0, s.correct));
  double desempenhoModo(String modo) {
    final total = totalModo(modo);
    if (total == 0) return 0;
    final precisao = acertosModo(modo) / total;
    final volume = math.min(1.0, total / 100);
    return ((precisao * .7 + volume * .3) * 100).clamp(0, 100);
  }

  final total = sessoes.fold(0, (soma, s) => soma + math.max(0, s.total));
  final acertos =
      sessoes.fold(0, (soma, s) => soma + math.max(0, s.correct));
  final leis = sessoes.map((s) => s.tabelaNome).where((t) => t.isNotEmpty).toSet();
  final diasSemana = sessoes
      .where((s) => !_diaDesempenho(s.createdAt)
          .isBefore(_diaDesempenho(agora).subtract(
              Duration(days: agora.weekday - 1))))
      .map((s) => _diaDesempenho(s.createdAt))
      .toSet()
      .length;
  return [
    EixoDesempenhoInicio('Questões', desempenhoModo('questoes'),
        '${totalModo('questoes')} respondidas'),
    EixoDesempenhoInicio('Flashcards', desempenhoModo('flashcards'),
        '${totalModo('flashcards')} revisados'),
    EixoDesempenhoInicio('Lições', desempenhoModo('licoes'),
        '${totalModo('licoes')} lições abertas'),
    EixoDesempenhoInicio(
        'Leis', math.min(100, leis.length * 12.5), '${leis.length} leis estudadas'),
    EixoDesempenhoInicio('Precisão',
        total == 0 ? 0 : acertos / total * 100, '$acertos de $total acertos'),
    EixoDesempenhoInicio('Constância',
        math.min(100, math.max(sequencia * 12.5, diasSemana / 7 * 100)),
        '$sequencia dias de sequência'),
    EixoDesempenhoInicio(
        'Meta',
        metaDiaria == 0
            ? 0
            : math.min(100, atividadesHoje / metaDiaria * 100),
        '$atividadesHoje de $metaDiaria hoje'),
  ];
}

class CardDesempenhoInicio extends StatelessWidget {
  const CardDesempenhoInicio({
    super.key,
    required this.sessoes,
    required this.agora,
    required this.atividadesHoje,
    required this.metaDiaria,
    required this.sequencia,
    required this.carregando,
  });

  final List<SessaoEstudoVacatio> sessoes;
  final DateTime agora;
  final int atividadesHoje;
  final int metaDiaria;
  final int sequencia;
  final bool carregando;

  @override
  Widget build(BuildContext context) {
    final eixos = eixosDesempenhoInicio(
      sessoes: sessoes,
      agora: agora,
      atividadesHoje: atividadesHoje,
      metaDiaria: metaDiaria,
      sequencia: sequencia,
    );
    final pontos = eixos.isEmpty
        ? 0
        : (eixos.fold<double>(0, (s, e) => s + e.valor) / eixos.length)
            .round();
    final fracaoMeta =
        metaDiaria == 0 ? 0.0 : (atividadesHoje / metaDiaria).clamp(0.0, 1.0);
    return Container(
      key: const Key('inicio-desempenho'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _cardDesempenho,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _bordaDesempenho),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        // Radar minimalista, bem menor, ancorado a esquerda.
        SizedBox(
          key: const Key('inicio-desempenho-radar'),
          width: 132,
          height: 126,
          child: GraficoRadarDesempenho(eixos: eixos),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(
                child: Text('Seu desempenho',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w400)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: _principalDesempenho.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: _principalDesempenho.withValues(alpha: .35)),
                ),
                child: Text('$pontos pts',
                    style: TextStyle(
                        color: Color(0xFFFF8FA8),
                        fontSize: 12,
                        fontWeight: FontWeight.w400)),
              ),
            ]),
            const SizedBox(height: 4),
            Text(
              carregando
                  ? 'Carregando seu progresso real...'
                  : sessoes.isEmpty
                      ? 'Questões e flashcards alimentam o gráfico.'
                      : 'Onde você está mais forte hoje.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: _mutedDesempenho, fontSize: 12, height: 1.3),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(
                child: Text('Meta do dia',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w400)),
              ),
              Flexible(
                child: Text('$atividadesHoje de $metaDiaria atividades',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        color: _mutedDesempenho, fontSize: 11.5)),
              ),
            ]),
            const SizedBox(height: 7),
            LinearProgressIndicator(
                value: fracaoMeta,
                minHeight: 7,
                backgroundColor: Colors.white.withValues(alpha: .08),
                valueColor:
                    const AlwaysStoppedAnimation(_principalDesempenho),
                    borderRadius: BorderRadius.circular(999),
                  ),
            const SizedBox(height: 12),
            // Pontuacao por funcao, direto no card minimalista.
            Row(
              key: const Key('inicio-desempenho-funcoes'),
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 7),
                  Expanded(child: _miniFuncao(eixos[i])),
                ],
              ],
            ),
            const SizedBox(height: 11),
            OutlinedButton.icon(
              key: const Key('inicio-ver-desempenho'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => TelaDesempenhoInicio(
                  sessoes: sessoes,
                  agora: agora,
                  atividadesHoje: atividadesHoje,
                  metaDiaria: metaDiaria,
                  sequencia: sequencia,
                ),
              )),
              icon: const Icon(Icons.insights_outlined, size: 17),
              label: const Text('Ver desempenho',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              style: OutlinedButton.styleFrom(
                // Sem isto o tema impoe largura infinita ao botao.
                minimumSize: const Size(0, 44),
                foregroundColor: Colors.white,
                side: BorderSide(
                    color: _principalDesempenho.withValues(alpha: .65)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _miniFuncao(EixoDesempenhoInicio eixo) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .05),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _bordaDesempenho),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(eixo.rotulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: _mutedDesempenho,
                  fontSize: 10,
                  fontWeight: FontWeight.w400)),
          const SizedBox(height: 3),
          Text('${eixo.valor.round()} pts',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400)),
          const SizedBox(height: 6),
          LinearProgressIndicator(
              value: (eixo.valor / 100).clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: Colors.white.withValues(alpha: .08),
              valueColor: const AlwaysStoppedAnimation(_principalDesempenho),
              borderRadius: BorderRadius.circular(999),
            ),
        ]),
      );
}

class GraficoRadarDesempenho extends StatelessWidget {
  const GraficoRadarDesempenho({super.key, required this.eixos});
  final List<EixoDesempenhoInicio> eixos;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _RadarPainter(eixos),
        child: const SizedBox.expand(),
      );
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter(this.eixos);
  final List<EixoDesempenhoInicio> eixos;

  Offset _ponto(Offset centro, double raio, int i, double fracao) {
    final angulo = -math.pi / 2 + i * math.pi * 2 / eixos.length;
    return centro +
        Offset(math.cos(angulo), math.sin(angulo)) * raio * fracao;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (eixos.length < 3) return;
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = math.min(size.width, size.height) / 2 - (size.width < 170 ? 27 : 34);
    final grade = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: .13);
    for (final fracao in [.25, .5, .75, 1.0]) {
      final caminho = Path();
      for (var i = 0; i < eixos.length; i++) {
        final p = _ponto(centro, raio, i, fracao);
        i == 0 ? caminho.moveTo(p.dx, p.dy) : caminho.lineTo(p.dx, p.dy);
      }
      caminho.close();
      canvas.drawPath(caminho, grade);
    }
    for (var i = 0; i < eixos.length; i++) {
      canvas.drawLine(centro, _ponto(centro, raio, i, 1), grade);
    }
    final area = Path();
    for (var i = 0; i < eixos.length; i++) {
      final p = _ponto(
          centro, raio, i, (eixos[i].valor / 100).clamp(0.03, 1.0));
      i == 0 ? area.moveTo(p.dx, p.dy) : area.lineTo(p.dx, p.dy);
    }
    area.close();
    canvas.drawPath(
        area,
        Paint()
          ..color = _principalDesempenho.withValues(alpha: .34)
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        area,
        Paint()
          ..color = const Color(0xFFFF5C7A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < eixos.length; i++) {
      final p = _ponto(
          centro, raio, i, (eixos[i].valor / 100).clamp(0.03, 1.0));
      canvas.drawCircle(p, 4, Paint()..color = const Color(0xFFFBBF24));
      canvas.drawCircle(
          p,
          4,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
      final rotulo = TextPainter(
        text: TextSpan(
          text: eixos[i].rotulo,
          style: TextStyle(
              color: Colors.white, fontSize: size.width < 170 ? 8.5 : 10.5, fontWeight: FontWeight.w400),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final destino = _ponto(centro, raio + (size.width < 170 ? 14 : 19), i, 1);
      rotulo.paint(
          canvas,
          Offset(destino.dx - rotulo.width / 2,
              destino.dy - rotulo.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.eixos != eixos;
}

class TelaDesempenhoInicio extends StatefulWidget {
  const TelaDesempenhoInicio({
    super.key,
    required this.sessoes,
    required this.agora,
    required this.atividadesHoje,
    required this.metaDiaria,
    required this.sequencia,
  });

  final List<SessaoEstudoVacatio> sessoes;
  final DateTime agora;
  final int atividadesHoje;
  final int metaDiaria;
  final int sequencia;

  @override
  State<TelaDesempenhoInicio> createState() => _TelaDesempenhoInicioState();
}

class _TelaDesempenhoInicioState extends State<TelaDesempenhoInicio> {
  // Regra 638: lista primeiro, graficos a direita na alternancia.
  ModoDesempenhoEstudos _modo = ModoDesempenhoEstudos.lista;

  List<SessaoEstudoVacatio> get sessoes => widget.sessoes;
  DateTime get agora => widget.agora;
  int get atividadesHoje => widget.atividadesHoje;
  int get metaDiaria => widget.metaDiaria;
  int get sequencia => widget.sequencia;

  // Agregados memoizados por identidade das sessoes: _total e
  // _acertos eram chamados 10 vezes por quadro, cada um
  // varrendo todas as sessoes.
  List<SessaoEstudoVacatio>? _agregadosFonte;
  final _totaisMemo = <String, int>{};
  final _acertosMemo = <String, int>{};

  void _garantirAgregados() {
    if (identical(_agregadosFonte, sessoes)) return;
    _agregadosFonte = sessoes;
    _totaisMemo.clear();
    _acertosMemo.clear();
    for (final sessao in sessoes) {
      _totaisMemo[sessao.mode] =
          (_totaisMemo[sessao.mode] ?? 0) + math.max(0, sessao.total);
      _acertosMemo[sessao.mode] =
          (_acertosMemo[sessao.mode] ?? 0) + math.max(0, sessao.correct);
    }
  }

  int _total(String modo) {
    _garantirAgregados();
    return _totaisMemo[modo] ?? 0;
  }

  int _acertos(String modo) {
    _garantirAgregados();
    return _acertosMemo[modo] ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final eixos = eixosDesempenhoInicio(
      sessoes: sessoes,
      agora: agora,
      atividadesHoje: atividadesHoje,
      metaDiaria: metaDiaria,
      sequencia: sequencia,
    );
    final total = sessoes.fold(0, (s, x) => s + math.max(0, x.total));
    final acertos = sessoes.fold(0, (s, x) => s + math.max(0, x.correct));
    final segunda = _diaDesempenho(agora)
        .subtract(Duration(days: agora.weekday - 1));
    // Uma passagem so, nao 7 varreduras por quadro.
    final semana = List<int>.filled(7, 0);
    for (final sessao in sessoes) {
      final dia = _diaDesempenho(sessao.createdAt).difference(segunda).inDays;
      if (dia >= 0 && dia < 7) {
        semana[dia] += math.max(1, sessao.total);
      }
    }
    const rotulosSemana = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
    final maxSemana = math.max(1, semana.reduce(math.max));
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: const Color(0xFF181819),
        foregroundColor: Colors.white,
        title: const Text('Seu desempenho',
            style: TextStyle(fontWeight: FontWeight.w400)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          AlternanciaDesempenhoEstudos(
            modo: _modo,
            onChanged: (m) => setState(() => _modo = m),
          ),
          const SizedBox(height: 16),
          if (_modo == ModoDesempenhoEstudos.lista) ...[
            for (final eixo in eixos)
              LinhaDesempenhoEstudos(
                icone: _iconeEixo(eixo.rotulo),
                cor: _principalDesempenho,
                titulo: eixo.rotulo,
                detalhe: eixo.detalhe,
                valor: '${eixo.valor.round()} pts',
                fracao: eixo.valor / 100,
              ),
            LinhaDesempenhoEstudos(
              icone: Icons.calendar_month_outlined,
              cor: _principalDesempenho,
              titulo: 'Sua semana',
              detalhe:
                  '$sequencia dias de sequência · Meta de hoje $atividadesHoje de $metaDiaria',
              valor: '${semana.fold(0, (a, b) => a + b)}',
              fracao: metaDiaria == 0
                  ? 0
                  : atividadesHoje / metaDiaria,
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Biblioteca, Audioaulas e Professor ainda não gravam tempo nem acessos nas sessões de estudo. Quando esse registro existir, eles entram aqui sem número inventado.',
                style: TextStyle(
                    color: _mutedDesempenho, fontSize: 13, height: 1.4),
              ),
            ),
          ] else ...[
          _bloco('Radar de desempenho', [
            SizedBox(
                height: 300, child: GraficoRadarDesempenho(eixos: eixos)),
            for (final eixo in eixos)
              _linhaBarra(eixo.rotulo, eixo.valor / 100,
                  '${eixo.valor.round()} pts · ${eixo.detalhe}'),
          ]),
          _bloco('Sua semana', [
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('${semana[i]}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400)),
                          const SizedBox(height: 6),
                          Container(
                            width: 24,
                            height: 18 + 82 * semana[i] / maxSemana,
                            decoration: BoxDecoration(
                              color: i == agora.weekday - 1
                                  ? _principalDesempenho
                                  : Colors.white.withValues(alpha: .22),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(rotulosSemana[i],
                              style: const TextStyle(
                                  color: _mutedDesempenho,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w400)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
                '$sequencia dias de sequência · Meta de hoje $atividadesHoje de $metaDiaria',
                style: const TextStyle(color: _mutedDesempenho)),
          ]),
          _bloco('Questões e flashcards', [
            _linhaBarra(
                'Questões',
                _total('questoes') == 0
                    ? 0
                    : _acertos('questoes') / _total('questoes'),
                '${_acertos('questoes')} de ${_total('questoes')} acertos'),
            _linhaBarra(
                'Flashcards',
                _total('flashcards') == 0
                    ? 0
                    : _acertos('flashcards') / _total('flashcards'),
                '${_acertos('flashcards')} de ${_total('flashcards')} acertos'),
            _linhaBarra('Precisão geral',
                total == 0 ? 0 : acertos / total, '$acertos de $total acertos'),
          ]),
          _bloco('Funções e pontuação', [
            for (final eixo in eixos)
              _linhaBarra(eixo.rotulo, eixo.valor / 100,
                  '${eixo.valor.round()} pts · ${eixo.detalhe}'),
            _linhaBarra('Questões no total',
                _total('questoes') / math.max(1, total),
                '${_total('questoes')} atividades'),
            _linhaBarra(
                'Flashcards no total',
                _total('flashcards') / math.max(1, total),
                '${_total('flashcards')} atividades'),
            const Text(
              'Biblioteca, Audioaulas e Professor ainda não gravam tempo nem acessos nas sessões de estudo. Quando esse registro existir, eles entram aqui sem número inventado.',
              style: TextStyle(
                  color: _mutedDesempenho, fontSize: 13, height: 1.4),
            ),
          ]),
          _bloco('Tempo de estudo', const [
            Text(
              'Ainda não há duração gravada nas sessões. O gráfico de tempo entra quando o aplicativo passar a registrar minutos reais.',
              style: TextStyle(
                  color: _mutedDesempenho, fontSize: 13, height: 1.4),
            ),
          ]),
          ],
        ],
      ),
    );
  }

  IconData _iconeEixo(String rotulo) => switch (rotulo) {
        'Questões' => Icons.quiz_outlined,
        'Flashcards' => Icons.style_outlined,
        'Lições' => Icons.school_outlined,
        'Leis' => Icons.menu_book_outlined,
        'Precisão' => Icons.gps_fixed,
        'Constância' => Icons.local_fire_department_outlined,
        _ => Icons.flag_outlined,
      };

  Widget _bloco(String titulo, List<Widget> filhos) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _cardDesempenho,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _bordaDesempenho),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          ...filhos,
        ]),
      );

  Widget _linhaBarra(String rotulo, double fracao, String detalhe) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(rotulo,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w400))),
            // Detalhe encolhe com reticencias: sem Flexible a
            // linha estourava a direita em tela estreita.
            Flexible(
              child: Text(detalhe,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: _mutedDesempenho, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 7),
          LinearProgressIndicator(
              value: fracao.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: .08),
              valueColor: const AlwaysStoppedAnimation(_principalDesempenho),
              borderRadius: BorderRadius.circular(999),
            ),
        ]),
      );
}
