import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The motion tokens, through the theme: `DoxoraMotionTheme.of(context).fast`.
///
/// A theme cannot see the phone's "Remove animations" setting, so [of] asks
/// the [MediaQuery] and returns a [DoxoraMotion] that already honours it.
@immutable
final class DoxoraMotionTheme extends ThemeExtension<DoxoraMotionTheme> {
  const DoxoraMotionTheme();

  /// The motion values for [context]: the token durations, or zero when the
  /// system asks for animations to be disabled.
  static DoxoraMotion of(BuildContext context) {
    final extension = Theme.of(context).extension<DoxoraMotionTheme>();
    assert(extension != null, 'The theme has no DoxoraMotionTheme.');
    return DoxoraMotion(reduced: MediaQuery.disableAnimationsOf(context));
  }

  @override
  DoxoraMotionTheme copyWith() => this;

  @override
  DoxoraMotionTheme lerp(DoxoraMotionTheme? other, double t) => this;
}

/// Durations, curves and waits, resolved for reduced motion.
///
/// The identity's rule (`motion.reducedMotion` in the token file): with
/// reduced motion the animation durations collapse to zero. State still
/// changes, so a duration of zero is still a valid duration. Curves, and the
/// waits and periods that are not animations (a snackbar stays on screen for
/// its time), are not changed.
final class DoxoraMotion {
  const DoxoraMotion({required this.reduced});

  /// Whether the system asked for animations to be disabled.
  final bool reduced;

  Duration _animation(Duration duration) => reduced ? Duration.zero : duration;

  // Animation durations: zero with reduced motion.
  Duration get instant => _animation(DoxoraDurations.instant);
  Duration get fast => _animation(DoxoraDurations.fast);
  Duration get base => _animation(DoxoraDurations.base);
  Duration get moderate => _animation(DoxoraDurations.moderate);
  Duration get slow => _animation(DoxoraDurations.slow);
  Duration get signature => _animation(DoxoraDurations.signature);

  // Curves.
  Cubic get standard => DoxoraEasing.standard;
  Cubic get enter => DoxoraEasing.enter;
  Cubic get exit => DoxoraEasing.exit;
  Cubic get settle => DoxoraEasing.settle;
  Cubic get lock => DoxoraEasing.lock;
  Cubic get linear => DoxoraEasing.linear;

  // Waits and periods: not animations, so never collapsed.
  Duration get captureHold => DoxoraTiming.captureHold;
  Duration get loaderDelay => DoxoraTiming.loaderDelay;
  Duration get pulsePeriod => DoxoraTiming.pulsePeriod;
  Duration get snackbar => DoxoraTiming.snackbar;
  Duration get stagger => DoxoraTiming.stagger;
  int get staggerMaxItems => DoxoraTiming.staggerMaxItems;
  int get skeletonPulses => DoxoraTiming.skeletonPulses;

  // How far (dp) and how much (scale) things move. They are not durations, so
  // reduced motion does not change them: a primitive that would move or scale
  // checks [reduced] and does not move at all.
  double get sharedAxisIn => DoxoraMotionDistance.sharedAxisIn;
  double get sharedAxisOut => DoxoraMotionDistance.sharedAxisOut;
  double get pressScale => DoxoraMotionDistance.pressScale;
  double get liftScale => DoxoraMotionDistance.liftScale;
  double get dialogScaleFrom => DoxoraMotionDistance.dialogScaleFrom;
  double get bannerSlide => DoxoraMotionDistance.bannerSlide;
  double get bannerIconFrom => DoxoraMotionDistance.bannerIconFrom;
  double get thumbFlightScale => DoxoraMotionDistance.thumbFlightScale;
  double get lockInset => DoxoraMotionDistance.lockInset;
  double get shakeAmplitude => DoxoraMotionDistance.shakeAmplitude;
  int get shakeCycles => DoxoraMotionDistance.shakeCycles;
}
