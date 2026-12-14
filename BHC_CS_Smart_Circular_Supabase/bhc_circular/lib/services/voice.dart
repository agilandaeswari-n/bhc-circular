import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

class Voice {
  static final _tts = FlutterTts();
  static final _stt = SpeechToText();
  static String lang = 'en'; // en | ta
  static double speed = 0.5, volume = 1.0;
  static String _last = '';

  static Future<void> speak(String text) async {
    _last = text;
    await _tts.stop();
    final tamil = RegExp(r'[\u0B80-\u0BFF]').hasMatch(text);
    await _tts.setLanguage(tamil ? 'ta-IN' : 'en-IN');
    await _tts.setSpeechRate(speed);
    await _tts.setVolume(volume);
    await _tts.speak(text);
  }

  static Future<void> pause() => _tts.pause();
  static Future<void> resume() => _tts.speak(_last); // plugin continues from the paused point on Android
  static Future<void> stop() => _tts.stop();
  static Future<void> replay() => speak(_last);

  static Future<bool> listen(void Function(String text, bool done) onText) async {
    if (!await _stt.initialize()) return false;
    await _stt.listen(
      onResult: (r) => onText(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation),
      localeId: lang == 'ta' ? 'ta_IN' : 'en_IN',
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 6),
    );
    return true;
  }

  static Future<void> stopListening() => _stt.stop();
}
