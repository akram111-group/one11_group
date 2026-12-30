import 'dart:math' as math;
import 'package:dotted_border/dotted_border.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../account/presentation/widgets/account_styles.dart';
import '../../domain/entities/save_box_file.dart';
import '../blocs/save_box/save_box_bloc.dart';
import 'save_box_files.dart';

Future<T?> showBoxSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => BaseSheet.show<T>(
  context,
  useRootNavigator: true,
  showDragHandle: false,
  padding: EdgeInsets.fromLTRB(
    24.0.wMin,
    10,
    24.0.wMin,
    math.max(0, 32 - MediaQuery.viewPaddingOf(context).bottom),
  ),
  builder: builder,
);

class _SheetHeader extends StatelessWidget {
  const _SheetHeader(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: context.colors.outline.withValues(alpha: .4),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: AccountStyles.text(
                  context,
                  AppTypography.accountName,
                ).copyWith(fontSize: 20, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('save-box-dismiss'),
            tooltip: context.l10n.details_close,
            onPressed: () => Navigator.pop(context),
            icon: CircleAvatar(
              radius: 17,
              backgroundColor: context.colors.accountCardSurface,
              child: BaseSvgIcon(
                asset: Assets.icons.svg.safetyBox.sheetClose,
                sourceSize: const Size.square(14),
                size: 15,
                color: context.colors.onSurface,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
    ],
  );
}

enum FileChoice {
  view(SaveBoxAction.view),
  download(SaveBoxAction.download),
  share(SaveBoxAction.share),
  delete(null);

  const FileChoice(this.action);
  final SaveBoxAction? action;
}

class SaveBoxMenu extends StatelessWidget {
  const SaveBoxMenu({super.key, required this.file});
  final SaveBoxFile file;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final a = Assets.icons.svg.safetyBox;
    final details = fileDetails(context, file);
    final options = [
      (FileChoice.view, a.view, l.save_box_view),
      (FileChoice.download, a.download, l.save_box_download),
      (FileChoice.share, a.share, l.save_box_share),
      (FileChoice.delete, a.delete, l.save_box_delete),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _SheetHeader(file.name),
        if (details.isNotEmpty) Text(details, style: boxHint(context)),
        const SizedBox(height: 14),
        Material(
          color: context.colors.accountCardSurface,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (choice, icon, label) in options) ...[
                if (choice != FileChoice.view)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: context.colors.outline.withValues(alpha: .2),
                  ),
                InkWell(
                  key: ValueKey('save-box-${choice.name}'),
                  onTap: () => Navigator.pop(context, choice),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        BaseSvgIcon(
                          asset: icon,
                          sourceSize: const Size.square(20),
                          size: 22,
                          color: choice == FileChoice.delete
                              ? context.colors.error
                              : context.colors.onSurface,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            style: AccountStyles.text(
                              context,
                              AppTypography.accountRow,
                              color: choice == FileChoice.delete
                                  ? context.colors.error
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class SaveBoxUploadSheet extends StatefulWidget {
  const SaveBoxUploadSheet({super.key, required this.pick});
  final Future<PlatformFile?> Function() pick;
  @override
  State<SaveBoxUploadSheet> createState() => _SaveBoxUploadSheetState();
}

class _SaveBoxUploadSheetState extends State<SaveBoxUploadSheet> {
  PlatformFile? _file;
  int? _size;
  bool _busy = false;
  String? _error;
  Future<void> _pick() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await widget.pick();
      if (file == null || !mounted) return;
      final size = await file.length();
      if (!mounted) return;
      if (size <= 0 || size >= SaveBoxFile.limit) {
        _file = null;
        _error = context.l10n.save_box_file_size;
      } else {
        _size = size;
        _file = file;
      }
    } on Exception {
      if (mounted) _error = context.l10n.something_went_wrong_message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final file = _file;
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetHeader(l.save_box_upload),
        DottedBorder(
          options: RoundedRectDottedBorderOptions(
            radius: const Radius.circular(16),
            strokeWidth: 1.3,
            dashPattern: const [6, 5],
            color: colors.accountSupportingText.withValues(alpha: .65),
            padding: EdgeInsets.zero,
          ),
          child: Material(
            color: colors.accountCardSurface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('save-box-pick'),
              onTap: _busy ? null : _pick,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 26,
                  horizontal: 8,
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: colors.gold500,
                      child: BaseSvgIcon(
                        asset: Assets.icons.svg.safetyBox.upload,
                        sourceSize: const Size.square(22),
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.save_box_file,
                      style: AccountStyles.text(
                        context,
                        AppTypography.accountRow,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.save_box_max,
                      style: boxHint(context),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: boxHint(context).copyWith(color: colors.error),
            ),
          ),
        if (file != null) ...[
          const SizedBox(height: 12),
          SaveBoxFileCard(
            key: const ValueKey('save-box-remove'),
            file: SaveBoxFile(id: 0, path: file.name, size: _size),
            remove: true,
            onTap: _busy ? null : () => setState(() => _file = null),
          ),
        ],
        const SizedBox(height: 20),
        BaseElevatedButton.primary(
          key: const ValueKey('save-box-confirm-upload'),
          label: l.save_box_upload_now,
          onPressed: file == null || _busy
              ? null
              : () => Navigator.pop(context, file),
        ),
      ],
    );
  }
}
