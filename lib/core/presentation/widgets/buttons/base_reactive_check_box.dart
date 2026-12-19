import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../utils/ext/screen_utils_ext.dart';

class BaseReactiveCheckBox extends StatelessWidget {
  const BaseReactiveCheckBox({
    super.key,
    required this.control,
    required this.label,
    this.labelWidget,
    this.inline = false,
    this.validationMessages,
  });
  final FormControl<bool> control;
  final String label;
  final Widget? labelWidget;
  final bool inline;
  final Map<String, ValidationMessageFunction>? validationMessages;
  @override
  Widget build(BuildContext context) => inline
      ? ReactiveFormField<bool, bool>(
          formControl: control,
          validationMessages: validationMessages,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 28,
                    child: Center(
                      child: Transform.scale(
                        scale: 4 / 3,
                        child: Checkbox(
                          semanticLabel: label,
                          value: field.value ?? false,
                          isError: field.errorText != null,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          onChanged: field.control.enabled
                              ? (value) {
                                  field.didChange(value);
                                  field.control.markAsTouched();
                                }
                              : null,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.0.wMin),
                  Expanded(child: labelWidget ?? Text(label)),
                ],
              ),
              if (field.errorText case final String error)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    top: 6.0.hMax,
                    start: 36.0.w,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        )
      : ReactiveCheckboxListTile(
          formControl: control,
          title: labelWidget ?? Text(label),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        );
}
