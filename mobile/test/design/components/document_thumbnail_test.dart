// DoxoraDocumentThumbnail (P2-T8b): the paper, its size and outline, that it
// never mirrors, how it dims in the dark theme, and what it shows when there is
// no picture or the picture cannot be loaded.

import 'package:document_app/core/design/components/doxora_document_thumbnail.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// A marker at the start of the paper, to see whether anything mirrors: it is
/// at the start of the reading direction around it, so it would swap sides if
/// the paper took that direction.
Widget _page() => Align(
  alignment: AlignmentDirectional.centerStart,
  child: Container(width: 10, height: 10, color: DoxoraPalette.petrol700),
);

/// The thumbnail, given room to be its own size, as a row gives it.
Widget _paper([Widget? child]) => Align(
  alignment: Alignment.topLeft,
  child: DoxoraDocumentThumbnail(child: child),
);

/// An image that fails to load.
class _BrokenImage extends ImageProvider<_BrokenImage> {
  @override
  Future<_BrokenImage> obtainKey(ImageConfiguration configuration) =>
      Future.value(this);

  @override
  ImageStreamCompleter loadImage(
    _BrokenImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Future<ImageInfo>.error('no picture'));
}

void main() {
  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the paper (${mode.name})', () {
      testWidgets('48 by 64 dp, with the corners of the design', (
        tester,
      ) async {
        final shot = await shoot(tester, _paper(), mode: mode, width: 64);
        final paper = shot.boundsOf(
          mode == Brightness.dark
              ? Color.alphaBlend(
                  colors.overlayScrim.withValues(
                    alpha: DoxoraStateLayer.paperDimDark,
                  ),
                  DoxoraPalette.neutral0,
                )
              : DoxoraPalette.neutral0,
          tolerance: 3,
        )!;
        expect(paper.width, closeTo(DoxoraSizes.docThumbW - 2, 1));
        expect(paper.height, closeTo(DoxoraSizes.docThumbH - 2, 1));
        // The outline sits on the edge; the very corner is the screen.
        expect(shot.colorAt(0.3, 0.3), isNot(DoxoraPalette.neutral0));
        expect(shot.colorAt(DoxoraRadius.xs + 1, 0.4), colors.borderDefault);
      });
    });
  }

  testWidgets('the paper is lighter than the dark screen, but dimmed', (
    tester,
  ) async {
    final light = await shoot(tester, _paper(), width: 64);
    final dark = await shoot(
      tester,
      _paper(),
      mode: Brightness.dark,
      width: 64,
    );
    final lit = light.colorAt(24, 32);
    final dim = dark.colorAt(24, 32);
    expect(lit, DoxoraPalette.neutral0);
    expect(dim, isNot(lit));
    // 7% darker: the white channel is about 0.93.
    expect(dim.r, closeTo(1 - DoxoraStateLayer.paperDimDark, 0.03));
  });

  testWidgets('the raised shadow falls below the paper', (tester) async {
    final colors = colorsOf(Brightness.light);
    final shot = await shoot(tester, _paper(), width: 64);
    // Just under the paper the screen is a little darker than the canvas.
    expect(
      shot.colorAt(24, DoxoraSizes.docThumbH + 0.8),
      isNot(colors.bgCanvas),
    );
  });

  group('right to left', () {
    testWidgets('the picture is not mirrored', (tester) async {
      final marks = <Locale, double>{};
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await pumpThemed(tester, _paper(_page()), locale: locale, width: 64);
        final paper = tester.getRect(find.byType(DoxoraDocumentThumbnail));
        final mark = tester.getRect(find.byType(Container).last);
        marks[locale] = mark.left - paper.left;
      }
      expect(marks[const Locale('ar')], marks[const Locale('en')]);
    });

    testWidgets('the paper has the same size in both directions', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar'), Locale('tr')]) {
        await pumpThemed(tester, _paper(), locale: locale, width: 64);
        expect(
          tester.getSize(find.byType(DoxoraDocumentThumbnail)),
          const Size(DoxoraSizes.docThumbW, DoxoraSizes.docThumbH),
        );
      }
    });
  });

  group('what it shows', () {
    testWidgets('with no picture it shows the quiet file icon', (tester) async {
      await pumpThemed(tester, _paper(), width: 64);
      expect(find.byType(DoxoraIcon), findsOneWidget);
      expect(
        tester.getSize(find.byType(DoxoraIcon)),
        const Size.square(DoxoraSizes.rowIcon),
      );
    });

    testWidgets('a given picture replaces the icon', (tester) async {
      await pumpThemed(tester, _paper(_page()), width: 64);
      expect(find.byType(DoxoraIcon), findsNothing);
    });

    testWidgets('an image that cannot be loaded falls back to the icon', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: DoxoraDocumentThumbnail.image(_BrokenImage()),
        ),
        width: 64,
      );
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(DoxoraIcon), findsOneWidget);
    });

    testWidgets('a screen reader skips the picture', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, _paper(), width: 64);
      expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
      handle.dispose();
    });
  });
}
