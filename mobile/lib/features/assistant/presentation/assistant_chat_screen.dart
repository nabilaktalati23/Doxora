import 'dart:async';

import 'package:document_app/core/design/components/doxora_collapsed_decoration.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/ocr/text_layout.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_controller.dart';
import 'package:document_app/features/assistant/presentation/assistant_icons.dart';
import 'package:document_app/features/assistant/presentation/assistant_mood.dart';
import 'package:document_app/features/assistant/presentation/assistant_motion.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/features/assistant/presentation/assistant_style.dart';
import 'package:document_app/features/assistant/presentation/assistant_text.dart';
import 'package:document_app/features/assistant/presentation/assistant_widgets.dart';
import 'package:document_app/features/documents/presentation/files_sheets.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// What the chat asks the screen that opened it to do when it closes.
enum AssistantChatExit {
  /// Go back to the robot and choose another document.
  changeDocument,
}

Future<void> _copyToClipboard(String text) =>
    Clipboard.setData(ClipboardData(text: text));

Future<void> _shareWithSystem(String text) async {
  await SharePlus.instance.share(ShareParams(text: text));
}

/// The conversation about the open document: the summary, the questions and the
/// answers, with the small robot at the top (the same character, in the mood of
/// the moment). It is opened by pressing the robot.
///
/// Every answer can be copied or shared; [copyText] and [shareText] do it (the
/// clipboard and the share sheet of the phone by default).
class AssistantChatScreen extends StatefulWidget {
  const AssistantChatScreen({
    super.key,
    required this.controller,
    this.copyText = _copyToClipboard,
    this.shareText = _shareWithSystem,
  });

  final AssistantController controller;
  final Future<void> Function(String text) copyText;
  final Future<void> Function(String text) shareText;

  @override
  State<AssistantChatScreen> createState() => _AssistantChatScreenState();
}

enum _Action { newChat, changeDocument }

