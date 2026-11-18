import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 레이어 사이의 의존 규칙을 지키는지 본다.
// 규칙의 정본은 `docs/architecture/mobile.md`의 "의존 방향"이다.
// 규칙을 바꾸려면 그 문서를 먼저 고친다.

/// 레이어마다 부를 수 있는 레이어. 같은 레이어는 언제나 부를 수 있다.
/// `features`는 여기에 더해 자기 기능만 부를 수 있다.
const _allowedLayers = <String, Set<String>>{
  'app': {'features', 'domain', 'data', 'core', 'designsystem'},
  'features': {'domain', 'core', 'designsystem'},
  'domain': {},
  'data': {'domain', 'core'},
  'core': {},
  'designsystem': {'core'},
};

/// 쓸 수 있는 레이어가 정해진 바깥 패키지.
const _packageLayers = <String, Set<String>>{
  'supabase': {'data', 'app'},
  'supabase_flutter': {'data', 'app'},
  'geolocator': {'data'},
  'geocoding': {'data'},
  'riverpod': {'app', 'features'},
  'flutter_riverpod': {'app', 'features'},
  'go_router': {'app', 'features'},
  'camera': {'features'},
  'video_player': {'features'},
  'flutter_naver_map': {'features'},
};

/// 위젯을 돌려주는 기기 장치의 SDK와, 그 SDK를 쓸 수 있는 기능의 장치 폴더.
/// 화면(`screens/`)과 위젯(`widgets/`)은 SDK를 부르지 않고 provider로 받은 장치만 쓴다.
/// 규칙의 정본은 `docs/architecture/mobile.md`의 "기기 기능"이다.
const _deviceFolders = <String, Set<String>>{
  'camera': {'lib/features/posting/recorder/'},
  'video_player': {
    'lib/features/posting/recorder/',
    'lib/features/viewing/playback/',
  },
  'flutter_naver_map': {'lib/features/map/backdrop/'},
};

/// `data`가 쓸 수 없는 Flutter 라이브러리. 위젯을 만드는 것들이다.
const _widgetLibraries = {'widgets', 'material', 'cupertino', 'rendering'};

/// `domain`이 쓸 수 있는 Dart 기본 라이브러리. 기기나 화면에 닿는 것은 없다.
const _domainDartLibraries = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};

/// 옮기는 동안 남아 있던 위반. 다 옮겨서 비어 있다. 새로 더하지 않는다.
const _knownViolations = <String>{};

/// `lib/` 아래 파일이 속한 레이어. 레이어 폴더 밖에 있으면 null이다.
String? _layerOf(String file) {
  final parts = file.split('/');
  if (parts.length == 2) return parts[1] == 'main.dart' ? 'app' : null;
  return _allowedLayers.containsKey(parts[1]) ? parts[1] : null;
}

/// `features` 아래 파일이 속한 기능. 기능 폴더가 아니면 null이다.
String? _featureOf(String file) {
  final parts = file.split('/');
  return parts.length > 3 && parts[1] == 'features' ? parts[2] : null;
}

/// [file]이 [target]을 import하면 안 되는 이유. 괜찮으면 null이다.
String? _problemOf(String file, String target) {
  final layer = _layerOf(file);
  if (layer == null) return '레이어 폴더 밖에 있다';

  if (target.startsWith('dart:')) {
    if (layer == 'domain' && !_domainDartLibraries.contains(target)) {
      return 'domain은 $target을 쓸 수 없다';
    }
    return null;
  }

  if (!target.startsWith('package:')) {
    return 'lib 안에서는 package:monoon/으로 시작하는 경로를 쓴다';
  }

  final package = target.substring('package:'.length).split('/').first;
  final path = target.substring('package:$package/'.length);

  if (package == 'monoon') {
    final targetFile = 'lib/$path';
    final targetLayer = _layerOf(targetFile);
    if (targetLayer == null) return '레이어 폴더 밖의 파일을 부른다';
    if (targetLayer != layer && !_allowedLayers[layer]!.contains(targetLayer)) {
      return '$layer는 $targetLayer를 부를 수 없다';
    }
    if (layer == 'features' && targetLayer == 'features') {
      final from = _featureOf(file);
      final to = _featureOf(targetFile);
      if (from != to) return '기능 $from이 기능 $to를 부를 수 없다';
    }
    return null;
  }

  if (layer == 'domain') {
    return package == 'meta' ? null : 'domain은 $package 패키지를 쓸 수 없다';
  }

  if (package == 'flutter') {
    final library = path.replaceAll('.dart', '');
    if (layer == 'data' && _widgetLibraries.contains(library)) {
      return 'data는 위젯을 만들지 않는다';
    }
    return null;
  }

  final layers = _packageLayers[package];
  if (layers != null && !layers.contains(layer)) {
    return '$layer는 $package 패키지를 쓸 수 없다';
  }
  final folders = _deviceFolders[package];
  if (folders != null && !folders.any(file.startsWith)) {
    return '$package는 ${folders.join(', ')} 안에서만 쓴다';
  }
  return null;
}

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// 파일 내용에서 import와 export가 가리키는 곳을 뽑는다.
Iterable<String> _targetsIn(String source) =>
    _directive.allMatches(source).map((match) => match.group(1)!);

