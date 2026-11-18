import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/hex_offset.dart';

void main() {
  test('두 칸 거리까지는 모두 열아홉 칸이다', () {
    final disk = HexOffset.disk(2);
    expect(disk, hasLength(19));
    expect(disk.toSet(), hasLength(19));
    expect(disk.where((o) => o.distance == 0), [HexOffset.center]);
    expect(disk.where((o) => o.distance == 1), hasLength(6));
    expect(disk.where((o) => o.distance == 2), hasLength(12));
  });

  test('같은 좌표는 같은 자리로 본다', () {
    expect(const HexOffset(1, -2), HexOffset.north);
    expect({const HexOffset(0, 0): 1}[HexOffset.center], 1);
  });
}