class _AssistantChatScreenState extends State<AssistantChatScreen> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();
  late final AssistantMoodTracker _mood = AssistantMoodTracker(
    widget.controller,
  );
  int _shown = 0;

  AssistantController get _c => widget.controller;
  AppLocalizations get _l10n => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    _c.addListener(_follow);
    _focus.addListener(_refresh);
    _input.addListener(_refresh);
  }

  @override
  void dispose() {
    _c.removeListener(_follow);
    _focus.removeListener(_refresh);
    _input.removeListener(_refresh);
    _mood.dispose();
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  /// Keeps the newest line in view.
  void _follow() {
    final count = _c.messages.length + (_c.asking ? 1 : 0);
    if (count == _shown) return;
    _shown = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _c.asking) return;
    _input.clear();
    await _c.ask(text);
  }

  /// An idea to try: it goes into the box, nothing is sent until the person
  /// sends it.
  void _useExample(String text) {
    _input
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    _focus.requestFocus();
  }

  Future<void> _menu() async {
    final l10n = _l10n;
    final action = await showActionsSheet<_Action>(
      context,
      title: l10n.assistantTitle,
      actions: [
        SheetAction(
          _Action.newChat,
          l10n.assistantMenuNewChat,
          DoxoraIcons.plus,
        ),
        SheetAction(
          _Action.changeDocument,
          l10n.assistantMenuChangeDocument,
          DoxoraIcons.file,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.newChat:
        _c.newChat();
      case _Action.changeDocument:
        Navigator.of(context).pop(AssistantChatExit.changeDocument);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    return Scaffold(
      backgroundColor: style.canvas,
      body: AssistantBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([_c, _mood]),
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context),
                Expanded(child: _conversation(context)),
                _composer(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _status(RobotMood mood) => switch (mood) {
    RobotMood.thinking =>
      _c.slowWait ? _l10n.assistantServerWaking : _l10n.assistantThinking,
    RobotMood.responding => _l10n.assistantStatusAnswering,
    // The reason is in the card under the conversation.
    RobotMood.error => _l10n.filesActionFailed,
    RobotMood.idle || RobotMood.success => _l10n.assistantStatusReady,
  };

  AssistantTone _statusTone(RobotMood mood) => switch (mood) {
    RobotMood.thinking => AssistantTone.info,
    RobotMood.error => AssistantTone.error,
    RobotMood.idle ||
    RobotMood.responding ||
    RobotMood.success => AssistantTone.ok,
  };

  Widget _header(BuildContext context) {
    final styles = DoxoraTextTheme.of(context);
    final style = AssistantStyle.of(context);
    final mood = _mood.mood;
    return Container(
      constraints: const BoxConstraints(minHeight: DoxoraSizes.appBar),
      padding: const EdgeInsetsDirectional.fromSTEB(
        DoxoraSpacing.s2,
        DoxoraSpacing.s1,
        DoxoraSpacing.s2,
        DoxoraSpacing.s2,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: style.border)),
      ),
      child: Row(
        children: [
          DoxoraIconButton(
            icon: DoxoraIcons.back,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: DoxoraSpacing.s1),
          AssistantRobot(
            mood: mood,
            size: 52,
            semanticLabel: _l10n.assistantRobotLabel,
          ),
          const SizedBox(width: DoxoraSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _c.document?.title ?? _l10n.assistantTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.labelLarge.copyWith(color: style.ink),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AssistantStatusPill(
                    tone: _statusTone(mood),
                    label: _status(mood),
                    alive:
                        mood == RobotMood.thinking ||
                        mood == RobotMood.responding,
                    maxLines: 2,
                    bare: true,
                  ),
                ),
              ],
            ),
          ),
          DoxoraIconButton(
            icon: DoxoraIcons.more,
            semanticLabel: _l10n.filesMoreOptions,
            onPressed: _menu,
          ),
        ],
      ),
    );
  }

  Widget _conversation(BuildContext context) {
    final l10n = _l10n;
    final text = _c.documentText;
    final messages = _c.messages;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(
        DoxoraSpacing.s4,
        DoxoraSpacing.s4,
        DoxoraSpacing.s4,
        DoxoraSpacing.s6,
      ),
      children: [
        if (text != null && text.truncated)
          Padding(
            padding: const EdgeInsets.only(bottom: DoxoraSpacing.s3),
            child: AssistantNotice(
              tone: AssistantTone.warning,
              icon: DoxoraIcons.alert,
              title: l10n.assistantTruncated(text.pages),
            ),
          ),
        DoxoraAppear(child: _summaryCard(context, _c.summary ?? '')),
        if (messages.isEmpty && !_c.asking)
          DoxoraAppear(
            delay: const Duration(milliseconds: 260),
            child: _emptyState(context),
          ),
        for (var i = 0; i < messages.length; i++)
          DoxoraAppear(
            key: ValueKey<int>(i),
            rise: 14,
            child: _message(context, messages[i]),
          ),
        if (_c.asking)
          DoxoraAppear(
            key: const ValueKey<String>('typing'),
            rise: 10,
            child: _typing(context),
          ),
        if (_c.canRetryAsk)
          DoxoraAppear(
            key: const ValueKey<String>('retry'),
            rise: 10,
            child: Padding(
              padding: const EdgeInsets.only(top: DoxoraSpacing.s3),
              child: _retryCard(context),
            ),
          ),
      ],
    );
  }

  // ---- the summary ---------------------------------------------------------

  Widget _summaryCard(BuildContext context, String summary) {
    final l10n = _l10n;
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final plain = plainAnswer(summary);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: style.card(radius: DoxoraRadius.xl - 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(
              DoxoraSpacing.s4,
              DoxoraSpacing.s3,
              DoxoraSpacing.s2,
              DoxoraSpacing.s3,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  style.petrolSoft,
                  style.petrolSoft.withValues(alpha: style.dark ? 0.04 : 0.25),
                ],
              ),
            ),
            child: Row(
              children: [
                AssistantIconTile(
                  icon: AssistantIcons.sparkles,
                  size: 32,
                  iconSize: 19,
                  radius: 11,
                  gradient: style.primaryGradient,
                  foreground: Colors.white,
                ),
                const SizedBox(width: DoxoraSpacing.s3),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.assistantSummaryTitle,
                      style: styles.labelLarge.copyWith(color: style.petrolInk),
                    ),
                  ),
                ),
                _CopyAction(
                  label: l10n.assistantActionCopy,
                  doneLabel: l10n.assistantActionCopied,
                  onCopy: () => widget.copyText(plain),
                ),
                _MiniAction(
                  icon: DoxoraIcons.share,
                  label: l10n.filesActionShare,
                  onPressed: () => widget.shareText(plain),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(DoxoraSpacing.s4),
            child: _paragraphs(
              summary,
              styles.reading.copyWith(color: style.ink),
            ),
          ),
        ],
      ),
    );
  }

  /// A text, a paragraph at a time, each in the direction of its own letters.
  Widget _paragraphs(String text, TextStyle style) {
    final paragraphs = splitParagraphs(plainAnswer(text));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < paragraphs.length; i++)
          Padding(
            padding: EdgeInsets.only(
              bottom: i == paragraphs.length - 1 ? 0 : DoxoraSpacing.s2,
            ),
            child: Directionality(
              textDirection: paragraphs[i].direction,
              child: SelectableText(paragraphs[i].text, style: style),
            ),
          ),
      ],
    );
  }

  // ---- the questions and the answers --------------------------------------

  Widget _message(BuildContext context, AssistantMessage m) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final mine = m.role == AssistantRole.user;
    final width = MediaQuery.sizeOf(context).width * 0.86;
    const big = Radius.circular(20);
    const small = Radius.circular(6);
    if (mine) {
      return Padding(
        padding: const EdgeInsets.only(top: DoxoraSpacing.s3),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Container(
            constraints: BoxConstraints(maxWidth: width),
            padding: const EdgeInsets.symmetric(
              horizontal: DoxoraSpacing.s4,
              vertical: DoxoraSpacing.s3,
            ),
            decoration: BoxDecoration(
              gradient: style.primaryGradient,
              borderRadius: const BorderRadiusDirectional.only(
                topStart: big,
                topEnd: big,
                bottomStart: big,
                bottomEnd: small,
              ),
              boxShadow: style.liftShadow,
              border: m.failed
                  ? Border.all(color: style.colors.errorSolid, width: 2)
                  : null,
            ),
            child: _paragraphs(
              m.text,
              styles.body.copyWith(color: Colors.white),
            ),
          ),
        ),
      );
    }
    final plain = plainAnswer(m.text);
    return Padding(
      padding: const EdgeInsets.only(top: DoxoraSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _avatar(style),
          const SizedBox(width: DoxoraSpacing.s2),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width - 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DoxoraSpacing.s4,
                      vertical: DoxoraSpacing.s3,
                    ),
                    decoration: BoxDecoration(
                      color: style.surface,
                      borderRadius: const BorderRadiusDirectional.only(
                        topStart: small,
                        topEnd: big,
                        bottomStart: big,
                        bottomEnd: big,
                      ),
                      border: Border.all(color: style.border),
                      boxShadow: style.cardShadow,
                    ),
                    child: _paragraphs(
                      m.text,
                      styles.body.copyWith(color: style.ink),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CopyAction(
                        label: _l10n.assistantActionCopy,
                        doneLabel: _l10n.assistantActionCopied,
                        onCopy: () => widget.copyText(plain),
                      ),
                      _MiniAction(
                        icon: DoxoraIcons.share,
                        label: _l10n.filesActionShare,
                        onPressed: () => widget.shareText(plain),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(AssistantStyle style) => AssistantIconTile(
    icon: AssistantIcons.sparkles,
    size: 32,
    iconSize: 18,
    radius: 11,
    gradient: style.primaryGradient,
    foreground: Colors.white,
  );

  /// The assistant is writing: three dots that rise in turn.
  Widget _typing(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DoxoraSpacing.s3),
      child: Semantics(
        liveRegion: true,
        label: _l10n.assistantTypingLabel,
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _avatar(style),
            const SizedBox(width: DoxoraSpacing.s2),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: DoxoraSpacing.s4,
                  vertical: DoxoraSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: style.surface,
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(6),
                    topEnd: Radius.circular(20),
                    bottomStart: Radius.circular(20),
                    bottomEnd: Radius.circular(20),
                  ),
                  border: Border.all(color: style.border),
                  boxShadow: style.cardShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AssistantTypingDots(color: style.petrolInk),
                    if (_c.slowWait) ...[
                      const SizedBox(height: DoxoraSpacing.s2),
                      Text(
                        _l10n.assistantServerWaking,
                        style: styles.caption.copyWith(
                          color: style.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The question that failed, why, and the way to ask it again.
  Widget _retryCard(BuildContext context) {
    final l10n = _l10n;
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final problem = _c.askProblem ?? AssistantProblem.server;
    final kind = assistantProblemKind(problem);
    final tone = style.tone(kind.tone);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(DoxoraSpacing.s3),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(DoxoraRadius.lg),
          border: Border.all(color: tone.accent.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AssistantIconTile(
                  icon: kind.icon,
                  size: 40,
                  iconSize: 22,
                  radius: 14,
                  background: tone.accent.withValues(alpha: 0.18),
                  foreground: tone.accent,
                ),
                const SizedBox(width: DoxoraSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assistantProblemHeading(l10n, kind),
                        style: styles.labelLarge.copyWith(color: tone.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        assistantProblemText(l10n, problem),
                        style: styles.bodySmall.copyWith(color: tone.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: DoxoraSpacing.s3),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AssistantPrimaryButton(
                label: l10n.filesRetry,
                icon: AssistantIcons.refresh,
                turnIcon: true,
                expand: false,
                compact: true,
                onPressed: _c.retryAsk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- nothing asked yet ---------------------------------------------------

  Widget _emptyState(BuildContext context) {
    final l10n = _l10n;
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final examples = [
      l10n.assistantExample1,
      l10n.assistantExample2,
      l10n.assistantExample3,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: DoxoraSpacing.s6),
      child: Column(
        children: [
          AssistantIconTile(
            icon: AssistantIcons.chat,
            size: 56,
            iconSize: 28,
            radius: 20,
            background: style.petrolSoft,
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          Text(
            l10n.assistantEmptyTitle,
            textAlign: TextAlign.center,
            style: styles.headline.copyWith(color: style.ink),
          ),
          const SizedBox(height: DoxoraSpacing.s1),
          Text(
            l10n.assistantEmptyHint,
            textAlign: TextAlign.center,
            style: styles.bodySmall.copyWith(color: style.textSecondary),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: DoxoraSpacing.s2,
            runSpacing: DoxoraSpacing.s2,
            children: [
              for (var i = 0; i < examples.length; i++)
                DoxoraAppear(
                  delay: Duration(milliseconds: 120 + 90 * i),
                  rise: 10,
                  child: _ExampleChip(
                    text: examples[i],
                    onTap: () => _useExample(examples[i]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- the box to write in -------------------------------------------------

  Widget _composer(BuildContext context) {
    final l10n = _l10n;
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final ready = _input.text.trim().isNotEmpty && !_c.asking;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DoxoraSpacing.s3,
        DoxoraSpacing.s2,
        DoxoraSpacing.s3,
        DoxoraSpacing.s3,
      ),
      child: AnimatedContainer(
        duration: motion.base,
        curve: motion.standard,
        padding: const EdgeInsetsDirectional.fromSTEB(
          DoxoraSpacing.s5,
          DoxoraSpacing.s1,
          DoxoraSpacing.s1,
          DoxoraSpacing.s1,
        ),
        decoration: BoxDecoration(
          color: style.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: _focus.hasFocus ? style.petrol : style.border,
            width: _focus.hasFocus ? 1.6 : 1,
          ),
          boxShadow: style.cardShadow,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey<String>('assistantComposer'),
                controller: _input,
                focusNode: _focus,
                enabled: !_c.asking,
                maxLines: 1,
                // The service takes 4,000 characters, and an Arabic letter with
                // its marks is several of them.
                inputFormatters: [LengthLimitingTextInputFormatter(2000)],
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                cursorColor: style.petrolInk,
                style: styles.body.copyWith(color: style.ink),
                decoration: doxoraCollapsedDecoration(
                  hint: l10n.assistantComposerHint,
                  hintStyle: styles.body.copyWith(color: style.textTertiary),
                ),
              ),
            ),
            const SizedBox(width: DoxoraSpacing.s2),
            _SendButton(
              label: l10n.assistantSend,
              ready: ready,
              onPressed: _c.asking ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}

/// The round send button: grey while there is nothing to send, Petrol with a
/// small pop when there is, and it gives way under the finger.
class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.label,
    required this.ready,
    required this.onPressed,
  });

  final String label;
  final bool ready;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final motion = DoxoraMotionTheme.of(context);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: DoxoraPressFeedback(
          enabled: onPressed != null,
          child: AnimatedScale(
            scale: ready ? 1 : 0.92,
            duration: motion.base,
            curve: motion.settle,
            child: AnimatedContainer(
              duration: motion.base,
              curve: motion.standard,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: ready ? style.primaryGradient : null,
                color: ready ? null : style.surfaceStrong,
                boxShadow: ready ? style.liftShadow : null,
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  splashColor: Colors.white.withValues(alpha: 0.2),
                  child: Center(
                    child: AnimatedSlide(
                      duration: motion.base,
                      curve: motion.settle,
                      // The plane leans forward when there is something to send.
                      offset: ready ? Offset.zero : const Offset(-0.06, 0.06),
                      child: DoxoraIcon(
                        AssistantIcons.send,
                        size: 22,
                        color: ready ? Colors.white : style.textTertiary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small round action on a text: its icon changes colour on press and it
/// gives way under the finger.
class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final DoxoraIconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final motion = DoxoraMotionTheme.of(context);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: DoxoraPressFeedback(
          child: InkResponse(
            onTap: onPressed,
            radius: 22,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: AnimatedSwitcher(
                  duration: motion.base,
                  switchInCurve: motion.settle,
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: DoxoraIcon(
                    icon,
                    key: ValueKey<String>(icon.name),
                    size: 19,
                    color: color ?? style.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Copy: the icon becomes a tick for a moment so that the person knows it worked.
class _CopyAction extends StatefulWidget {
  const _CopyAction({
    required this.label,
    required this.doneLabel,
    required this.onCopy,
  });

  final String label;
  final String doneLabel;
  final Future<void> Function() onCopy;

  @override
  State<_CopyAction> createState() => _CopyActionState();
}

class _CopyActionState extends State<_CopyAction> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await widget.onCopy();
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    return _MiniAction(
      icon: _copied ? DoxoraIcons.check : DoxoraIcons.copy,
      label: _copied ? widget.doneLabel : widget.label,
      color: _copied ? style.petrolInk : null,
      onPressed: _copy,
    );
  }
}

/// An idea for a question: tapping it puts it in the box.
class _ExampleChip extends StatelessWidget {
  const _ExampleChip({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final radius = BorderRadius.circular(DoxoraRadius.full);
    return DoxoraPressFeedback(
      child: Semantics(
        button: true,
        label: text,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: style.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: style.petrol.withValues(alpha: 0.35)),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                DoxoraSpacing.s3,
                DoxoraSpacing.s2,
                DoxoraSpacing.s4,
                DoxoraSpacing.s2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DoxoraIcon(
                    AssistantIcons.sparkles,
                    size: 16,
                    color: style.amber,
                  ),
                  const SizedBox(width: DoxoraSpacing.s2),
                  Flexible(
                    child: Text(
                      text,
                      style: styles.label.copyWith(color: style.petrolInk),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
