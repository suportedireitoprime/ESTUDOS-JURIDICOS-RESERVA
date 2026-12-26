import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
void main(){test('simulados lista todos e atalhos sem borda clara',(){
 final s=File('lib/simulados_prime_pagina.dart').readAsStringSync();
 expect(s,contains('for (final p in _provas)'));
 expect(s,contains(".from('simulado_questions')"));
 expect(s,contains('.count(CountOption.exact)'));
 expect(s,contains('SIMULADOS OFICIAIS EM DESTAQUE (\${_provas.length})'));
 final atalho=s.substring(s.indexOf('Widget _atalho'),s.indexOf('void _folha'));
 expect(atalho,isNot(contains('Border.all')));
});}
