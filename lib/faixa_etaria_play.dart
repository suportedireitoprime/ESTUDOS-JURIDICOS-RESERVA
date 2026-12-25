import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

// Play Age Signals, ordem de Mason em 2026-12-21. Documentacao oficial
// Android Developers, biblioteca com.google.android.play:age-signals:0.0.6.
// A faixa so adapta a experiencia por idade. Nao vender, nao compartilhar
// e nao guardar idade alem da sessao.
enum StatusFaixaEtaria { compartilhada, naoCompartilhada, verificacaoExigida, indisponivel }

class FaixaEtariaPlay {
  const FaixaEtariaPlay({required this.status, this.minima, this.maxima, this.obrigatorio = false});
  final StatusFaixaEtaria status;
  final int? minima;
  final int? maxima;
  final bool obrigatorio;
  bool get menorDeIdade => maxima != null && maxima! < 18;
  String get rotulo {
    if (status == StatusFaixaEtaria.verificacaoExigida) return 'Verificação de idade pendente na Play Store';
    if (status != StatusFaixaEtaria.compartilhada || minima == null) return 'Faixa etária não compartilhada';
    return maxima == null ? 'Faixa etária: $minima anos ou mais' : 'Faixa etária: $minima a $maxima anos';
  }
  String get orientacao {
    if (status == StatusFaixaEtaria.verificacaoExigida) {
      return 'Abra a Play Store e resolva a verificação de idade para liberar a experiência completa.';
    }
    if (menorDeIdade) return 'Experiência adaptada para a sua faixa etária, com conteúdo de estudo seguro.';
    return 'Usamos só a faixa, nunca sua data de nascimento, para adaptar a experiência.';
  }
}

abstract class FaixaEtariaGateway {
  Future<FaixaEtariaPlay> consultar();
}

class CanalFaixaEtariaPlay implements FaixaEtariaGateway {
  const CanalFaixaEtariaPlay([this.canal = const MethodChannel('estudos/age_signals')]);
  final MethodChannel canal;
  @override
  Future<FaixaEtariaPlay> consultar() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const FaixaEtariaPlay(status: StatusFaixaEtaria.indisponivel);
    }
    try {
      final r = await canal.invokeMapMethod<String, Object?>('consultar');
      final status = switch (r?['status']) {
        'SHARED' => StatusFaixaEtaria.compartilhada,
        'VERIFICATION_REQUIRED' => StatusFaixaEtaria.verificacaoExigida,
        'NOT_SHARED' => StatusFaixaEtaria.naoCompartilhada,
        _ => StatusFaixaEtaria.indisponivel,
      };
      return FaixaEtariaPlay(
        status: status,
        minima: r?['ageLower'] as int?,
        maxima: r?['ageUpper'] as int?,
        obrigatorio: r?['mandatorySharing'] == true,
      );
    } on PlatformException {
      // Sem sinal nunca bloqueia adulto, experiencia padrao segue.
      return const FaixaEtariaPlay(status: StatusFaixaEtaria.indisponivel);
    }
  }
}

class CartaoFaixaEtariaPlay extends StatefulWidget {
  const CartaoFaixaEtariaPlay({super.key, this.gateway = const CanalFaixaEtariaPlay()});
  final FaixaEtariaGateway gateway;
  @override
  State<CartaoFaixaEtariaPlay> createState() => _CartaoFaixaEtariaPlayState();
}

class _CartaoFaixaEtariaPlayState extends State<CartaoFaixaEtariaPlay> {
  FaixaEtariaPlay? _faixa;
  @override
  void initState() {
    super.initState();
    widget.gateway.consultar().then((f) {
      if (mounted) setState(() => _faixa = f);
    });
  }

  @override
  Widget build(BuildContext context) {
    final faixa = _faixa;
    return Container(
      key: const Key('cartao-faixa-etaria-play'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2C31)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.shield_outlined, color: Color(0xFFE61942)),
            SizedBox(width: 10),
            Expanded(child: Text('Faixa etária da Play Store', style: TextStyle(fontFamily: 'Barlow', fontSize: 16, fontWeight: FontWeight.w400, color: Colors.white))),
          ]),
          const SizedBox(height: 8),
          Text(faixa?.rotulo ?? 'Consultando faixa etária...', style: const TextStyle(fontFamily: 'Barlow', fontSize: 14, color: Colors.white)),
          const SizedBox(height: 4),
          Text(faixa?.orientacao ?? 'Só a faixa, nunca sua data de nascimento.', style: const TextStyle(fontFamily: 'Barlow', fontSize: 13, color: Color(0xFFB8B8BC))),
          if (faixa?.status == StatusFaixaEtaria.verificacaoExigida) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => launchUrl(Uri.parse('https://play.google.com/store'), mode: LaunchMode.externalApplication),
              child: const Text('Resolver na Play Store'),
            ),
          ],
        ],
      ),
    );
  }
}
