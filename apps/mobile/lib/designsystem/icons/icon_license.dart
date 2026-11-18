import 'package:flutter/foundation.dart';

/// 라이선스 목록에 보이는 아이콘 세트의 이름.
const String iconLicenseName = 'Free Icon Pack 1800+ icons';

/// 아이콘의 출처와 고친 내용. CC BY 4.0이 요구하는 표시다.
///
/// 내용의 정본은 `assets/icons/README.md`다. 아이콘을 더하거나 고치면 함께 고친다.
const String iconLicenseNotice = '''
Free Icon Pack 1800+ icons
Leonid Tsvetkov
https://www.figma.com/community/file/886554014393250663/free-icon-pack-1800-icons

Creative Commons Attribution 4.0 International (CC BY 4.0)
https://creativecommons.org/licenses/by/4.0/

고친 내용: 색을 한 가지로 맞췄고, 채운 하트의 모서리를 다듬었다. 위치를 알 수 없음 아이콘은 이 세트의 위치 아이콘에 사선을 더해 만들었다.''';

/// 아이콘의 출처를 앱의 라이선스 목록에 올린다. 앱을 시작할 때 한 번 부른다.
void registerIconLicense() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks([
      iconLicenseName,
    ], iconLicenseNotice);
  });
}
