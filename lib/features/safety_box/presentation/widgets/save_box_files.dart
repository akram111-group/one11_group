import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../account/presentation/widgets/account_styles.dart';
import '../../domain/entities/save_box_file.dart';

TextStyle boxHint(BuildContext context) => AccountStyles.text(
  context,
  AppTypography.accountPinHint,
  color: context.colors.accountSupportingText,
);

String fileDetails(BuildContext context, SaveBoxFile file) {
  final locale = Localizations.localeOf(context).languageCode;
  final size = file.size;
  final date = file.createdAt;
  return [
    if (file.type.isNotEmpty) file.type,
    if (size != null)
      if (size >= 1048576)
        '${NumberFormat('0.#', locale).format(size / 1048576)} MB'
      else
        '${NumberFormat.decimalPattern(locale).format((size / 1024).ceil())} KB',
    if (date != null) DateFormat('d MMM yyyy', locale).format(date),
  ].join(' · ');
}

class SaveBoxFiles extends StatelessWidget {
  const SaveBoxFiles({
    super.key,
    required this.files,
    required this.onFile,
    required this.onLock,
  });
  final List<SaveBoxFile> files;
  final ValueChanged<SaveBoxFile>? onFile;
  final VoidCallback? onLock;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.save_box_list,
                style: AccountStyles.text(
                  context,
                  AppTypography.accountSection,
                  color: context.colors.accountSupportingText,
                ),
              ),
            ),
            Text(l.save_box_count(files.length), style: boxHint(context)),
          ],
        ),
        const SizedBox(height: 10),
        if (files.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
            decoration: BoxDecoration(
              color: context.colors.accountCardSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const _FileIcon(),
                const SizedBox(height: 12),
                Text(
                  l.save_box_empty,
                  textAlign: TextAlign.center,
                  style: AccountStyles.text(context, AppTypography.accountRow),
                ),
              ],
            ),
          ),
        for (final (index, file) in files.indexed) ...[
          if (index != 0) const SizedBox(height: 10),
          SaveBoxFileCard(
            key: ValueKey('save-box-file-${file.id}'),
            file: file,
            dark: index.isOdd,
            onTap: onFile == null ? null : () => onFile!(file),
          ),
        ],
        Row(
          children: [
            Expanded(child: Text(l.save_box_max, style: boxHint(context))),
            TextButton(
              key: const ValueKey('save-box-lock'),
              onPressed: onLock,
              child: Text(
                l.save_box_lock,
                style: AccountStyles.text(
                  context,
                  AppTypography.accountSection,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FileIcon extends StatelessWidget {
  const _FileIcon({this.dark = false});
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.safetyBox;
    return Container(
      width: 47,
      height: 47,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dark ? context.colors.warmGray800 : context.colors.gold500,
        borderRadius: BorderRadius.circular(14),
      ),
      child: BaseSvgIcon(
        asset: dark ? a.documentLight : a.document,
        sourceSize: const Size.square(22),
        size: 24,
      ),
    );
  }
}

class SaveBoxFileCard extends StatelessWidget {
  const SaveBoxFileCard({
    super.key,
    required this.file,
    required this.onTap,
    this.dark = false,
    this.remove = false,
    this.leading,
  });
  final SaveBoxFile file;
  final VoidCallback? onTap;
  final bool dark, remove;
  final Widget? leading;
  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.safetyBox;
    final details = fileDetails(context, file);
    return Material(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: remove
            ? MaterialLocalizations.of(context).deleteButtonTooltip
            : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: [
                const SizedBox(width: 2),
                leading ?? _FileIcon(dark: dark),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.name,
                        style: AccountStyles.text(
                          context,
                          AppTypography.accountRow,
                        ).copyWith(fontWeight: FontWeight.w600),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          details,
                          style: boxHint(context).copyWith(fontSize: 11.5),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                CircleAvatar(
                  radius: 17,
                  backgroundColor: context.colors.surface,
                  child: BaseSvgIcon(
                    asset: remove ? a.sheetClose : a.more,
                    sourceSize: Size.square(remove ? 14 : 18),
                    size: remove ? 15 : 19,
                    color: context.colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
