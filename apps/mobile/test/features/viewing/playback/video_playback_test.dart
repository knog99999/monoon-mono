import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';
import 'package:video_player/video_player.dart';

void main() {
  group('영상을 여는 방법', () {
    test('http와 https 주소는 네트워크에서 받는다', () {
      for (final url in [
        'https://example.com/a.mp4',
        'http://example.com/b.mp4',
      ]) {
        final player = VideoPlayerPlayback.controllerFor(url);
        expect(player.dataSourceType, DataSourceType.network);
        expect(player.dataSource, url);
      }
    });

    test('asset 주소는 앱에 넣은 파일을 연다', () {
      for (final url in [
        'asset:assets/sample_videos/a.mp4',
        'asset:///assets/sample_videos/a.mp4',
      ]) {
        final player = VideoPlayerPlayback.controllerFor(url);
        expect(player.dataSourceType, DataSourceType.asset, reason: url);
        expect(player.dataSource, 'assets/sample_videos/a.mp4', reason: url);
      }
    });

    test('그 밖에는 기기의 파일 경로로 연다', () {
      final player = VideoPlayerPlayback.controllerFor('/data/user/0/a.mp4');
      expect(player.dataSourceType, DataSourceType.file);
      expect(player.dataSource, endsWith('/data/user/0/a.mp4'));
    });
  });
}
