// A sheet of the Doxora icon set for looking at it on a real phone. A developer
// tool, not part of the app: nothing imports it and it adds no screen.
//
//   flutter run -t tool/icon_check.dart -d <device>
//
// It shows the 48 icons with their names, the three sizes of the token file,
// the active state, the colours of the identity, the icons that mirror in right
// to left, and the four Material icons the app uses today next to their
// Doxora counterparts. It uses the theme of the app, light or dark like the
// phone.
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const IconCheckApp());

class IconCheckApp extends StatelessWidget {
  const IconCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    const locale = Locale('en');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: DoxoraTheme.light(locale),
      darkTheme: DoxoraTheme.dark(locale),
      home: const _Sheet(),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).brightness == Brightness.dark
        ? DoxoraColors.dark
        : DoxoraColors.light;
    final text = DoxoraTextStyles(arabic: false);
    TextStyle quiet(TextStyle s) => s.copyWith(color: colors.textSecondary);

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(
        top: DoxoraSpacing.s6,
        bottom: DoxoraSpacing.s2,
      ),
      child: Text(
        label,
        style: text.title.copyWith(color: colors.brandPrimary),
      ),
    );

    Widget labelled(Widget icon, String name) => SizedBox(
      width: 72,
      child: Column(
        children: [
          icon,
          const SizedBox(height: DoxoraSpacing.s1),
          Text(
            name,
            style: quiet(text.caption),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    Widget row(List<Widget> children) => Wrap(
      spacing: DoxoraSpacing.s2,
      runSpacing: DoxoraSpacing.s3,
      children: children,
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DoxoraSizes.gutter),
          children: [
            Text(
              'Doxora icons',
              style: text.display.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: DoxoraSpacing.s1),
            Text(
              '${DoxoraIcons.values.length} icons, drawn from the approved design. No package, no font.',
              style: quiet(text.bodySmall),
            ),
            heading('All, at 24 dp'),
            row([
              for (final icon in DoxoraIcons.values)
                labelled(DoxoraIcon(icon), icon.name),
            ]),
            heading('Sizes: 20, 24 and 28 dp'),
            row([
              for (final icon in [
                DoxoraIcons.scan,
                DoxoraIcons.gear,
                DoxoraIcons.checkCircle,
                DoxoraIcons.search,
              ])
                for (final size in [
                  DoxoraSizes.iconSmall,
                  DoxoraSizes.icon,
                  DoxoraSizes.iconLarge,
                ])
                  labelled(
                    DoxoraIcon(icon, size: size),
                    '${icon.name} ${size.round()}',
                  ),
            ]),
            heading('Active: only these four fill'),
            row([
              for (final icon in [
                DoxoraIcons.home,
                DoxoraIcons.tools,
                DoxoraIcons.folder,
                DoxoraIcons.lock,
              ]) ...[
                labelled(DoxoraIcon(icon), '${icon.name} idle'),
                labelled(
                  DoxoraIcon(icon, active: true, color: colors.brandPrimary),
                  '${icon.name} active',
                ),
              ],
              labelled(
                DoxoraIcon(DoxoraIcons.search, active: true),
                'search active',
              ),
            ]),
            heading('Colours of the identity'),
            row([
              labelled(
                DoxoraIcon(DoxoraIcons.scan, color: colors.brandPrimary),
                'primary',
              ),
              labelled(
                DoxoraIcon(DoxoraIcons.scan, color: colors.accentMarkerInk),
                'amber ink',
              ),
              labelled(
                DoxoraIcon(DoxoraIcons.scan, color: colors.textSecondary),
                'secondary',
              ),
              labelled(
                DoxoraIcon(DoxoraIcons.alert, color: colors.warningSolid),
                'warning',
              ),
              labelled(
                DoxoraIcon(DoxoraIcons.alert, color: colors.errorSolid),
                'error',
              ),
              labelled(
                DoxoraIcon(DoxoraIcons.checkCircle, color: colors.successSolid),
                'success',
              ),
            ]),
            heading('Right to left: back and chev mirror'),
            for (final direction in [TextDirection.ltr, TextDirection.rtl])
              Directionality(
                textDirection: direction,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: DoxoraSpacing.s2),
                  child: row([
                    labelled(DoxoraIcon(DoxoraIcons.back), direction.name),
                    labelled(DoxoraIcon(DoxoraIcons.chev), direction.name),
                    labelled(DoxoraIcon(DoxoraIcons.edit), 'edit'),
                    labelled(DoxoraIcon(DoxoraIcons.share), 'share'),
                  ]),
                ),
              ),
            heading('Today in the app, and the Doxora icon'),
            row([
              labelled(const Icon(Icons.settings), 'Material'),
              labelled(DoxoraIcon(DoxoraIcons.gear), 'gear'),
              labelled(const Icon(Icons.language), 'Material'),
              labelled(DoxoraIcon(DoxoraIcons.globe), 'globe'),
              labelled(const Icon(Icons.check), 'Material'),
              labelled(DoxoraIcon(DoxoraIcons.check), 'check'),
              labelled(const Icon(Icons.brightness_6), 'Material'),
              labelled(DoxoraIcon(DoxoraIcons.adjust), 'adjust'),
            ]),
            const SizedBox(height: DoxoraSpacing.s10),
          ],
        ),
      ),
    );
  }
}
