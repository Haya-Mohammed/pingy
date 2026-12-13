int windowsOccurrenceId(int reminderId, DateTime due) {
  var hash = 0x811c9dc5;
  for (final code in '$reminderId:${due.millisecondsSinceEpoch}'.codeUnits) {
    hash = ((hash ^ code) * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
