import 'dart:async';
import 'package:dartz/dartz.dart' show Unit;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../blocs/delete_account_cubit.dart';

class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});
  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final cubit = getIt<DeleteAccountCubit>();
  bool confirmed = false;
  @override
  void dispose() {
    unawaited(cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<DeleteAccountCubit, RequestState<Unit>>(
        bloc: cubit,
        listener: (context, state) {
          if (state.status == RequestStatus.success) {
            final message = context.l10n.account_deleted_message;
            Navigator.of(context).pop();
            unawaited(getIt<AppRouter>().replaceAll([SignInRoute()]));
            getIt<NavigationService>().showMessage(message);
          }
        },
        builder: (context, state) {
          final busy = state.status == RequestStatus.loading;
          final cleanup = cubit.cleanupPending;
          return PopScope(
            canPop: !busy && !cleanup,
            child: Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          context.l10n.account_delete_question,
                          style: context.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(context.l10n.account_delete_description),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        key: const ValueKey('account-delete-consent'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(context.l10n.account_delete_acknowledge),
                        value: confirmed,
                        onChanged: busy || cleanup
                            ? null
                            : (value) =>
                                  setState(() => confirmed = value == true),
                      ),
                      if (state.failure != null) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            cleanup
                                ? context.l10n.account_delete_cleanup_error
                                : state.failure!.localizedMessage(context),
                            style: TextStyle(color: context.colors.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      OverflowBar(
                        alignment: MainAxisAlignment.end,
                        spacing: 8,
                        overflowSpacing: 8,
                        children: [
                          TextButton(
                            key: const ValueKey('account-delete-cancel'),
                            onPressed: busy || cleanup
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: Text(context.l10n.account_cancel),
                          ),
                          FilledButton(
                            key: const ValueKey('account-confirm-delete'),
                            style: FilledButton.styleFrom(
                              backgroundColor: context.colors.error,
                              foregroundColor:
                                  context.theme.colorScheme.onError,
                            ),
                            onPressed: busy || !confirmed ? null : cubit.delete,
                            child: busy
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    cleanup
                                        ? context
                                              .l10n
                                              .account_delete_finish_sign_out
                                        : context.l10n.account_delete,
                                  ),
                          ),
                        ],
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
