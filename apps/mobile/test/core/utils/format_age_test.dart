import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/core/utils/format_age.dart';

import '../../support/test_app.dart';

void main() {
  group('올린 시간 표시', () {
    String age(Duration ago) => formatAge(testNow.subtract(ago), now: testNow);

    test('1분이 안 됐으면 방금이다', () {
      expect(age(Duration.zero), '방금');
      expect(age(const Duration(seconds: 59)), '방금');
    });

    test('1시간이 안 됐으면 분으로 보여준다', () {
      expect(age(const Duration(minutes: 1)), '1분 전');
      expect(age(const Duration(minutes: 59, seconds: 59)), '59분 전');
    });

    test('하루가 안 됐으면 시간으로 보여준다', () {
      expect(age(const Duration(hours: 1)), '1시간 전');
      expect(age(const Duration(hours: 23, minutes: 59)), '23시간 전');
    });

    test('하루가 넘으면 일로 보여준다', () {
      expect(age(const Duration(hours: 24)), '1일 전');
      expect(age(const Duration(days: 6, hours: 5)), '6일 전');
    });
  });
}
