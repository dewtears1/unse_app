/// 받침 유무에 따라 조사를 고릅니다. 예: josa('사랑', '을', '를') → '사랑을'
String josa(String word, String withBatchim, String withoutBatchim) {
  if (word.isEmpty) return word + withoutBatchim;
  final code = word.codeUnitAt(word.length - 1);
  if (code < 0xAC00 || code > 0xD7A3) return word + withoutBatchim;
  final hasBatchim = (code - 0xAC00) % 28 != 0;
  return word + (hasBatchim ? withBatchim : withoutBatchim);
}
