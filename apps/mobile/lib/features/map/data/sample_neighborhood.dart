import '../model/map_cell.dart';
import '../widgets/hex_geometry.dart';

/// 서버와 위치를 붙이기 전까지 지도에 보여줄 예시 데이터.
///
/// 내 칸에서 두 칸 거리까지 열아홉 칸이다. 실제 데이터가 들어오면 이 파일을 지운다.
final sampleNeighborhood = Neighborhood(
  areaName: '성수2가',
  cells: {
    HexOffset.center: _cell('center', '성수역', 86, const [
      CellPost(caption: '편의점 앞 고양이 또 왔어요', likes: 18),
      CellPost(caption: '퇴근길 하늘 좀 보세요', likes: 12),
      CellPost(caption: '마트 계란 세일 오늘까지래요', likes: 6),
      CellPost(caption: '김밥 진짜 맛있어요', likes: 9),
      CellPost(caption: '주차 단속 중이에요', likes: 3),
    ]),

    // 내 칸과 맞닿은 여섯 칸.
    HexOffset.northWest: _cell('nw', '서울숲', 128, const [
      CellPost(caption: '서울숲 벚꽃 거의 다 폈어요', likes: 35),
      CellPost(caption: '놀이터에 버스킹 왔어요', likes: 14),
      CellPost(caption: '물놀이터 오늘 열었어요', likes: 8),
    ]),
    HexOffset.northEast: _cell('ne', '연무장길', 12, const [
      CellPost(caption: '떡볶이집 웨이팅 길어요', likes: 6),
      CellPost(caption: '팝업 줄 한 시간이래요', likes: 4),
    ]),
    HexOffset.west: _cell('w', '응봉', 31, const [
      CellPost(caption: '공원 분수 켜졌어요', likes: 7),
    ]),
    HexOffset.east: _cell('e', '건대', 9, const [
      CellPost(caption: '빵집 소금빵 나왔어요', likes: 3),
    ]),
    HexOffset.southWest: _cell('sw', '뚝섬역', 5, const [
      CellPost(caption: '역 앞 붕어빵 나왔어요', likes: 4),
      CellPost(caption: '중고 의자 나눔 끝났어요', likes: 2),
    ]),
    HexOffset.southEast: _cell('se', '한강공원', 210, const [
      CellPost(caption: '노을 지금 미쳤어요', likes: 21),
      CellPost(caption: '푸드트럭 왔어요', likes: 16),
      CellPost(caption: '7시 한강 러닝 같이 하실 분', likes: 42),
      CellPost(caption: '자전거 대여소 줄 길어요', likes: 7),
    ]),

    // 바깥 칸 가운데 세로 폰 화면에 걸치는 여섯 칸.
    HexOffset.north: _cell('n', '왕십리', 64, const [
      CellPost(caption: '곱창골목 벌써 줄 서요', likes: 13),
      CellPost(caption: '역 광장에서 공연해요', likes: 5),
    ]),
    HexOffset.farNorthWest: _cell('fnw', '행당', 17, const [
      CellPost(caption: '시장 떡집 문 열었어요', likes: 4),
    ]),
    HexOffset.farNorthEast: _cell('fne', '화양', 22, const [
      CellPost(caption: '골목 벽화 새로 그렸어요', likes: 6),
    ]),
    HexOffset.south: _cell('s', '압구정', 47, const [
      CellPost(caption: '한강 건너편 야경 좋아요', likes: 15),
      CellPost(caption: '공원 산책로 한산해요', likes: 3),
    ]),
    HexOffset.farSouthWest: _cell('fsw', '옥수', 8, const [
      CellPost(caption: '나루터 바람 시원해요', likes: 2),
    ]),
    HexOffset.farSouthEast: _cell('fse', '청담', 26, const [
      CellPost(caption: '다리 위 노을 보러 오세요', likes: 9),
    ]),

    // 바깥 칸 가운데 세로 폰 화면 밖에 있는 여섯 칸. 더 넓은 화면에서만 보인다.
    const HexOffset(-1, -1): _cell('ww-n', '금호', 14, const [
      CellPost(caption: '언덕길 벚꽃 예뻐요', likes: 5),
    ]),
    const HexOffset(2, -1): _cell('ee-n', '구의', 11, const [
      CellPost(caption: '시장 통닭 냄새 나요', likes: 3),
    ]),
    const HexOffset(-2, 0): _cell('ww', '약수', 6, const [
      CellPost(caption: '약수터 물 나와요', likes: 1),
    ]),
    const HexOffset(2, 0): _cell('ee', '자양', 19, const [
      CellPost(caption: '뚝방길 자전거 많아요', likes: 4),
    ]),
    const HexOffset(-2, 1): _cell('ww-s', '한남', 33, const [
      CellPost(caption: '카페 테라스 자리 났어요', likes: 10),
    ]),
    const HexOffset(1, 1): _cell('ee-s', '잠실', 58, const [
      CellPost(caption: '야구장 응원 소리 들려요', likes: 17),
    ]),
  },
);

MapCell _cell(String id, String name, int videoCount, List<CellPost> posts) =>
    MapCell(id: 'sample-$id', name: name, videoCount: videoCount, posts: posts);
