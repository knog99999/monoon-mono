import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/usecases/places.dart';
import 'package:monoon/features/posting/viewmodels/posting_state.dart';

/// 영상에 붙일 장소를 고르는 화면. 고르면 그 장소를 가지고 닫힌다.
///
/// 위에는 칸 둘레의 명소가, 아래에는 가게가 가까운 순으로 나오고, 이름으로 거를 수 있다.
/// 목록에 없는 곳은 검색창에 쓴 이름 그대로 붙일 수 있다.
/// 규칙의 정본은 `docs/function-spec/posting.md`의 "장소 태그"다.
/// 찾는 말이 없을 때 보여주는 명소 수.
const _landmarksShown = 10;

class PlacePickerPage extends ConsumerStatefulWidget {
  const PlacePickerPage({super.key, required this.cellId});

  /// 영상이 올라갈 칸. 이 칸의 둘레에서 가게를 찾는다.
  final String cellId;

  @override
  ConsumerState<PlacePickerPage> createState() => _PlacePickerPageState();
}

class _PlacePickerPageState extends ConsumerState<PlacePickerPage> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _pick(PlaceTag place) => Navigator.of(context).pop(place);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final places = ref.watch(nearbyPlacesProvider(widget.cellId));
    final query = _query.text.trim();

    Widget message(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
      ),
    );

    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    final List<Widget> results = switch (places) {
      AsyncData(:final value) => () {
        // 명소가 많은 곳(궁궐 둘레 등)에서 가게가 너무 아래로 밀리지 않게,
        // 찾는 말이 없을 때는 가까운 명소 몇 곳만 보여준다.
        final landmarks = query.isEmpty
            ? value.landmarks.take(_landmarksShown).toList()
            : filterPlaces(value.landmarks, query);
        final stores = filterPlaces(value.stores, query);
        if (landmarks.isEmpty && stores.isEmpty) {
          return [
            message(
              query.isEmpty
                  ? '둘레에서 장소를 찾지 못했어요.\n장소 이름을 직접 써서 붙일 수 있어요.'
                  : '"$query"(이)라는 장소를 찾지 못했어요.',
            ),
          ];
        }
        return [
          if (landmarks.isNotEmpty) ...[
            section('명소'),
            for (final place in landmarks)
              _PlaceTile(place: place, onTap: () => _pick(place)),
          ],
          if (stores.isNotEmpty) ...[
            section('가게'),
            for (final place in stores)
              _PlaceTile(place: place, onTap: () => _pick(place)),
          ],
        ];
      }(),
      AsyncError() => [
        message('둘레의 가게를 불러오지 못했어요.\n장소 이름을 직접 써서 붙일 수 있어요.'),
        Center(
          child: TextButton(
            onPressed: () =>
                ref.invalidate(nearbyPlacesProvider(widget.cellId)),
            child: const Text('다시 불러오기'),
          ),
        ),
      ],
      _ => [
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const MonoonIcon(MonoonIcons.chevronLeft, size: 30),
          tooltip: '닫기',
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: const Text(
          '장소 추가',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: '장소 이름으로 찾기',
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: MonoonIcon(MonoonIcons.search, size: 20),
                ),
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFF2F2F4),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (query.isNotEmpty)
                  _PlaceTile(
                    place: PlaceTag.custom(name: query, cellId: widget.cellId),
                    title: '"$query" 직접 붙이기',
                    subtitle: '목록에 없는 곳은 쓴 이름 그대로 붙여요',
                    onTap: () => _pick(
                      PlaceTag.custom(name: query, cellId: widget.cellId),
                    ),
                  ),
                ...results,
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Text(
                    '장소 정보: 한국관광공사 국문 관광정보 서비스, '
                    '소상공인시장진흥공단 상가(상권)정보',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 장소 하나. 이름 아래에 업종을 보여준다.
class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.place,
    required this.onTap,
    this.title,
    this.subtitle,
  });

  final PlaceTag place;
  final VoidCallback onTap;

  /// 장소 이름 대신 보여줄 제목.
  final String? title;

  /// 업종 대신 보여줄 설명.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final detail = subtitle ?? place.category;
    return ListTile(
      leading: const MonoonIcon(MonoonIcons.pin, size: 20),
      title: Text(title ?? place.name, style: const TextStyle(fontSize: 15)),
      subtitle: detail == null
          ? null
          : Text(detail, style: const TextStyle(fontSize: 12)),
      onTap: onTap,
    );
  }
}
