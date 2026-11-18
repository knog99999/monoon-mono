import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';

// 영상 보기에 필요한 장치. 실제 장치는 `app/di`가, 테스트에서는 가짜가 연결한다.

/// 영상 화면이 영상을 재생할 장치를 만든다.
final videoPlaybackFactoryProvider = Provider<VideoPlaybackFactory>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
