import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_neighbor_repository.dart';
import 'package:monoon/features/social/screens/neighbors_tab.dart';
import 'package:monoon/features/viewing/screens/person_screen.dart';

import '../../../support/test_app.dart';

void main() {
  testWidgets('이웃이 없으면 영상 화면에서 추가할 수 있다고 안내한다', (tester) async {
    await pumpScreen(tester, const Scaffold(body: NeighborsTab()));

    expect(find.text('아직 이웃이 없어요'), findsOneWidget);
    expect(find.textContaining('+ 버튼'), findsOneWidget);
  });

  testWidgets('이웃과, 이웃이 올린 영상을 최신순으로 동 이름과 함께 보여준다', (tester) async {
    final neighbors = SampleNeighborRepository(seed: false);
    await neighbors.add(authorId: 'sample-user-수', name: '수');
    await neighbors.add(authorId: 'sample-user-태', name: '태');
    await pumpScreen(
      tester,
      Scaffold(body: NeighborsTab(now: DateTime.now())),
      neighbors: neighbors,
    );
    await tester.pump();

    // 수는 나를 이웃으로 추가해 둔 예시 사용자라 서로이웃이다.
    expect(find.bySemanticsLabel('수님, 서로이웃'), findsOneWidget);
    expect(find.bySemanticsLabel('태님'), findsOneWidget);

    // 태의 '노을 지금 미쳤어요'(8분 전)가 수의 영상들보다 최근이다.
    final first = tester.getTopLeft(find.text('노을 지금 미쳤어요')).dy;
    final later = tester.getTopLeft(find.text('숲길에서 사슴 봤어요')).dy;
    expect(first, lessThan(later));
    // 위치는 칸 이름이 아니라 동 이름으로 보여준다.
    expect(find.textContaining('서울숲 ·'), findsNothing);
    expect(find.textContaining('분 전'), findsWidgets);
  });

  testWidgets('영상을 누르면 그 사람의 영상을 그 영상부터 이어서 본다', (tester) async {
    final neighbors = SampleNeighborRepository(seed: false);
    await neighbors.add(authorId: 'sample-user-태', name: '태');
    await pumpScreen(
      tester,
      Scaffold(body: NeighborsTab(now: DateTime.now())),
      neighbors: neighbors,
    );
    await tester.pump();

    await tester.tap(find.text('노을 지금 미쳤어요'));
    await settle(tester);
    await tester.pump();

    expect(find.byType(PersonScreen), findsOneWidget);
    expect(find.text('태님의 영상'), findsOneWidget);
    // 칸과 상관없이 모은 화면이라 동 이름까지만 보여준다.
    expect(find.textContaining('에서 올림'), findsOneWidget);
  });
}
