class AppRadius {
  const AppRadius._();

  static const sharp = 0.0;
  static const xxs = 2.0;
  static const xs = 2.0;
  static const s = 4.0;
  static const sm = 6.0;
  static const m = 10.0;
  static const ml = 16.0;
  static const lg = 24.0;
  static const xl = 36.0;
  static const round = 999.0;

  // Normalized Figma geometry. Existing aliases above remain compatible.
  static const r12 = 12.0;
  static const r14 = 14.0;
  static const r16 = 16.0;
  static const r18 = 18.0;
  static const r20 = 20.0;
  static const r22 = 22.0;
  static const r24 = 24.0;
  static const r26 = 26.0;
  static const r28 = 28.0;

  static const field = r16;
  static const checkbox = 7.0;
  static const search = r14;
  static const card = r22;
  static const media = r18;
  static const dialog = r22;
  static const navigation = r26;
  static const section = r28;
  // Very large CSS radii in Figma represent pills, not physical dimensions.
  static const pill = round;
}
