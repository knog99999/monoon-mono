import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 예시 동네에서 내가 있는 곳. 위치를 쓸 수 없는 곳(테스트)에서 쓴다.
const samplePlace = MyPlace(
  cellId: 'sample-center',
  cellName: '성수역',
  areaName: '성수2가',
);

/// [place]를 가운데 둔 예시 동네.
///
/// 내 칸의 구분값과 이름, 동 이름만 실제 위치를 따르고, 둘레의 칸과 영상은 예시 그대로다.
/// 영상을 구분하는 값은 몇 번을 만들어도 같아서, 좋아요와 본 영상 기록이 유지된다.
Neighborhood sampleNeighborhoodAt(MyPlace place) {
  final center = sampleNeighborhood.cells[HexOffset.center]!;
  return Neighborhood(
    areaName: place.areaName,
    elsewhere: sampleNeighborhood.elsewhere,
    cells: {
      ...sampleNeighborhood.cells,
      HexOffset.center: MapCell(
        id: place.cellId,
        name: place.cellName,
        videoCount: center.videoCount,
        posts: [
          for (final post in center.posts)
            VideoPost(
              id: post.id,
              authorId: post.authorId,
              author: post.author,
              caption: post.caption,
              postedAt: post.postedAt,
              likes: post.likes,
              cellId: place.cellId,
              areaName: place.areaName,
              length: post.length,
              filePath: post.filePath,
              videoUrl: post.videoUrl,
              // 내 칸에 붙인 장소는 내 칸의 실제 구분값을 따른다.
              place: switch (post.place) {
                final tag? when tag.cellId == center.id => PlaceTag(
                  id: tag.id,
                  name: tag.name,
                  category: tag.category,
                  cellId: place.cellId,
                ),
                final tag => tag,
              },
            ),
        ],
      ),
    },
  );
}

