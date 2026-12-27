import 'package:document_app/app/shell/shell_destinations.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The bottom navigation of a phone: three places, each an icon and a name,
/// the open one in a pill of light Petrol with a filled icon.
///
/// The bar is Material's `NavigationBar` (it brings the focus, the 48 dp
/// targets and what a screen reader hears: "Tab 1 of 3, selected"), dressed in
/// the colours, the type and the sizes of the token file. A hairline separates
/// it from the page. In right-to-left the places run from the right.
class ShellNavigationBar extends StatelessWidget {
  const ShellNavigationBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ShellDestination selected;
  final ValueChanged<ShellDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: colors.borderSubtle,
            width: DoxoraSizes.outlineWidth,
          ),
        ),
      ),
      child: NavigationBarTheme(
        data: _barTheme(context),
        child: NavigationBar(
          height: DoxoraSizes.navBar,
          selectedIndex: selected.index,
          animationDuration: motion.base,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) => onSelected(ShellDestination.values[i]),
          destinations: [
            for (final destination in ShellDestination.values)
              NavigationDestination(
                icon: DoxoraIcon(destination.icon),
                selectedIcon: DoxoraIcon(destination.icon, active: true),
                label: destination.label(l10n),
              ),
          ],
        ),
      ),
    );
  }
}

/// The navigation of a wide screen (600 dp and more): the same three places in
/// a column at the start of the screen, with the same dress.
class ShellNavigationRail extends StatelessWidget {
  const ShellNavigationRail({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ShellDestination selected;
  final ValueChanged<ShellDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(
          end: BorderSide(
            color: colors.borderSubtle,
            width: DoxoraSizes.outlineWidth,
          ),
        ),
      ),
      child: NavigationRail(
        selectedIndex: selected.index,
        onDestinationSelected: (i) => onSelected(ShellDestination.values[i]),
        labelType: NavigationRailLabelType.all,
        backgroundColor: colors.bgSurface,
        indicatorColor: colors.brandPrimaryContainer,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(
          color: colors.brandOnPrimaryContainer,
          size: DoxoraSizes.icon,
        ),
        unselectedIconTheme: IconThemeData(
          color: colors.textSecondary,
          size: DoxoraSizes.icon,
        ),
        selectedLabelTextStyle: styles.caption.copyWith(
          color: colors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: styles.caption.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        destinations: [
          for (final destination in ShellDestination.values)
            NavigationRailDestination(
              icon: DoxoraIcon(destination.icon),
              selectedIcon: DoxoraIcon(destination.icon, active: true),
              label: Text(destination.label(l10n)),
            ),
        ],
      ),
    );
  }
}

NavigationBarThemeData _barTheme(BuildContext context) {
  final colors = DoxoraColorsTheme.of(context);
  final styles = DoxoraTextTheme.of(context);
  return NavigationBarThemeData(
    backgroundColor: colors.bgSurface,
    surfaceTintColor: const Color(0x00000000),
    shadowColor: const Color(0x00000000),
    elevation: 0,
    indicatorColor: colors.brandPrimaryContainer,
    indicatorShape: const StadiumBorder(),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: DoxoraSizes.icon,
        color: states.contains(WidgetState.selected)
            ? colors.brandOnPrimaryContainer
            : colors.textSecondary,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? styles.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            )
          : styles.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
    ),
  );
}
