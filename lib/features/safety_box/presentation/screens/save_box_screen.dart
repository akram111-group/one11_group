import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/media_picker_utils.dart';
import '../../../../injection.dart';
import '../../../account/presentation/widgets/account_pin_field.dart';
import '../../domain/entities/save_box_file.dart';
import '../blocs/save_box/save_box_bloc.dart';

@RoutePage()
class SaveBoxScreen extends StatelessWidget {
  const SaveBoxScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<SaveBoxBloc>(),
    child: const _SaveBoxView(),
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
      context.read<SaveBoxBloc>().add(SaveBoxLocked());
      _pin.clear();
      _focus.unfocus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pin.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _upload() async {
    final bloc = context.read<SaveBoxBloc>();
    if (_picking || bloc.busy) return;
    setState(() => _picking = true);
    try {
      final files = await getIt<MediaPickerUtils>().pickFiles();
      if (!mounted || files.isEmpty || _auth.revision != _revision) return;
      final size = await files.single.length();
      if (!mounted) return;
      if (size <= 0 || size >= 25 * 1024 * 1024) {
        getIt<NavigationService>().showMessage(context.l10n.save_box_file_size);
        return;
      }
      final completed = bloc.stream
          .where((state) => state is! SaveBoxLoading)
          .take(1)
          .drain<void>();
      bloc.add(SaveBoxUploadRequested(files.single));
      await completed;
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          context.l10n.something_went_wrong_message,
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _delete(SaveBoxFile file) async {
    final bloc = context.read<SaveBoxBloc>();
    if (bloc.busy || _picking) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
    );
    if (mounted && confirmed == true) {
      bloc.add(SaveBoxDeleteRequested(file.id));
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthStatus>(
    bloc: _auth,
    listener: (context, state) {
      if (state != AuthStatus.authenticated || _auth.revision != _revision) {
        context.read<SaveBoxBloc>().add(SaveBoxLocked());
        context.router.maybePop();
      }
    },
    child: BlocConsumer<SaveBoxBloc, SaveBoxState>(
      listener: (context, state) {
        if (state is SaveBoxFailure) {
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        }
        if (state.data?.unlocked == true) _pin.clear();
        if (state is SaveBoxSuccessful &&
            context.read<SaveBoxBloc>().resettingPin) {
          getIt<NavigationService>().showMessage(
            context.l10n.save_box_reset_sent,
          );
        }
      },
      builder: (context, state) {
        final bloc = context.read<SaveBoxBloc>();
        final busy = bloc.busy || _picking;
        return Scaffold(
          appBar: AppBar(title: Text(context.l10n.safety_box_title)),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (bloc.busy) const LinearProgressIndicator(),
                if (state.data?.unlocked != true) ...[
                  AccountPinField(
                    key: const ValueKey('save-box-pin'),
                    controller: _pin,
                    focusNode: _focus,
                    label: context.l10n.save_box_enter_pin,
                    enabled: !busy,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    key: const ValueKey('save-box-open'),
                    onPressed: !busy && _pin.text.length == 4
                        ? () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            bloc.add(SaveBoxOpenRequested(_pin.text));
                          }
                        : null,
                    child: Text(context.l10n.save_box_open),
                  ),
                  TextButton(
                    key: const ValueKey('save-box-reset'),
                    onPressed: busy
                        ? null
                        : () => bloc.add(SaveBoxPinResetRequested()),
                    child: Text(context.l10n.save_box_forgot_pin),
                  ),
                ] else ...[
                  ElevatedButton.icon(
                    key: const ValueKey('save-box-upload'),
                    onPressed: busy ? null : _upload,
                    icon: const Icon(Icons.upload_file),
                    label: Text(context.l10n.save_box_upload),
                  ),
                  TextButton(
                    key: const ValueKey('save-box-lock'),
                    onPressed: busy
                        ? null
                        : () {
                            bloc.add(SaveBoxLocked());
                            _pin.clear();
                          },
                    child: Text(context.l10n.save_box_lock),
                  ),
                  if (state.data!.files.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(context.l10n.save_box_empty),
                    ),
                  for (final file in state.data!.files)
                    ListTile(
                      key: ValueKey('save-box-file-${file.id}'),
                      leading: const Icon(Icons.insert_drive_file_outlined),
                      title: Text(file.name),
                      trailing: IconButton(
                        tooltip: context.l10n.save_box_delete,
                        onPressed: busy ? null : () => _delete(file),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}