/// 서버를 붙이기 전까지 지도에 보여줄 예시 데이터.
///
/// 내 칸에서 두 칸 거리까지 열아홉 칸이다. 실제 데이터가 들어오면 이 파일을 지운다.
///
/// - 칸마다 적힌 영상 개수는 "최근 24시간 동안 올라온 수"를 흉내 낸 값이고,
///   실제로 들어 있는 영상은 그보다 적다.
/// - 같은 닉네임은 같은 사람이다. '수'와 'J'는 여러 칸에 걸쳐 영상을 올렸다.
final sampleNeighborhood = Neighborhood(
  areaName: '성수2가',
  cells: {
    HexOffset.center: _cell('center', '성수역', '성수2가', 86, [
      _v('편의점 앞 고양이 또 왔어요', 18, '민', 12, 'pixabay-377859'),
      _v('퇴근길 하늘 좀 보세요', 12, '결', 35, 'pixabay-358111'),
      _v('마트 계란 세일 오늘까지래요', 6, '하', 64, 'pixabay-182475'),
      _v('김밥 진짜 맛있어요', 9, '현', 120, 'pixabay-366764'),
      _v('주차 단속 중이에요', 3, '호', 185, 'pixabay-220909'),
      _v('', 1, '솜', 240, 'pixabay-372124'),
      _v('역 앞에서 커피 한 잔', 5, '수', 150, 'pixabay-224257'),
    ]),

    // 내 칸과 맞닿은 여섯 칸.
    HexOffset.northWest: _cell('nw', '서울숲', '성수1가', 128, [
      _v(
        '서울숲 벚꽃 거의 다 폈어요. 이번 주말이 절정일 것 같아요. '
            '놀이터 옆 산책길이 제일 예쁘니까 그쪽으로 걸어보세요.',
        35,
        '수',
        25,
        'pixabay-236666',
      ),
      _v('숲길에서 사슴 봤어요', 11, '수', 90, 'pixabay-218013'),
      _v('놀이터에 버스킹 왔어요', 14, '온', 70, 'pixabay-146874'),
      _v('물놀이터 오늘 열었어요', 8, '율', 250, 'pixabay-357594'),
      _v('돗자리 명당 찾았어요', 5, '봄', 310, 'pixabay-366587'),
    ]),
    HexOffset.northEast: _cell('ne', '연무장길', '성수2가', 12, [
      _v('떡볶이집 웨이팅 길어요', 6, '솔', 130, 'pixabay-146871'),
      _v('팝업 줄 한 시간이래요', 4, '진', 190, 'pixabay-227111'),
    ]),
    HexOffset.west: _cell('w', '응봉', '응봉동', 31, [
      _v('공원 분수 켜졌어요', 7, '유', 50, 'pixabay-136327'),
    ]),
    HexOffset.east: _cell('e', '건대', '화양동', 9, [
      _v('빵집 소금빵 나왔어요', 3, '나', 75, 'pixabay-129742'),
    ]),
    HexOffset.southWest: _cell('sw', '뚝섬역', '성수1가', 5, [
      _v('역 앞 붕어빵 나왔어요', 4, '별', 80, 'pixabay-283431'),
      _v('중고 의자 나눔 끝났어요', 2, '도', 21 * 60, 'pixabay-169549'),
    ]),
    HexOffset.southEast: _cell('se', '한강공원', '성수2가', 210, [
      _v('노을 지금 미쳤어요', 21, '태', 8, 'pixabay-279938'),
      _v('푸드트럭 왔어요', 16, '채', 15, 'pixabay-266428'),
      _v('7시 한강 러닝 같이 하실 분', 42, 'J', 40, 'pixabay-386062'),
      _v('러닝 끝나고 스트레칭 중', 9, 'J', 5, 'pixabay-349437'),
      _v('자전거 대여소 줄 길어요', 7, '란', 95, 'pixabay-253545'),
    ]),

    // 바깥 칸 가운데 세로 폰 화면에 걸치는 여섯 칸.
    HexOffset.north: _cell('n', '왕십리', '행당동', 64, [
      _v('곱창골목 벌써 줄 서요', 13, '준', 30, 'pixabay-128829'),
      _v('역 광장에서 공연해요', 5, '서', 110, 'pixabay-374828'),
    ]),
    HexOffset.farNorthWest: _cell('fnw', '행당', '행당동', 17, [
      _v('시장 떡집 문 열었어요', 4, '빈', 140, 'pixabay-150918'),
    ]),
    HexOffset.farNorthEast: _cell('fne', '화양', '화양동', 22, [
      _v('골목 벽화 새로 그렸어요', 6, '루', 200, 'pixabay-165071'),
    ]),
    HexOffset.south: _cell('s', '압구정', '압구정동', 47, [
      _v('한강 건너편 야경 좋아요', 15, '강', 45, 'pixabay-360754'),
      _v('공원 산책로 한산해요', 3, '윤', 160, 'pixabay-298530'),
    ]),
    HexOffset.farSouthWest: _cell('fsw', '옥수', '옥수동', 8, [
      _v('나루터 바람 시원해요', 2, '은', 220, 'pixabay-377175'),
    ]),
    HexOffset.farSouthEast: _cell('fse', '청담', '청담동', 26, [
      _v('다리 위 노을 보러 오세요', 9, '담', 20, 'pixabay-360903'),
    ]),

    // 바깥 칸 가운데 세로 폰 화면 밖에 있는 여섯 칸. 더 넓은 화면에서만 보인다.
    const HexOffset(-1, -1): _cell('ww-n', '금호', '금호동', 14, [
      _v('언덕길 벚꽃 예뻐요', 5, '금', 300, 'pixabay-115026'),
    ]),
    const HexOffset(2, -1): _cell('ee-n', '구의', '구의동', 11, [
      _v('시장 통닭 냄새 나요', 3, '구', 340, 'pixabay-158280'),
    ]),
    const HexOffset(-2, 0): _cell('ww', '약수', '신당동', 6, [
      _v('약수터 물 나와요', 1, '약', 400, 'pixabay-127949'),
    ]),
    const HexOffset(2, 0): _cell('ee', '자양', '자양동', 19, [
      _v('뚝방길 자전거 많아요', 4, '양', 90, 'pixabay-211067'),
    ]),
    const HexOffset(-2, 1): _cell('ww-s', '한남', '한남동', 33, [
      _v('카페 테라스 자리 났어요', 10, '남', 55, 'pixabay-375459'),
    ]),
    const HexOffset(1, 1): _cell('ee-s', '잠실', '잠실동', 58, [
      _v('야구장 응원 소리 들려요', 17, '실', 28, 'pixabay-361492'),
    ]),
  },

  // 열아홉 칸 밖에서 올라온 영상. 영상 화면에서 한 사람의 영상을 모아 볼 때만 보인다.
  elsewhere: [
    _post(
      _v('출근길 지하철 한산해요', 4, '수', 600, 'pixabay-87494'),
      'far-yeoksam',
      '역삼동',
    ),
    _post(
      _v('아침 러닝 코스 추천', 6, 'J', 700, 'pixabay-322970'),
      'far-mangwon',
      '망원동',
    ),
  ],
);

