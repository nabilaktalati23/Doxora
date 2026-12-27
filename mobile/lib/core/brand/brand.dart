import 'package:material_ui/material_ui.dart';

/// The product name. It is never translated and never stored in the ARB files.
const String kBrandName = 'Doxora';

/// Draws [kBrandName] left to right, whatever the interface language is.
class BrandName extends StatelessWidget {
  const BrandName({super.key, this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(kBrandName, style: style),
    );
  }
}
