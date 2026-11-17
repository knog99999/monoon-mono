import '../model/map_cell.dart';
import '../widgets/hex_geometry.dart';

/// 서버와 위치를 붙이기 전까지 지도에 보여줄 예시 데이터.
///
/// 실제 데이터가 들어오면 이 파일을 지운다.
const sampleNeighborhood = Neighborhood(
  areaName: '성수2가',
  cells: {
    HexSlot.center: MapCell(
      id: 'sample-center',
      name: '성수역',
      videoCount: 86,
      posts: [
        CellPost(caption: '편의점 앞 고양이 또 왔어요', likes: 18),
        CellPost(caption: '퇴근길 하늘 좀 보세요', likes: 12),
        CellPost(caption: '마트 계란 세일 오늘까지래요', likes: 6),
        CellPost(caption: '김밥 진짜 맛있어요', likes: 9),
        CellPost(caption: '주차 단속 중이에요', likes: 3),
      ],
    ),
    HexSlot.northWest: MapCell(
      id: 'sample-nw',
      name: '서울숲',
      videoCount: 128,
      posts: [
        CellPost(caption: '서울숲 벚꽃 거의 다 폈어요', likes: 35),
        CellPost(caption: '놀이터에 버스킹 왔어요', likes: 14),
        CellPost(caption: '물놀이터 오늘 열었어요', likes: 8),
      ],
    ),
    HexSlot.northEast: MapCell(
      id: 'sample-ne',
      name: '연무장길',
      videoCount: 12,
      posts: [
        CellPost(caption: '떡볶이집 웨이팅 길어요', likes: 6),
        CellPost(caption: '팝업 줄 한 시간이래요', likes: 4),
      ],
    ),
    HexSlot.west: MapCell(
      id: 'sample-w',
      name: '응봉',
      videoCount: 31,
      posts: [CellPost(caption: '공원 분수 켜졌어요', likes: 7)],
    ),
    HexSlot.east: MapCell(
      id: 'sample-e',
      name: '건대',
      videoCount: 9,
      posts: [CellPost(caption: '빵집 소금빵 나왔어요', likes: 3)],
    ),
    HexSlot.southWest: MapCell(
      id: 'sample-sw',
      name: '뚝섬역',
      videoCount: 5,
      posts: [
        CellPost(caption: '역 앞 붕어빵 나왔어요', likes: 4),
        CellPost(caption: '중고 의자 나눔 끝났어요', likes: 2),
      ],
    ),
    HexSlot.southEast: MapCell(
      id: 'sample-se',
      name: '한강공원',
      videoCount: 210,
      posts: [
        CellPost(caption: '노을 지금 미쳤어요', likes: 21),
        CellPost(caption: '푸드트럭 왔어요', likes: 16),
        CellPost(caption: '7시 한강 러닝 같이 하실 분', likes: 42),
        CellPost(caption: '자전거 대여소 줄 길어요', likes: 7),
      ],
    ),
  },
);
