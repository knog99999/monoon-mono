import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:monoon/core/navigation/routes.dart';
import 'package:monoon/features/viewing/screens/cell_screen.dart';
import 'package:monoon/features/viewing/screens/person_screen.dart';

/// 앱의 경로 표. [home]은 하단 탭을 만든다.
///
/// 칸의 영상은 하단 탭의 하위 경로다. 그래서 밖에서 칸의 영상으로 바로 들어와도
/// 그 아래에 하단 탭이 놓이고, 닫으면 지도로 돌아온다.
///
/// 경로 표의 정본은 `docs/architecture/mobile.md`의 "화면 이동"이다.
/// 위치 확인 가드는 경로가 아니라 모든 경로 위에 씌운다(`app.dart`).
GoRouter buildAppRouter({required WidgetBuilder home}) => GoRouter(
  routes: [
    GoRoute(
      path: Routes.home,
      builder: (context, state) => home(context),
      routes: [
        GoRoute(
          path: Routes.cellChild,
          builder: (context, state) =>
              CellScreen(cellId: state.pathParameters['cellId']!),
        ),
        GoRoute(
          path: Routes.personChild,
          builder: (context, state) => PersonScreen(
            authorId: state.pathParameters['authorId']!,
            videoId: state.uri.queryParameters['video'],
            showComments: state.uri.queryParameters['comments'] == '1',
          ),
        ),
      ],
    ),
  ],
);
