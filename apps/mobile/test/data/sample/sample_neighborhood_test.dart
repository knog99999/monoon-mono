import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/my_place.dart';

void main() {
  group('예시 동네', () {
    const place = MyPlace(
      cellId: '8830e1d8c9fffff',
      cellName: '삼평동',
      areaName: '삼평동',
    );

    test('예시 영상은 모두 앱에 넣은 서로 다른 영상 파일을 가리킨다', () {
      final neighborhood = sampleNeighborhoodAt(place);
      final posts = [
        for (final cell in neighborhood.cells.values) ...cell.posts,
        ...neighborhood.elsewhere,
      ];
      const prefix = 'asset:';

      expect(posts, isNotEmpty);
      for (final post in posts) {
        final url = post.videoUrl;
        expect(
          url,
          startsWith('${prefix}assets/sample_videos/'),
          reason: post.caption,
        );
        // 테스트는 apps/mobile에서 돌므로 에셋 경로가 그대로 파일 경로다.
        final file = File(url!.substring(prefix.length));
        expect(
          file.existsSync(),
          isTrue,
          reason: '${post.caption}: ${file.path}',
        );
      }
      expect(
        posts.map((post) => post.videoUrl).toSet(),
        hasLength(posts.length),
      );
    });

    test('내 칸의 구분값과 이름, 동 이름은 내가 있는 곳을 따른다', () {
      final neighborhood = sampleNeighborhoodAt(place);
      final center = neighborhood.cells[HexOffset.center]!;

      expect(neighborhood.areaName, '삼평동');
      expect(center.id, '8830e1d8c9fffff');
      expect(center.name, '삼평동');
    });

    test('내 칸의 영상은 내 칸에서 올린 영상으로 표시된다', () {
      final center = sampleNeighborhoodAt(place).cells[HexOffset.center]!;

      expect(center.posts, isNotEmpty);
      for (final post in center.posts) {
        expect(post.cellId, '8830e1d8c9fffff');
        expect(post.areaName, '삼평동');
      }
    });

    test('내 칸의 영상에 붙은 장소도 내 칸에 있는 것으로 표시된다', () {
      final center = sampleNeighborhoodAt(place).cells[HexOffset.center]!;
      final tagged = [
        for (final post in center.posts)
          if (post.place != null) post.place!,
      ];

      expect(tagged, isNotEmpty);
      for (final tag in tagged) {
        expect(tag.cellId, '8830e1d8c9fffff');
      }
    });

    test('둘레의 칸과 영상은 예시 그대로다', () {
      final neighborhood = sampleNeighborhoodAt(place);

      expect(neighborhood.cells, hasLength(sampleNeighborhood.cells.length));
      for (final slot in sampleNeighborhood.cells.keys) {
        if (slot == HexOffset.center) continue;
        expect(neighborhood.cells[slot], same(sampleNeighborhood.cells[slot]));
      }
      expect(neighborhood.elsewhere, same(sampleNeighborhood.elsewhere));
    });

    test('다시 만들어도 영상을 구분하는 값이 같아서 좋아요와 본 기록이 이어진다', () {
      final first = sampleNeighborhoodAt(place).cells[HexOffset.center]!;
      final again = sampleNeighborhoodAt(place).cells[HexOffset.center]!;

      expect(
        again.posts.map((p) => p.id).toList(),
        first.posts.map((p) => p.id).toList(),
      );
      expect(
        first.posts.map((p) => p.id).toList(),
        sampleNeighborhood.cells[HexOffset.center]!.posts
            .map((p) => p.id)
            .toList(),
      );
    });

    test('예시로 쓰는 곳을 넣으면 원래 예시 동네와 같다', () {
      final neighborhood = sampleNeighborhoodAt(samplePlace);
      final center = neighborhood.cells[HexOffset.center]!;
      final original = sampleNeighborhood.cells[HexOffset.center]!;

      expect(neighborhood.areaName, sampleNeighborhood.areaName);
      expect(center.id, original.id);
      expect(center.name, original.name);
      expect(center.videoCount, original.videoCount);
    });
  });
}
