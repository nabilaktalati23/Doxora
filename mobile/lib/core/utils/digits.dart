/// [text] with the Arabic-Indic and Persian digits as 0 to 9.
String asciiDigits(String text) => String.fromCharCodes(
  text.runes.map((r) {
    if (r >= 0x0660 && r <= 0x0669) return r - 0x0660 + 0x30;
    if (r >= 0x06F0 && r <= 0x06F9) return r - 0x06F0 + 0x30;
    return r;
  }),
);
