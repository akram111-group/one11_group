import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import 'auth_styles.dart';

/// One native input keeps paste, autofill and screen readers working across
/// all six visual cells. The code always reads left to right, including Arabic.
class AuthCodeField extends StatefulWidget {
  const AuthCodeField({
    required this.control,
    required this.onSubmitted,
    super.key,
  });

  final FormControl<String> control;
  final VoidCallback onSubmitted;

  @override
  State<AuthCodeField> createState() => _AuthCodeFieldState();
}

class _AuthCodeFieldState extends State<AuthCodeField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final digit = AuthStyles.text(
      context,
      AppTypography.accountPinDigit,
    ).copyWith(fontWeight: FontWeight.w600);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: context.l10n.otp_code_label,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(
              child: ListenableBuilder(
                listenable: Listenable.merge([_controller, _focus]),
                builder: (context, _) {
                  final value = _controller.text;
                  final cursor = _controller.selection.extentOffset;
                  return Row(
                    spacing: 8.0.wMin,
                    children: List.generate(6, (index) {
                      final active =
                          _focus.hasFocus &&
                          index == (cursor < 0 ? value.length : cursor);
                      return Expanded(
                        child: Container(
                          key: ValueKey('otp-cell-$index'),
                          height: 60.0.hMax,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? colors.surface
                                : colors.surfaceContainer,
                            borderRadius: BorderRadius.circular(
                              AppRadius.search,
                            ),
                            border: active
                                ? Border.all(color: colors.primary, width: 1.5)
                                : null,
                          ),
                          child: index < value.length
                              ? FittedBox(
                                  child: Text(value[index], style: digit),
                                )
                              : active
                              ? Container(
                                  width: 1.5,
                                  height: 20,
                                  color: colors.primary,
                                )
                              : null,
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                alwaysIncludeSemantics: true,
                child: ReactiveTextField<String>(
                  formControl: widget.control,
                  controller: _controller,
                  focusNode: _focus,
                  decoration: const InputDecoration.collapsed(hintText: null),
                  showErrors: (_) => false,
                  expands: true,
                  maxLines: null,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  autocorrect: false,
                  enableSuggestions: false,
                  inputFormatters: [
                    const LatinDigitsInputFormatter(),
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onTap: (_) => _controller.selection = TextSelection.collapsed(
                    offset: _controller.text.length,
                  ),
                  onSubmitted: (_) => widget.onSubmitted(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
