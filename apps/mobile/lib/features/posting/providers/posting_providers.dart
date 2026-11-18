import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/usecases/neighborhood.dart';
import 'package:monoon/domain/usecases/places.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/recorder/recorded_video_preview.dart';

// 찍기와 올리기에 필요한 장치와 유스케이스. 실제 구현은 `app/di`가, 테스트에서는 가짜가 연결한다.

/// 영상을 찍을 장치를 만든다.
final videoRecorderFactoryProvider = Provider<VideoRecorderFactory>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 방금 찍은 영상을 보여줄 위젯을 만든다.
final recordedVideoPreviewProvider = Provider<RecordedVideoPreviewBuilder>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 찍은 영상을 찍은 곳의 칸에 올린다.
final postVideoProvider = Provider<PostVideo>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 칸 둘레에서 영상에 붙일 장소를 찾는다.
final findNearbyPlacesProvider = Provider<FindNearbyPlaces>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
