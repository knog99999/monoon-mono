import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/widgets/recorded_video_preview.dart';

// 찍기와 올리기에 필요한 장치. 실제 장치는 `app/di`가, 테스트에서는 가짜가 연결한다.

/// 영상을 찍을 장치를 만든다.
final videoRecorderFactoryProvider = Provider<VideoRecorderFactory>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 방금 찍은 영상을 보여줄 위젯을 만든다.
final recordedVideoPreviewProvider = Provider<RecordedVideoPreviewBuilder>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
