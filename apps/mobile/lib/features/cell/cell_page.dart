import 'package:flutter/material.dart';

import '../map/model/map_cell.dart';
import '../placeholder_page.dart';

/// 칸을 눌렀을 때 열리는 화면. 지금은 자리 표시만 있다.
///
/// 규칙의 정본은 `docs/function-spec/viewing.md`다.
class CellPage extends StatelessWidget {
  const CellPage({super.key, required this.cell});

  final MapCell cell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${cell.name} 칸')),
      body: PlaceholderPage(
        title: '영상 ${cell.videoCount}개',
        description: '이 칸의 영상 목록이 들어올 자리예요.',
      ),
    );
  }
}
