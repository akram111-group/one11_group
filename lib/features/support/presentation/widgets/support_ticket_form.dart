import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/support_ticket.dart';
import '../ui-models/support_ticket_input.dart';
import 'support_styles.dart';

class SupportTicketForm extends StatelessWidget {
  const SupportTicketForm({
    required this.form,
    required this.onSubmit,
    required this.onPick,
    required this.onRemove,
    required this.onTopicChanged,
    this.screenshot,
    this.error,
    this.busy = false,
    this.picking = false,
    this.attachmentsSupported = true,
    super.key,
  });
  final SupportTicketFormInputForm form;
  final VoidCallback onSubmit, onPick, onRemove, onTopicChanged;
  final SupportScreenshot? screenshot;
  final String? error;
  final bool busy, picking, attachmentsSupported;
  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.support;
    Widget label(String value) => Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
      child: Text(
        value,
        style: SupportStyles.text(
          context,
          AppTypography.supportTopic.copyWith(fontSize: 12.5),
          color: SupportStyles.muted(context),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        label(context.l10n.support_topic),
        SizedBox(height: 8.0.hMax),
        ReactiveValueListenableBuilder<SupportTopic>(
          formControl: form.topicControl,
          builder: (context, control, _) => Wrap(
            spacing: 8.0.wMin,
            runSpacing: 8.0.hMax,
            children: [
              for (final topic in SupportTopic.values)
                ChoiceChip(
                  key: ValueKey('support-topic-${topic.name}'),
                  label: Text(SupportStyles.topic(context, topic)),
                  selected: control.value == topic,
                  showCheckmark: false,
                  onSelected: busy
                      ? null
                      : (_) {
                          form.topicControl.updateValue(topic);
                          onTopicChanged();
                        },
                  backgroundColor: context.colors.accountCardSurface,
                  selectedColor: context.theme.brightness == Brightness.light
                      ? context.colors.gold100
                      : context.colors.gold900,
                  labelStyle: SupportStyles.text(
                    context,
                    AppTypography.supportTopic,
                  ),
                  labelPadding: EdgeInsets.zero,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.0.wMin,
                    vertical: 8.0.hMax,
                  ),
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: control.value == topic
                        ? context.colors.gold500
                        : context.colors.blackAlpha0,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  pressElevation: 0,
                  elevation: 0,
                  shadowColor: context.colors.blackAlpha0,
                  selectedShadowColor: context.colors.blackAlpha0,
                ),
            ],
          ),
        ),
        SizedBox(height: 20.0.hMax),
        label(context.l10n.support_subject_optional),
        SizedBox(height: 8.0.hMax),
        BaseReactiveTextField(
          key: const ValueKey('support-subject'),
          control: form.subjectControl,
          label: context.l10n.support_subject,
          decoration: SupportStyles.message(context).copyWith(
            constraints: const BoxConstraints(minHeight: 48),
            hintText: context.l10n.support_subject_hint,
          ),
          textInputAction: TextInputAction.next,
          textStyle: SupportStyles.text(context, AppTypography.supportMessage),
        ),
        SizedBox(height: 16.0.hMax),
        label(context.l10n.support_message),
        SizedBox(height: 8.0.hMax),
        BaseReactiveTextField(
          key: const ValueKey('support-message'),
          control: form.messageControl,
          label: context.l10n.support_message,
          decoration: SupportStyles.message(context),
          textStyle: SupportStyles.text(context, AppTypography.supportMessage),
          maxLines: 4,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
        ),
        SizedBox(height: 12.0.hMax),
        if (!attachmentsSupported)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SupportStyles.icon(
                context,
                a.attachment,
                size: 16,
                color: SupportStyles.muted(context),
              ),
              SizedBox(width: 6.0.wMin),
              Flexible(
                child: Text(
                  context.l10n.support_attachments_unavailable,
                  textAlign: TextAlign.center,
                  style: SupportStyles.text(
                    context,
                    AppTypography.supportTopic,
                    color: SupportStyles.muted(context),
                  ),
                ),
              ),
            ],
          )
        else if (screenshot case final image?) ...[
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8.0.r),
                child: Image.memory(
                  image.bytes,
                  width: 56.0.wMin,
                  height: 56.0.wMin,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => SizedBox.square(
                    dimension: 56.0.wMin,
                    child: SupportStyles.icon(context, a.attachment, size: 24),
                  ),
                ),
              ),
              SizedBox(width: 12.0.wMin),
              Expanded(
                child: Text(
                  image.name,
                  style: SupportStyles.text(context, AppTypography.caption),
                ),
              ),
              IconButton(
                key: const ValueKey('support-remove-screenshot'),
                tooltip: context.l10n.support_remove_screenshot,
                onPressed: busy ? null : onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ] else
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              key: const ValueKey('support-add-screenshot'),
              onPressed: busy || picking ? null : onPick,
              icon: picking
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                    )
                  : SupportStyles.icon(
                      context,
                      a.attachment,
                      size: 16,
                      color: SupportStyles.muted(context),
                    ),
              style: TextButton.styleFrom(
                foregroundColor: SupportStyles.muted(context),
                minimumSize: const Size(48, 48),
                textStyle: SupportStyles.text(
                  context,
                  AppTypography.supportTopic,
                ),
              ),
              label: Text(context.l10n.support_add_screenshot),
            ),
          ),
        if (error != null)
          Padding(
            padding: EdgeInsets.only(top: 12.0.hMax),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error!,
                style: SupportStyles.text(
                  context,
                  AppTypography.caption,
                  color: context.colors.error,
                ),
              ),
            ),
          ),
        SizedBox(height: 24.0.hMax),
        ReactiveFormConsumer(
          builder: (context, group, _) => BaseElevatedButton.primary(
            key: const ValueKey('support-open-ticket'),
            label: context.l10n.support_open_ticket,
            loading: busy,
            onPressed:
                picking ||
                    !group.valid ||
                    form.messageControl.value?.trim().isNotEmpty != true
                ? null
                : onSubmit,
            leading: SupportStyles.icon(
              context,
              a.ticket,
              size: 20,
              color: context.colors.brown950,
            ),
            iconSpacing: 8,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colors.gold500,
              foregroundColor: context.colors.brown950,
              elevation: 0,
              minimumSize: Size.fromHeight(56.0.hMax),
              padding: EdgeInsets.symmetric(
                horizontal: 20.0.wMin,
                vertical: 16.0.hMax,
              ),
              shape: const StadiumBorder(),
              textStyle: SupportStyles.text(
                context,
                AppTypography.suggestionAction,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
