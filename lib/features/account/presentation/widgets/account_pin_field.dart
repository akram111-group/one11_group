import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import 'account_styles.dart';

/// One native secure input preserves paste, deletion and keyboard behavior while
/// four decorative cells show the design's masked PIN presentation.
class AccountPinField extends StatefulWidget {
  const AccountPinField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.onChanged,
    this.onCompleted,
    this.error,
    this.enabled = true,
    super.key,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final String? error;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final VoidCallback? onCompleted;
  @override
  State<AccountPinField> createState() => _AccountPinFieldState();
}

class _AccountPinFieldState extends State<AccountPinField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    widget.focusNode.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    widget.focusNode.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    final active = math.min(widget.controller.text.length, 3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
          child: Text(
            widget.label,
            style: AccountStyles.text(
              context,
              AppTypography.accountSection,
              color: context.colors.accountSupportingText,
            ),
          ),
        ),
        SizedBox(height: 8.0.hMax),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Semantics(
                label: widget.label,
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  textInputAction: widget.onCompleted == null
                      ? TextInputAction.done
                      : TextInputAction.next,
                  obscureText: true,
                  obscuringCharacter: '•',
                  showCursor: false,
                  enableInteractiveSelection: false,
                  enableSuggestions: false,
                  autocorrect: false,
                  smartDashesType: SmartDashesType.disabled,
                  smartQuotesType: SmartQuotesType.disabled,
                  style: AccountStyles.text(
                    context,
                    AppTypography.accountPinDigit,
                    color: context.colors.blackAlpha0,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.symmetric(vertical: 12.0.hMax),
                  ),
                  inputFormatters: [
                    const LatinDigitsInputFormatter(),
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  onChanged: (value) {
                    widget.onChanged(value);
                    if (value.length == 4) widget.onCompleted?.call();
                  },
                  onSubmitted: (_) => widget.onCompleted?.call(),
                ),
              ),
              IgnorePointer(
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var i = 0; i < 4; i++) ...[
                        if (i > 0) SizedBox(width: 12.0.wMin),
                        Expanded(
                          child: Container(
                            constraints: BoxConstraints(minHeight: 56.0.hMax),
                            alignment: Alignment.center,
                            padding: EdgeInsets.symmetric(vertical: 10.0.hMax),
                            decoration: BoxDecoration(
                              color: context.colors.accountCardSurface,
                              borderRadius: BorderRadius.circular(
                                AppRadius.search.r,
                              ),
                              border: Border.all(
                                width: 1.5,
                                color: error != null
                                    ? context.colors.error
                                    : widget.focusNode.hasFocus && active == i
                                    ? context.colors.gold500
                                    : context.colors.blackAlpha0,
                              ),
                              boxShadow:
                                  widget.focusNode.hasFocus && active == i
                                  ? [
                                      BoxShadow(
                                        color:
                                            context.theme.brightness ==
                                                Brightness.light
                                            ? context.colors.gold100
                                            : context.colors.gold900,
                                        spreadRadius: 4.0.wMin,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              i < widget.controller.text.length ? '•' : '',
                              style: AccountStyles.text(
                                context,
                                AppTypography.accountPinDigit,
                              ),
                            ),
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
        if (error != null)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              4.0.wMin,
              8.0.hMax,
              4.0.wMin,
              0,
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: AccountStyles.text(
                  context,
                  AppTypography.caption,
                  color: context.colors.error,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
