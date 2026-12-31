import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/device_confirmation_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/media_picker_utils.dart';
import '../../../../injection.dart';
import '../../../account/presentation/screens/safety_box_pin_screen.dart';
import '../../../account/presentation/widgets/account_editor_scaffold.dart';
import '../../../account/presentation/widgets/account_pin_field.dart';
import '../../domain/entities/safety_box_pin_status.dart';
import '../../domain/entities/save_box_file.dart';
import '../blocs/safety_box_access/safety_box_access_bloc.dart';
import '../blocs/save_box/save_box_bloc.dart';
import '../widgets/save_box_file_actions.dart';
import '../widgets/save_box_files.dart';
import '../widgets/save_box_sheets.dart';

@RoutePage()
class SaveBoxScreen extends StatelessWidget {
  const SaveBoxScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<SafetyBoxAccessBloc>()..add(SafetyBoxAccessRequested()),
    child: BlocBuilder<SafetyBoxAccessBloc, SafetyBoxAccessState>(
      builder: (context, state) {
        final access = context.read<SafetyBoxAccessBloc>();
        if (state is SafetyBoxAccessSuccessful) {
          if (state.data == SafetyBoxPinStatus.notSet) {
            return SafetyBoxPinEditor(
              onCreated: () => access.add(SafetyBoxPinCreated()),
            );
          }
          return BlocProvider(
            create: (_) => getIt<SaveBoxBloc>(),
            child: const _SaveBoxView(),
          );
        }
        return AccountEditorScaffold(
          title: context.l10n.save_box_title,
          description: context.l10n.save_box_pin_intro,
          onBack: () => context.router.maybePop(),
          body: state is SafetyBoxAccessFailure
              ? BaseErrorWidget(
                  failure: state.failure,
                  onRetry: () => access.add(SafetyBoxAccessRequested()),
                )
              : const Center(child: CircularProgressIndicator.adaptive()),
        );
      },
    ),
  );
}

class _SaveBoxView extends StatefulWidget {
  const _SaveBoxView();
  @override
  State<_SaveBoxView> createState() => _SaveBoxViewState();
}

