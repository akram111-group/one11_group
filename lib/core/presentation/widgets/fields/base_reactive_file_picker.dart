import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../utils/ext/build_context_ext.dart';

class BaseReactiveFilePicker extends StatelessWidget {
  const BaseReactiveFilePicker({
    super.key,
    required this.control,
    required this.label,
    required this.pickFile,
  });
  final FormControl<PlatformFile> control;
  final String label;
  final Future<PlatformFile?> Function() pickFile;
  @override
  Widget build(
    BuildContext context,
  ) => ReactiveFormField<PlatformFile, PlatformFile>(
    formControl: control,
    builder: (field) => InputDecorator(
      decoration: InputDecoration(labelText: label, errorText: field.errorText),
      child: Row(
        children: [
          Expanded(
            child: Text(
              field.value?.name ?? context.l10n.choose_file_action,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: context.l10n.choose_file_action,
            onPressed: control.disabled
                ? null
                : () async {
                    final selected = await pickFile();
                    if (field.mounted && selected != null) {
                      field.didChange(selected);
                    }
                  },
            icon: const Icon(Icons.attach_file),
          ),
          if (field.value != null)
            IconButton(
              tooltip: context.l10n.remove_action,
              onPressed: control.disabled ? null : () => field.didChange(null),
              icon: const Icon(Icons.close),
            ),
        ],
      ),
    ),
  );
}
