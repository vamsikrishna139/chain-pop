import 'package:chain_pop/services/game_audio.dart';
import 'package:chain_pop/services/game_sfx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// `main` records everything sent to [FlutterError.onError] as a fatal crash,
/// so a sound the platform cannot play must not go there.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('a failing player does not report a Flutter error', () async {
    var failures = 0;
    for (final name in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global'
    ]) {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async {
          if (call.method == 'stop') {
            failures++;
            throw PlatformException(code: 'AndroidAudioError');
          }
          return null;
        },
      );
    }
    final reported = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = previous);

    final audio = GameAudioController(voiceCount: 1);
    await audio.play(GameSfx.uiTap).timeout(const Duration(seconds: 5));
    await audio.stopAmbient().timeout(const Duration(seconds: 5));

    expect(failures, greaterThan(0), reason: 'the failure path must run');
    expect(reported, isEmpty);
  });
}