/// `lib/` 전체에서 규칙을 어긴 곳을 "파일 → 대상" 모양으로 모은다.
Map<String, String> _violationsInLib() {
  final violations = <String, String>{};
  final files =
      Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in files) {
    final path = file.path.replaceAll(r'\', '/');
    for (final target in _targetsIn(file.readAsStringSync())) {
      final problem = _problemOf(path, target);
      if (problem != null) violations['$path → $target'] = problem;
    }
  }
  return violations;
}

void main() {
  group('의존 규칙', () {
    test('lib의 모든 파일이 규칙을 지킨다', () {
      final violations = _violationsInLib();
      final unexpected = {
        for (final entry in violations.entries)
          if (!_knownViolations.contains(entry.key)) entry.key: entry.value,
      };

      expect(
        unexpected,
        isEmpty,
        reason:
            '의존 규칙을 어긴 import가 있다. '
            '규칙은 docs/architecture/mobile.md에 있다.',
      );
    });

    test('알려진 위반 목록에 이미 고친 것이 남아 있지 않다', () {
      final violations = _violationsInLib();
      final fixed = _knownViolations.difference(violations.keys.toSet());

      expect(fixed, isEmpty, reason: '고친 위반은 목록에서 지운다.');
    });
  });

  group('검사가 잡아내는 것', () {
    String? check(String file, String target) => _problemOf(file, target);

    test('화면이 서버 코드를 부르면 잡는다', () {
      expect(
        check(
          'lib/features/map/screens/map_page.dart',
          'package:monoon/data/sample/sample_neighborhood.dart',
        ),
        isNotNull,
      );
    });

    test('기능이 다른 기능을 부르면 잡고, 자기 기능은 부를 수 있다', () {
      expect(
        check(
          'lib/features/map/screens/map_page.dart',
          'package:monoon/features/viewing/screens/video_viewer_page.dart',
        ),
        isNotNull,
      );
      expect(
        check(
          'lib/features/map/screens/map_page.dart',
          'package:monoon/features/map/widgets/cell_tile.dart',
        ),
        isNull,
      );
    });

    test('아래 레이어가 위 레이어를 부르면 잡는다', () {
      expect(
        check(
          'lib/features/me/screens/me_page.dart',
          'package:monoon/app/app.dart',
        ),
        isNotNull,
      );
      expect(
        check(
          'lib/data/device/device_place_locator.dart',
          'package:monoon/features/location/screens/location_gate.dart',
        ),
        isNotNull,
      );
      expect(
        check(
          'lib/domain/entities/map_cell.dart',
          'package:monoon/data/sample/sample_neighborhood.dart',
        ),
        isNotNull,
      );
      expect(
        check(
          'lib/core/utils/format_age.dart',
          'package:monoon/domain/entities/video_post.dart',
        ),
        isNotNull,
      );
    });

    test('domain이 Flutter나 기기에 닿는 것을 쓰면 잡는다', () {
      const file = 'lib/domain/entities/video_post.dart';

      expect(check(file, 'package:flutter/foundation.dart'), isNotNull);
      expect(
        check(file, 'package:flutter_riverpod/flutter_riverpod.dart'),
        isNotNull,
      );
      expect(
        check(file, 'package:supabase_flutter/supabase_flutter.dart'),
        isNotNull,
      );
      expect(check(file, 'dart:ui'), isNotNull);
      expect(check(file, 'dart:io'), isNotNull);

      expect(check(file, 'dart:math'), isNull);
      expect(check(file, 'package:meta/meta.dart'), isNull);
      expect(check(file, 'package:monoon/domain/entities/story.dart'), isNull);
    });

    test('바깥 패키지를 정해진 레이어 밖에서 쓰면 잡는다', () {
      expect(
        check(
          'lib/features/map/screens/map_page.dart',
          'package:supabase_flutter/supabase_flutter.dart',
        ),
        isNotNull,
      );
      expect(
        check(
          'lib/features/location/screens/location_gate.dart',
          'package:geolocator/geolocator.dart',
        ),
        isNotNull,
      );
      expect(
        check(
          'lib/data/device/device_place_locator.dart',
          'package:camera/camera.dart',
        ),
        isNotNull,
      );
      expect(
        check(
          'lib/data/device/device_place_locator.dart',
          'package:flutter/widgets.dart',
        ),
        isNotNull,
      );

      expect(
        check(
          'lib/data/device/device_place_locator.dart',
          'package:geolocator/geolocator.dart',
        ),
        isNull,
      );
      expect(
        check(
          'lib/features/posting/recorder/camera_video_recorder.dart',
          'package:camera/camera.dart',
        ),
        isNull,
      );
    });

    test('기기 SDK는 기능의 장치 폴더에서만 쓰고, 화면과 위젯에서 쓰면 잡는다', () {
      for (final (file, target) in [
        (
          'lib/features/map/screens/map_page.dart',
          'package:flutter_naver_map/flutter_naver_map.dart',
        ),
        (
          'lib/features/map/widgets/map_backdrop.dart',
          'package:flutter_naver_map/flutter_naver_map.dart',
        ),
        (
          'lib/features/posting/screens/record_page.dart',
          'package:camera/camera.dart',
        ),
        (
          'lib/features/posting/widgets/preview.dart',
          'package:video_player/video_player.dart',
        ),
        (
          'lib/features/viewing/screens/video_viewer_page.dart',
          'package:video_player/video_player.dart',
        ),
        // 장치 폴더라도 다른 기능의 장치를 쓰는 것은 아니다. 폴더 이름만 보지 않는다.
        ('lib/features/map/recorder/x.dart', 'package:camera/camera.dart'),
      ]) {
        expect(check(file, target), isNotNull, reason: '$file → $target');
      }

      for (final (file, target) in [
        (
          'lib/features/map/backdrop/naver_map_backdrop.dart',
          'package:flutter_naver_map/flutter_naver_map.dart',
        ),
        (
          'lib/features/posting/recorder/camera_video_recorder.dart',
          'package:camera/camera.dart',
        ),
        (
          'lib/features/posting/recorder/recorded_video_preview.dart',
          'package:video_player/video_player.dart',
        ),
        (
          'lib/features/viewing/playback/video_playback.dart',
          'package:video_player/video_player.dart',
        ),
      ]) {
        expect(check(file, target), isNull, reason: '$file → $target');
      }
    });

    test('app은 모든 레이어를 부를 수 있다', () {
      for (final target in [
        'package:monoon/features/map/screens/map_page.dart',
        'package:monoon/domain/entities/my_place.dart',
        'package:monoon/data/device/device_place_locator.dart',
        'package:monoon/core/platform/orientation.dart',
        'package:monoon/designsystem/theme/accent.dart',
      ]) {
        expect(check('lib/app/app.dart', target), isNull, reason: target);
        expect(check('lib/main.dart', target), isNull, reason: target);
      }
    });

    test('상대 경로와 레이어 폴더 밖의 파일을 잡는다', () {
      expect(
        check(
          'lib/features/map/screens/map_page.dart',
          '../widgets/cell_tile.dart',
        ),
        isNotNull,
      );
      expect(check('lib/helpers/thing.dart', 'dart:math'), isNotNull);
      expect(
        check('lib/app/app.dart', 'package:monoon/helpers/thing.dart'),
        isNotNull,
      );
    });

    test('여러 줄에 걸친 import와 export도 읽는다', () {
      const source = '''
import 'dart:math' as math;
import "package:monoon/domain/entities/story.dart"
    show Story;
export 'package:monoon/core/utils/format_age.dart';
// import 'package:monoon/app/app.dart'; 는 주석이라 읽지 않는다
''';

      expect(_targetsIn(source), [
        'dart:math',
        'package:monoon/domain/entities/story.dart',
        'package:monoon/core/utils/format_age.dart',
      ]);
    });
  });
}
