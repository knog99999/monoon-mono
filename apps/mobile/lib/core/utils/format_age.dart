/// 올린 지 얼마나 됐는지를 짧은 말로 바꾼다.
String formatAge(DateTime postedAt, {required DateTime now}) {
  final age = now.difference(postedAt);
  if (age.inMinutes < 1) return '방금';
  if (age.inHours < 1) return '${age.inMinutes}분 전';
  if (age.inDays < 1) return '${age.inHours}시간 전';
  return '${age.inDays}일 전';
}
