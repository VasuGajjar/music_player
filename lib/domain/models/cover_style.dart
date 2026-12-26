/// The app's drawn covers, used until (or in place of) real album art.
enum CoverStyle {
  lanterns,
  ferry,
  radio,
  storey,
  salt,
  bus,
  sunset,
  record;

  /// Picks a cover for something that has none, always the same for one [id].
  static CoverStyle forId(String id) {
    final sum = id.codeUnits.fold(0, (sum, unit) => (sum * 31 + unit) % 65521);
    return values[sum % values.length];
  }
}