final DateTime _loadedAt = DateTime.now();
int _nextId = 0;

/// 칸에 넣기 전의 영상. 칸과 동 이름은 [_cell]이 채운다.
typedef _Draft = ({
  String caption,
  int likes,
  String author,
  int minutesAgo,
  String video,
});

/// [minutesAgo]분 전에 올라온 예시 영상.
///
/// [video]는 `assets/sample_videos/`에 넣은 영상 파일의 이름(확장자 제외)이다.
/// 출처는 그 폴더의 README에 있다.
_Draft _v(
  String caption,
  int likes,
  String author,
  int minutesAgo,
  String video,
) => (
  caption: caption,
  likes: likes,
  author: author,
  minutesAgo: minutesAgo,
  video: video,
);

/// 예시 영상 [name]을 가리키는 주소. 규칙은 [VideoPost.videoUrl]에 있다.
String sampleVideoUrl(String name) => 'asset:assets/sample_videos/$name.mp4';

/// 예시 영상에 붙은 장소. 영상 설명 → (장소 이름, 업종). 업종이 없으면 직접 쓴 장소다.
const _samplePlaces = <String, (String, String?)>{
  '김밥 진짜 맛있어요': ('골목 김밥', '김밥/만두/분식'),
  '빵집 소금빵 나왔어요': ('골목 빵집', '빵/도넛'),
  '7시 한강 러닝 같이 하실 분': ('반포 한강공원', null),
};

/// 예시 영상 [draft]에 붙은 장소. 장소는 영상이 올라온 칸에 있는 것으로 친다.
PlaceTag? _placeOf(_Draft draft, String cellId) {
  final sample = _samplePlaces[draft.caption];
  if (sample == null) return null;
  final (name, category) = sample;
  return category == null
      ? PlaceTag.custom(name: name, cellId: cellId)
      : PlaceTag(
          id: 'sample-place-${draft.caption.hashCode}',
          name: name,
          category: category,
          cellId: cellId,
        );
}

VideoPost _post(_Draft draft, String cellId, String areaName) => VideoPost(
  id: 'sample-video-${_nextId++}',
  authorId: 'sample-user-${draft.author}',
  author: draft.author,
  caption: draft.caption,
  postedAt: _loadedAt.subtract(Duration(minutes: draft.minutesAgo)),
  likes: draft.likes,
  cellId: cellId,
  areaName: areaName,
  videoUrl: sampleVideoUrl(draft.video),
  place: _placeOf(draft, cellId),
);

MapCell _cell(
  String id,
  String name,
  String areaName,
  int videoCount,
  List<_Draft> drafts,
) {
  final cellId = 'sample-$id';
  return MapCell(
    id: cellId,
    name: name,
    videoCount: videoCount,
    posts: [for (final draft in drafts) _post(draft, cellId, areaName)],
  );
}
