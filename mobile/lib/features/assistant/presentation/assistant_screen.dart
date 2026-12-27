import 'dart:math' as math;

import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_success_mark.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_routes.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/assistant/data/assistant_server_store.dart';
import 'package:document_app/features/assistant/data/server_address.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_chat_screen.dart';
import 'package:document_app/features/assistant/presentation/assistant_controller.dart';
import 'package:document_app/features/assistant/presentation/assistant_hero.dart';
import 'package:document_app/features/assistant/presentation/assistant_icons.dart';
import 'package:document_app/features/assistant/presentation/assistant_mood.dart';
import 'package:document_app/features/assistant/presentation/assistant_style.dart';
import 'package:document_app/features/assistant/presentation/assistant_text.dart';
import 'package:document_app/features/assistant/presentation/assistant_widgets.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/files_sheets.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The document assistant: a friendly robot in the middle of the screen. Choose
/// a document, agree to send its text, and the robot reads it and writes the
/// summary (it thinks while it works, and the steps show how far it is); then
/// press the robot, or the button, to open the chat and ask questions. Each
/// moment has its own look: the start, the work, the success, and the trouble
/// (a lost connection, a broken server, a missing code and an unusable document
/// all look different). An online feature; the rest of the app does not need the
/// internet.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({
    super.key,
    required this.controller,
    required this.pickDocument,
    required this.serverStore,
  });

  final AssistantController controller;

  /// Asks the person which document of the library; null if none was chosen.
  final Future<Document?> Function(BuildContext context) pickDocument;

  final AssistantServerStore serverStore;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

enum _Action { changeDocument, server }

class _AssistantScreenState extends State<AssistantScreen> {
  late final AssistantMoodTracker _mood = AssistantMoodTracker(
    widget.controller,
  );

  AssistantController get _c => widget.controller;
  AppLocalizations get _l10n => AppLocalizations.of(context);

  /// The host the assistant talks to, and whether an access code is set, for the
  /// person to see (a wrong or empty address is the commonest reason it fails).
  String _host = '';
  bool _hasCode = false;

  @override
  void initState() {
    super.initState();
    _c.checkServer();
    _refreshServer();
  }

  Future<void> _refreshServer() async {
    final address = parseServerAddress(await widget.serverStore.read());
    final code = (await widget.serverStore.readCode()).trim();
    if (!mounted) return;
    setState(() {
      _host = address?.host ?? '';
      _hasCode = code.isNotEmpty;
    });
  }

  @override
  void dispose() {
    _mood.dispose();
    super.dispose();
  }

  // The flow: choose, agree, read, summarize.

  Future<void> _choose() async {
    final document = await widget.pickDocument(context);
    if (document == null || !mounted) return;
    _c.selectDocument(document);
    await _agreeAndBegin();
  }

  Future<void> _agreeAndBegin() async {
    // A server address that cannot be used is fixed before anything else.
    var address = parseServerAddress(await widget.serverStore.read());
    if (address == null) {
      if (!mounted) return;
      await _editServer();
      address = parseServerAddress(await widget.serverStore.read());
      if (address == null || !mounted) {
        _c.changeDocument();
        return;
      }
    }
    if (!mounted) return;
    final agreed = await _askConsent(address.host);
    if (!agreed || !mounted) {
      _c.changeDocument();
      return;
    }
    _c.grantConsent();
    await _c.begin();
  }

