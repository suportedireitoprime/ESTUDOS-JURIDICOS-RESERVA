// Versao Desktop convertida do Vacatio real (pages/DesktopPromo.tsx),
// rota /desktop: o icone de computador do painel abre esta pagina.
// Mesmo conteudo do real: hero com laptop, endereco do site com copiar,
// abrir o site e passo a passo em dois passos, sem QR code.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cabecalho_pagina_vacatio.dart';

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _site = 'www.direitoprime.com.br';

class TelaDesktopPromoVacatio extends StatefulWidget {
  const TelaDesktopPromoVacatio({super.key});

  @override
  State<TelaDesktopPromoVacatio> createState() =>
      _TelaDesktopPromoVacatioState();
}

class _TelaDesktopPromoVacatioState extends State<TelaDesktopPromoVacatio> {
  bool _copiado = false;

  Future<void> _copiarSite() async {
    await Clipboard.setData(const ClipboardData(text: 'https://$_site'));
    if (!mounted) return;
    setState(() => _copiado = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Endereço copiado')),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (mounted) setState(() => _copiado = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          CabecalhoPaginaVacatio(
            titulo: 'Versão Desktop',
            onVoltar: () => Navigator.maybePop(context),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _principal.withValues(alpha: .15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.monitor_outlined,
                  size: 20, color: _principal),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 512),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _hero(),
                        const SizedBox(height: 16),
                        _destaqueSite(),
                        const SizedBox(height: 16),
                        _passos(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      height: 160,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: .1)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/desktop-promo-laptop.webp',
            cacheWidth: 900,
            fit: BoxFit.contain,
            opacity: const AlwaysStoppedAnimation(.8),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0x800D0D10),
                  Color(0xFF0D0D10),
                ],
                stops: [0, .5, 1],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: .2)),
                  ),
                  child: Image.asset(
                    'assets/images/logo-estudos-juridicos.webp',
                    cacheWidth: 120,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Estudos Jurídicos no Computador',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 16,
                          height: 1.25,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Seus estudos sincronizados na tela grande',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xA6FFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _destaqueSite() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _principal.withValues(alpha: .4)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _principal.withValues(alpha: .2),
            _principal.withValues(alpha: .1),
            _card,
          ],
          stops: const [0, .5, 1],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _principal.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _principal.withValues(alpha: .35)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.language, size: 14, color: _principal),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'ACESSE PELO NAVEGADOR DO COMPUTADOR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .6,
                      color: _principal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xE609090B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .15)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    _site,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.4,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Material(
                  color: _principal,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _copiarSite,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_copiado ? Icons.check : Icons.copy,
                              size: 14, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            _copiado ? 'Copiado' : 'Copiar',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => launchUrl(Uri.parse('https://$_site'),
                mode: LaunchMode.externalApplication),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Abrir $_site',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Color(0xBFFFFFFF),
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.open_in_new,
                      size: 14, color: Color(0xBFFFFFFF)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _passos() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: .1)),
      ),
      child: Column(
        children: [
          _passo(
            numero: '1',
            titulo: 'Abra o site no computador',
            texto: 'Digite $_site no navegador do seu PC ou notebook.',
            icone: Icons.language,
          ),
          Container(height: 1, color: Colors.white.withValues(alpha: .07)),
          _passo(
            numero: '2',
            titulo: 'Entre com a mesma conta',
            texto:
                'Faça login com sua conta Google ou e-mail, tudo fica sincronizado automaticamente.',
            icone: Icons.login,
          ),
        ],
      ),
    );
  }

  Widget _passo({
    required String numero,
    required String titulo,
    required String texto,
    required IconData icone,
  }) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _principal.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _principal.withValues(alpha: .3)),
            ),
            child: Text(
              numero,
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: _principal,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.25,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: Color(0x99FFFFFF),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(icone, size: 16, color: Colors.white.withValues(alpha: .3)),
        ],
      ),
    );
  }
}
