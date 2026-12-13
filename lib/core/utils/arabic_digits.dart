/// Arabic-Indic digits, so a screen that mixes dates and counts does not mix
/// two numeral conventions in one line.
String arabicDigits(Object value) {
  const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .replaceAllMapped(RegExp(r'\d'), (match) => eastern[int.parse(match[0]!)]);
}