  /// Says what is sent and where. Nothing leaves the phone without a yes.
  Future<bool> _askConsent(String host) async {
    final l10n = _l10n;
    final colors = DoxoraColorsTheme.of(context);
    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: colors.overlayScrim,
      pageBuilder: (dialogContext, _, _) => DoxoraDialog(
        title: l10n.assistantConsentTitle,
        message: l10n.assistantConsentMessage(
          _c.document?.title ?? '',
          assistantServiceName,
          host,
        ),
        confirmLabel: l10n.assistantSend,
        cancelLabel: l10n.actionCancel,
        destructive: false,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
        onCancel: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    return result ?? false;
  }

  Future<void> _editServer() async {
    final address = await widget.serverStore.read();
    final code = await widget.serverStore.readCode();
    if (!mounted) return;
    final saved = await showDoxoraBottomSheet<(String, String)>(
      context,
      title: _l10n.assistantMenuServer,
      builder: (_) => _ServerForm(initialAddress: address, initialCode: code),
    );
    if (saved != null) {
      await widget.serverStore.write(saved.$1);
      await widget.serverStore.writeCode(saved.$2);
      await _refreshServer();
      await _c.checkServer();
    }
  }

  Future<void> _retry() async {
    if (_c.problem == AssistantProblem.badAddress ||
        _c.problem == AssistantProblem.unauthorized) {
      await _editServer();
      if (!mounted) return;
    }
    await _c.begin();
  }

  Future<void> _openChat() async {
    final exit = await Navigator.of(context).push<AssistantChatExit>(
      DoxoraRoutes.rise<AssistantChatExit>(
        (_) => AssistantChatScreen(controller: _c),
      ),
    );
    if (exit == AssistantChatExit.changeDocument && mounted) {
      _c.changeDocument();
      await _choose();
    }
  }

  /// A press on the robot: choose a document when there is none, open the chat
  /// when the document is ready, nothing while it is being read.
  VoidCallback? get _robotPress => switch (_c.stage) {
    AssistantStage.start => _choose,
    AssistantStage.chat => _openChat,
    _ => null,
  };

  Future<void> _menu() async {
    final l10n = _l10n;
    final action = await showActionsSheet<_Action>(
      context,
      title: l10n.assistantTitle,
      actions: [
        if (_c.document != null)
          SheetAction(
            _Action.changeDocument,
            l10n.assistantMenuChangeDocument,
            DoxoraIcons.file,
          ),
        SheetAction(
          _Action.server,
          l10n.assistantMenuServer,
          DoxoraIcons.globe,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.changeDocument:
        _c.changeDocument();
        await _choose();
      case _Action.server:
        await _editServer();
    }
  }

  // The screen.

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Scaffold(
      backgroundColor: style.canvas,
      body: AssistantBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([_c, _mood]),
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  constraints: const BoxConstraints(
                    minHeight: DoxoraSizes.appBar,
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: DoxoraSpacing.s2,
                  ),
                  child: Row(
                    children: [
                      DoxoraIconButton(
                        icon: DoxoraIcons.back,
                        semanticLabel: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: DoxoraSpacing.s1),
                      AssistantIconTile(
                        icon: AssistantIcons.sparkles,
                        size: 30,
                        iconSize: 18,
                        radius: 10,
                        gradient: style.primaryGradient,
                        foreground: Colors.white,
                      ),
                      const SizedBox(width: DoxoraSpacing.s3),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            _l10n.assistantTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: styles.headline.copyWith(color: style.ink),
                          ),
                        ),
                      ),
                      DoxoraIconButton(
                        icon: DoxoraIcons.more,
                        semanticLabel: _l10n.filesMoreOptions,
                        onPressed: _menu,
                      ),
                    ],
                  ),
                ),
                Expanded(child: _stage(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The robot, then what the moment needs under it.
  Widget _stage(BuildContext context) {
    final l10n = _l10n;
    final press = _robotPress;
    return LayoutBuilder(
      builder: (context, box) {
        // The robot is as large as the screen can spare, leaving room under it
        // for the action to be seen without scrolling.
        final size = math.max(
          108.0,
          math.min(170.0, math.min(box.maxWidth * 0.40, box.maxHeight * 0.235)),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: DoxoraSpacing.s4,
            vertical: DoxoraSpacing.s2,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, box.maxHeight - 2 * DoxoraSpacing.s2),
            ),
            // Top aligned, so that the robot stays where it is while the
            // moments change under it.
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: AssistantHero(
                        mood: _mood.mood,
                        size: size,
                        onTap: press,
                        semanticLabel: l10n.assistantRobotLabel,
                        semanticHint: press == null
                            ? null
                            : _c.stage == AssistantStage.start
                            ? l10n.assistantRobotHintChoose
                            : l10n.assistantRobotHintChat,
                      ),
                    ),
                    const SizedBox(height: DoxoraSpacing.s2),
                    // Each moment arrives in its own time: the old one leaves
                    // while the new one fades up under the robot.
                    DoxoraStateSwitcher(
                      child: KeyedSubtree(
                        key: ValueKey<Object>(
                          _c.stage == AssistantStage.failed
                              ? 'failed:${_c.problem}'
                              : _c.stage,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _below(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String? get _badge => _c.document?.kind == DocumentKind.pdf ? 'PDF' : null;

  Widget _documentCard({Widget? trailing}) => AssistantDocumentCard(
    title: _c.document?.title ?? '',
    badge: _badge,
    trailing: trailing,
  );

  List<Widget> _below(BuildContext context) {
    final l10n = _l10n;
    final style = AssistantStyle.of(context);
    final labels = [
      l10n.assistantStepRead,
      l10n.assistantStepAnalyze,
      l10n.assistantStepReady,
    ];
    switch (_c.stage) {
      case AssistantStage.start:
        return [
          _title(context, l10n.assistantStartTitle),
          const SizedBox(height: DoxoraSpacing.s2),
          _message(context, l10n.assistantStartMessage),
          const SizedBox(height: DoxoraSpacing.s5),
          DoxoraAppear(
            delay: const Duration(milliseconds: 80),
            child: AssistantUploadCard(
              hint: l10n.assistantUploadHint,
              onTap: _choose,
              child: AssistantPrimaryButton(
                label: l10n.assistantChooseDocument,
                icon: DoxoraIcons.file,
                onPressed: _choose,
              ),
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          _serverStatus(context),
          const SizedBox(height: DoxoraSpacing.s3),
          _onlineNote(context),
          const SizedBox(height: DoxoraSpacing.s2),
        ];
      case AssistantStage.preparing:
        final total = _c.totalPages;
        return [
          DoxoraAppear(child: _documentCard()),
          const SizedBox(height: DoxoraSpacing.s3),
          DoxoraAppear(
            delay: const Duration(milliseconds: 90),
            child: _workCard(
              context,
              AssistantStepper(labels: labels, current: 0),
              AssistantProgressBar(
                value: total == 0 ? null : _c.donePages / total,
                label: _c.cancelling
                    ? l10n.ocrStopping
                    : total == 0
                    ? l10n.ocrPreparing
                    : l10n.ocrReadingPage(
                        (_c.donePages + 1).clamp(1, total),
                        total,
                      ),
                cancelLabel: _c.cancelling ? null : l10n.actionCancel,
                onCancel: _c.cancelling ? null : _c.cancel,
              ),
            ),
          ),
        ];
      case AssistantStage.summarizing:
        return [
          _documentCard(),
          const SizedBox(height: DoxoraSpacing.s3),
          _workCard(
            context,
            AssistantStepper(labels: labels, current: 1),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AssistantProgressBar(label: l10n.assistantWritingSummary),
                if (_c.slowWait) ...[
                  const SizedBox(height: DoxoraSpacing.s3),
                  DoxoraAppear(
                    rise: 6,
                    child: Row(
                      children: [
                        DoxoraIcon(
                          AssistantIcons.clock,
                          size: 16,
                          color: style.textTertiary,
                        ),
                        const SizedBox(width: DoxoraSpacing.s2),
                        Expanded(
                          child: Text(
                            l10n.assistantServerWaking,
                            style: DoxoraTextTheme.of(context).caption
                                .copyWith(color: style.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ];
      case AssistantStage.failed:
        final problem = _c.problem ?? AssistantProblem.server;
        final kind = assistantProblemKind(problem);
        final fixable = assistantDocumentProblems.contains(problem);
        void changeDocument() {
          _c.changeDocument();
          _choose();
        }

        return [
          DoxoraAppear(
            child: AssistantProblemCard(
              kind: kind,
              heading: assistantProblemHeading(l10n, kind),
              message: assistantProblemText(l10n, problem),
              detail: _host.isNotEmpty && kind != AssistantProblemKind.document
                  ? l10n.assistantServerUsed(_host)
                  : null,
              actions: [
                if (fixable)
                  AssistantPrimaryButton(
                    label: l10n.assistantMenuChangeDocument,
                    icon: DoxoraIcons.file,
                    onPressed: changeDocument,
                  )
                else ...[
                  AssistantPrimaryButton(
                    label: l10n.filesRetry,
                    icon: AssistantIcons.refresh,
                    turnIcon: true,
                    onPressed: _retry,
                  ),
                  const SizedBox(height: DoxoraSpacing.s2),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: DoxoraSpacing.s1,
                    children: [
                      DoxoraButton(
                        label: l10n.assistantMenuChangeDocument,
                        kind: DoxoraButtonKind.text,
                        onPressed: changeDocument,
                      ),
                      DoxoraButton(
                        label: l10n.assistantMenuServer,
                        kind: DoxoraButtonKind.text,
                        onPressed: _editServer,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ];
      case AssistantStage.chat:
        return [
          _title(context, l10n.assistantReadyTitle),
          const SizedBox(height: DoxoraSpacing.s3),
          DoxoraAppear(
            delay: const Duration(milliseconds: 60),
            child: _documentCard(trailing: const DoxoraSuccessMark(size: 34)),
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          _message(context, l10n.assistantReadyHint),
          const SizedBox(height: DoxoraSpacing.s5),
          DoxoraAppear(
            delay: const Duration(milliseconds: 160),
            child: AssistantPrimaryButton(
              label: l10n.assistantOpenChat,
              icon: AssistantIcons.chat,
              onPressed: _openChat,
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          Center(
            child: DoxoraButton(
              label: l10n.assistantMenuChangeDocument,
              kind: DoxoraButtonKind.text,
              onPressed: () {
                _c.changeDocument();
                _choose();
              },
            ),
          ),
        ];
    }
  }

  /// The card of the work in progress: the steps and, under them, the bar.
  Widget _workCard(BuildContext context, Widget steps, Widget bar) {
    final style = AssistantStyle.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        DoxoraSpacing.s4,
        DoxoraSpacing.s5,
        DoxoraSpacing.s4,
        DoxoraSpacing.s4,
      ),
      decoration: style.card(radius: DoxoraRadius.xl - 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          steps,
          const SizedBox(height: DoxoraSpacing.s5),
          bar,
        ],
      ),
    );
  }

  /// How the service is: a calm pill when all is well, a notice when not.
  Widget _serverStatus(BuildContext context) {
    final l10n = _l10n;
    if (!_c.serverReachable) {
      return AssistantNotice(
        tone: AssistantTone.warning,
        icon: AssistantIcons.cloudOff,
        title: l10n.assistantServerDown,
      );
    }
    if (_c.serverReady == false) {
      return AssistantNotice(
        tone: AssistantTone.error,
        icon: AssistantIcons.server,
        title: l10n.assistantServerNoKey(assistantServiceName),
      );
    }
    if (_c.serverProtected && !_hasCode) {
      return AssistantNotice(
        tone: AssistantTone.info,
        icon: DoxoraIcons.lock,
        title: l10n.assistantErrorUnauthorized,
        actionLabel: l10n.assistantMenuServer,
        onAction: _editServer,
      );
    }
    if (_c.serverReady == true) {
      return Center(
        child: AssistantStatusPill(
          tone: AssistantTone.ok,
          label: l10n.assistantServerOk,
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _onlineNote(BuildContext context) {
    final style = AssistantStyle.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: DoxoraIcon(
            DoxoraIcons.globe,
            size: 15,
            color: style.textTertiary,
          ),
        ),
        const SizedBox(width: DoxoraSpacing.s2),
        Flexible(child: _small(context, _l10n.assistantOnlineNote)),
      ],
    );
  }

  Widget _title(BuildContext context, String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: DoxoraTextTheme.of(context).title
        .copyWith(color: AssistantStyle.of(context).ink),
  );

  Widget _message(BuildContext context, String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: DoxoraTextTheme.of(context).body
        .copyWith(color: AssistantStyle.of(context).textSecondary),
  );

  Widget _small(BuildContext context, String text) => Text(
    text,
    textAlign: TextAlign.start,
    style: DoxoraTextTheme.of(context).bodySmall
        .copyWith(color: AssistantStyle.of(context).textTertiary),
  );
}

/// The address of the assistant server and the access code, typed and checked.
/// It closes with the pair (address, code); the code may be empty when the
/// service asks for none.
class _ServerForm extends StatefulWidget {
  const _ServerForm({required this.initialAddress, required this.initialCode});

  final String initialAddress;
  final String initialCode;

  @override
  State<_ServerForm> createState() => _ServerFormState();
}

class _ServerFormState extends State<_ServerForm> {
  late final TextEditingController _address = TextEditingController(
    text: widget.initialAddress,
  );
  late final TextEditingController _code = TextEditingController(
    text: widget.initialCode,
  );
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    _code.dispose();
    super.dispose();
  }

  void _save() {
    final value = _address.text.trim();
    if (parseServerAddress(value) == null) {
      setState(
        () => _error = AppLocalizations.of(context).assistantServerInvalid,
      );
      return;
    }
    Navigator.of(context).pop((value, _code.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: DoxoraSizes.gutterWide,
        right: DoxoraSizes.gutterWide,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // An address and a code are always written left to right.
          Directionality(
            textDirection: TextDirection.ltr,
            child: DoxoraTextField(
              label: l10n.assistantServerLabel,
              controller: _address,
              errorText: _error,
              autofocus: true,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s3),
          Directionality(
            textDirection: TextDirection.ltr,
            child: DoxoraTextField(
              label: l10n.assistantServerCodeLabel,
              controller: _code,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              DoxoraButton(
                label: l10n.actionCancel,
                kind: DoxoraButtonKind.text,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: DoxoraSpacing.s2),
              DoxoraButton(label: l10n.actionSave, onPressed: _save),
            ],
          ),
        ],
      ),
    );
  }
}
