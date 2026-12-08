import 'package:flutter_tts/flutter_tts.dart';

class VocabularySpeech {
  VocabularySpeech._();

  static final VocabularySpeech instance = VocabularySpeech._();
  final FlutterTts _engine = FlutterTts();
  bool _configured = false;

  Future<void> speak(String word) async {
    if (!_configured) {
      await _engine.setLanguage('en-US');
      await _engine.setSpeechRate(0.42);
      _configured = true;
    }
    await _engine.stop();
    await _engine.speak(word);
  }

  Future<void> stop() => _engine.stop();
}
