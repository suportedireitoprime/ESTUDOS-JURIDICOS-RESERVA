import 'dart:io';

import 'package:estudos_juridicos_flutter/notificacao_progresso_leitura.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 699 porcentagem de livro e audiobook normalizada', () {
    expect(percentualLivro(percentual: 42.4), 42);
    expect(percentualLivro(pagina: 50, total: 200), 25);
    expect(percentualLivro(pagina: 0, total: 200), 0);
    expect(percentualAudiobook(0.45), 45);
    expect(percentualAudiobook(45), 45);
    expect(percentualAudiobook(0), 0);
    expect(percentualAudiobook(null), 0);
  });

  test('regra 699 texto com porcentagem e pagina onde parou', () {
    final livro = textoProgressoLeitura(
      const ItemProgressoLeitura(
        tipo: 'continuar_livro',
        titulo: 'A Republica',
        percentual: 42,
        paginaAtual: 84,
        totalPaginas: 200,
      ),
    );
    expect(livro.corpo, contains('42 por cento'));
    expect(livro.corpo, contains('pagina 84 de 200'));
    final audio = textoProgressoLeitura(
      const ItemProgressoLeitura(
        tipo: 'audiobook',
        titulo: 'Dos Delitos E Das Penas',
        percentual: 45,
      ),
    );
    expect(audio.titulo, 'Continue ouvindo');
    expect(audio.corpo, contains('45 por cento'));
  });

  test('regra 699 silencio, teto de 2 e piloto', () {
    final agora = DateTime(2026, 12, 31, 12);
    const item = ItemProgressoLeitura(
      tipo: 'continuar_livro',
      titulo: 'Livro',
      percentual: 42,
    );
    final hoje = decidirNotificacaoProgresso(
      agora: agora,
      hora: 19,
      minuto: 30,
      ativo: true,
      piloto: true,
      item: item,
      pessoaisHoje: 1,
    );
    expect(hoje.motivo, 'hoje');
    expect(hoje.quando, DateTime(2026, 12, 31, 19, 30));
    final teto = decidirNotificacaoProgresso(
      agora: agora,
      hora: 19,
      minuto: 30,
      ativo: true,
      piloto: true,
      item: item,
      pessoaisHoje: 2,
    );
    expect(teto.motivo, 'teto_de_2_hoje');
    expect(teto.quando, DateTime(2027, 1, 1, 19, 30));
    final jaFez = decidirNotificacaoProgresso(
      agora: agora,
      hora: 19,
      minuto: 30,
      ativo: true,
      piloto: true,
      item: ItemProgressoLeitura(
        tipo: 'audiobook',
        titulo: 'Audio',
        percentual: 45,
        atualizadoEm: DateTime(2026, 12, 31, 9),
      ),
      pessoaisHoje: 0,
    );
    expect(jaFez.motivo, 'ja_fez_hoje');
    expect(jaFez.quando, DateTime(2027, 1, 1, 19, 30));
    expect(
      decidirNotificacaoProgresso(
        agora: agora,
        hora: 19,
        minuto: 30,
        ativo: true,
        piloto: false,
        item: item,
        pessoaisHoje: 0,
      ).quando,
      isNull,
    );
    expect(
      decidirNotificacaoProgresso(
        agora: agora,
        hora: 19,
        minuto: 30,
        ativo: false,
        piloto: true,
        item: item,
        pessoaisHoje: 0,
      ).quando,
      isNull,
    );
  });

  test('regra 699 barra Android, iOS sem barra e servidor sem duplicar', () {
    final servico = File('lib/conta_servicos.dart').readAsStringSync();
    expect(servico.contains("'continuar_leitura'"), isTrue);
    expect(servico.contains('agendarProgressoLocal'), isTrue);
    expect(servico.contains('showProgress: true'), isTrue);
    expect(servico.contains('maxProgress: 100'), isTrue);
    expect(servico.contains('progress: pct'), isTrue);
    expect(servico.contains("DarwinNotificationDetails(subtitle:"), isTrue);
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('NotificacaoProgressoLeitura.reagendar()'), isTrue);
    final funcao = File(
      'supabase/functions/push-cronograma/index.ts',
    ).readAsStringSync();
    expect(funcao.contains('(continuar_livro,audiobook)'), isTrue);
    expect(funcao.contains('Regra 699'), isTrue);
  });
}
