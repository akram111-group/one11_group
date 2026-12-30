import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../blocs/delete_account/delete_account_bloc.dart';
import 'account_styles.dart';
import 'personal_details_styles.dart';

class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});
  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: false,
    barrierColor: context.colors.blackAlpha45,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (_) => const DeleteAccountDialog(),
  );
  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final bloc = getIt<DeleteAccountBloc>();
  bool confirmed = false;
  @override
  void dispose() {
    unawaited(bloc.close());
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<DeleteAccountBloc, DeleteAccountState>(
    bloc: bloc,
    listener: (context, state) {
      if (state is DeleteAccountSuccessful) {
        final message = context.l10n.account_deleted_message;
        Navigator.of(context).pop();
        unawaited(getIt<AppRouter>().replaceAll([SignInRoute()]));
        getIt<NavigationService>().showMessage(message);
      }
    },
    builder: (context, state) {
      final busy = state is DeleteAccountLoading;
      final cleanup = bloc.cleanupPending;
      final colors = context.colors;
      final red = colors.accountDeletion;
      final l = context.l10n;
      final icons = Assets.icons.svg.accountDetails;
      final close = busy || cleanup ? null : () => Navigator.of(context).pop();
      return PopScope(
        canPop: !busy && !cleanup,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 11, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.accountSheetOutline,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l.details_confirm,
                          style: AccountStyles.text(
                            context,
                            AppTypography.accountName,
                          ).copyWith(fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    IconButton(
                      alignment: AlignmentDirectional.centerEnd,
                      padding: EdgeInsets.zero,
                      onPressed: close,
                      tooltip: l.details_close,
                      icon: CircleAvatar(
                        radius: 17,
                        backgroundColor: colors.accountCardSurface,
                        child: PersonalDetailsStyles.icon(
                          context,
                          icons.dismiss,
                          size: 15,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                if (!cleanup) ...[
                  Text(
                    l.account_delete_question,
                    style: AccountStyles.text(
                      context,
                      AppTypography.accountRow,
                      color: colors.secondaryText,
                    ).copyWith(fontSize: 14.5, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: red.withAlpha(0x14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PersonalDetailsStyles.icon(
                          context,
                          icons.warning,
                          size: 19,
                          color: red,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l.account_delete_description,
                            style: AccountStyles.text(
                              context,
                              AppTypography.accountDetail,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CheckboxListTile(
                    key: const ValueKey('account-delete-consent'),
                    activeColor: red,
                    checkColor: colors.onError,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      l.account_delete_acknowledge,
                      style: AccountStyles.text(
                        context,
                        AppTypography.accountDetail,
                      ),
                    ),
                    value: confirmed,
                    onChanged: busy
                        ? null
                        : (value) => setState(() => confirmed = value == true),
                  ),
                ],
                if (state.failure != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      cleanup
                          ? l.account_delete_cleanup_error
                          : state.failure!.localizedMessage(context),
                      style: TextStyle(color: red),
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('account-confirm-delete'),
                  style: FilledButton.styleFrom(
                    backgroundColor: red,
                    foregroundColor: colors.onError,
                    disabledBackgroundColor: busy ? red : red.withAlpha(0x33),
                    disabledForegroundColor: colors.error,
                    minimumSize: const Size.fromHeight(56),
                    textStyle: AccountStyles.text(
                      context,
                      AppTypography.button,
                    ),
                  ),
                  onPressed: busy || !confirmed
                      ? null
                      : () => bloc.add(DeleteAccountRequested()),
                  child: busy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            color: colors.onError,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          cleanup
                              ? l.account_delete_finish_sign_out
                              : l.details_yes,
                        ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  key: const ValueKey('account-delete-cancel'),
                  style: TextButton.styleFrom(
                    side: BorderSide(color: colors.accountSheetOutline),
                    foregroundColor: colors.onSurface,
                    minimumSize: const Size.fromHeight(56),
                    textStyle: AccountStyles.text(
                      context,
                      AppTypography.button,
                    ),
                  ),
                  onPressed: close,
                  child: Text(l.details_close),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
