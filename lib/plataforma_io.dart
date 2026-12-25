import 'dart:io' show Platform;

bool get ehAndroid => Platform.isAndroid;
bool get ehIOS => Platform.isIOS;
String get nomePlataforma => Platform.isIOS ? 'ios' : 'android';
