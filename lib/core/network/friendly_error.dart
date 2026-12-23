import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'api_client.dart';

/// Teknik hataları kullanıcıya gösterilebilecek Türkçe cümleye çevirir.
String friendlyError(Object error) {
  if (error is ApiException) {
    final message = error.message;
    if (error.statusCode >= 500) {
      return 'Sunucu şu an yanıt vermiyor. Biraz sonra tekrar dene.';
    }
    if (message.isEmpty ||
        message == 'API hatası' ||
        message.startsWith('[') ||
        message.startsWith('{')) {
      return 'İşlem tamamlanamadı. Lütfen tekrar dene.';
    }
    return message;
  }
  if (error is AuthException) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'E-posta veya şifre hatalı.';
    }
    if (message.contains('email not confirmed')) {
      return 'Giriş yapmadan önce e-postanı doğrulaman gerekiyor.';
    }
    if (message.contains('already registered')) {
      return 'Bu e-posta ile zaten bir hesap var.';
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return 'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';
    }
    return 'İşlem tamamlanamadı. Lütfen tekrar dene.';
  }
  if (error is TimeoutException) {
    return 'İstek çok uzun sürdü. Bağlantını kontrol edip tekrar dene.';
  }
  final text = error.toString();
  if (text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('Failed host lookup') ||
      text.contains('Failed to fetch')) {
    return 'Sunucuya bağlanılamadı. İnternet bağlantını kontrol edip tekrar dene.';
  }
  return 'Bir sorun oluştu. Lütfen tekrar dene.';
}