class _SaveBoxViewState extends State<_SaveBoxView>
    with WidgetsBindingObserver {
  final _pin = TextEditingController();
  final _focus = FocusNode();
  late final _auth = getIt<AuthBloc>();
  late final _revision = _auth.revision;
  bool _picking = false;
  bool _pinEdited = false;
  bool _exporting = false;
  int _generation = 0;
  ModalRoute<dynamic>? _overlay;
  bool get _active =>
      mounted &&
      _auth.revision == _revision &&
      _auth.state == AuthStatus.authenticated;
  bool _current(int generation) =>
      _active &&
      _generation == generation &&
      context.read<SaveBoxBloc>().state.data?.unlocked == true;

  void _lock() {
    ++_generation;
    final overlay = _overlay;
    _overlay = null;
    if (overlay != null && overlay.isActive) {
      overlay.navigator?.removeRoute(overlay);
    }
    context.read<SaveBoxBloc>().add(SaveBoxLocked());
    _pin.clear();
    _focus.unfocus();
  }

  Widget _track(BuildContext context, Widget child) {
    _overlay = ModalRoute.of(context);
    return child;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_picking &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden)) {
      _lock();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pin.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<PlatformFile?> _pick(SaveBoxUploadSource source) async {
    final generation = _generation;
    if (_picking || !_current(generation)) return null;
    _picking = true;
    try {
      final picker = getIt<MediaPickerUtils>();
      final file = switch (source) {
        SaveBoxUploadSource.camera => await picker.pickDocumentImage(
          ImageSource.camera,
        ),
        SaveBoxUploadSource.photos => await picker.pickDocumentImage(
          ImageSource.gallery,
        ),
        SaveBoxUploadSource.file => (await picker.pickFiles()).firstOrNull,
      };
      return _current(generation) ? file : null;
    } finally {
      _picking = false;
    }
  }

  Future<void> _upload() async {
    final generation = _generation;
    final bloc = context.read<SaveBoxBloc>();
    if (bloc.busy || !_current(generation)) return;
    final file = await showBoxSheet<PlatformFile>(
      context,
      builder: (ctx) => _track(ctx, SaveBoxUploadSheet(pick: _pick)),
    );
    if (file != null && _current(generation)) {
      bloc.add(SaveBoxUploadRequested(file));
    }
  }

  Future<void> _menu(SaveBoxFile file) async {
    final generation = _generation;
    final bloc = context.read<SaveBoxBloc>();
    if (bloc.busy || !_current(generation)) return;
    final choice = await showBoxSheet<FileChoice>(
      context,
      builder: (ctx) => _track(ctx, SaveBoxMenu(file: file)),
    );
    if (!mounted || choice == null || !_current(generation)) return;
    if (choice.action case final action?) {
      bloc.add(SaveBoxFileRequested(file.id, action));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _track(
        context,
        AlertDialog(
          title: Text(context.l10n.save_box_delete_question),
          content: Text(file.name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.account_cancel),
            ),
            TextButton(
              key: const ValueKey('save-box-confirm-delete'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.save_box_delete),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && _current(generation)) {
      bloc.add(SaveBoxDeleteRequested(file.id));
    }
  }

  Future<void> _export(SaveBoxFileReady state) async {
    final generation = _generation;
    if (_exporting || !_current(generation)) return;
    final origin = Offset.zero & MediaQuery.sizeOf(context);
    setState(() => _exporting = true);
    bool ok = false;
    try {
      ok = await SaveBoxFileActions.run(
        state,
        origin,
        () => _current(generation),
      );
    } on Exception {
      ok = false;
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
    if (mounted && !ok && _current(generation)) {
      getIt<NavigationService>().showMessage(
        state.action == SaveBoxAction.view
            ? context.l10n.save_box_preview_error
            : context.l10n.something_went_wrong_message,
      );
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthStatus>(
    bloc: _auth,
    listener: (context, state) {
      if (state != AuthStatus.authenticated || _auth.revision != _revision) {
        _lock();
        context.router.maybePop();
      }
    },
    child: BlocConsumer<SaveBoxBloc, SaveBoxState>(
      listener: (context, state) {
        if (state is SaveBoxFileReady) unawaited(_export(state));
        if (state is SaveBoxResetBlocked) {
          final message = state.confirmation.resetMessage(context.l10n);
          if (message != null) getIt<NavigationService>().showMessage(message);
        }
        _pinEdited = false;
        if (state is SaveBoxFailure && state.data?.unlocked == true) {
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        }
        if (state.data?.unlocked == true) _pin.clear();
      },
      builder: (context, state) {
        final bloc = context.read<SaveBoxBloc>();
        final busy = bloc.busy || _exporting;
        final unlocked = state.data?.unlocked == true;
        final l = context.l10n;
        return AccountEditorScaffold(
          title: l.save_box_title,
          description: unlocked ? l.save_box_intro : l.save_box_pin_intro,
          onBack: () => context.router.maybePop(),
          body: unlocked
              ? SaveBoxFiles(
                  files: state.data!.files,
                  onFile: busy ? null : _menu,
                  onLock: _lock,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AccountPinField(
                      key: const ValueKey('save-box-pin'),
                      controller: _pin,
                      focusNode: _focus,
                      label: l.save_box_enter_pin,
                      enabled: !busy,
                      error: state is SaveBoxFailure && !_pinEdited
                          ? state.failure.localizedMessage(context)
                          : null,
                      onChanged: (_) => setState(() => _pinEdited = true),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          state is SaveBoxResetEmailSent
                              ? l.save_box_reset_sent
                              : l.save_box_pin_hint,
                          style: boxHint(context),
                        ),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        key: const ValueKey('save-box-reset'),
                        onPressed: busy
                            ? null
                            : () {
                                _focus.unfocus();
                                bloc.add(
                                  SaveBoxPinResetRequested(
                                    reason: l.save_box_reset_reason,
                                    sessionRevision: _revision,
                                  ),
                                );
                              },
                        child: Text(
                          l.save_box_forgot_pin,
                          style: boxHint(context).copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
          footer: SizedBox(
            width: double.infinity,
            child: BaseElevatedButton.primary(
              key: ValueKey(unlocked ? 'save-box-upload' : 'save-box-open'),
              loading: busy,
              label: unlocked ? l.save_box_upload : l.save_box_open,
              onPressed: busy
                  ? null
                  : unlocked
                  ? _upload
                  : _pin.text.length != 4
                  ? null
                  : () {
                      _focus.unfocus();
                      bloc.add(SaveBoxOpenRequested(_pin.text));
                    },
            ),
          ),
        );
      },
    ),
  );
}
