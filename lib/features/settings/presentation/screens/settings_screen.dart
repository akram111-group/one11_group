import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../../core/data/models/enum/languages_enum.dart';
import '../../../../core/data/utils/app_settings.dart';
import '../../../../core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../ui-models/settings_input.dart';

@RoutePage()
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = getIt<AppSettings>();
    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) => SettingsInputFormBuilder(
        model: SettingsInput(
          language: settings.language,
          themeMode: settings.themeMode,
        ),
        builder: (context, formModel, child) => Scaffold(
          appBar: AppBar(title: Text(context.l10n.settings_title)),
          body: ListView(
            padding: EdgeInsets.all(24.0.wMin),
            children: [
              BaseReactiveDropDown<LanguageEnum>(
                control: formModel.languageControl,
                label: context.l10n.language_title,
                items: [
                  for (final language in LanguageEnum.values)
                    DropdownMenuItem(
                      value: language,
                      child: Text(language.translate),
                    ),
                ],
                onChanged: (language) {
                  if (language != null) {
                    _save(context, () => settings.setLanguage(language));
                  }
                },
              ),
              SizedBox(height: 24.0.hMax),
              BaseReactiveDropDown<ThemeMode>(
                control: formModel.themeModeControl,
                label: context.l10n.theme_title,
                items: [
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text(context.l10n.theme_light),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text(context.l10n.theme_dark),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text(context.l10n.theme_system),
                  ),
                ],
                onChanged: (mode) {
                  if (mode != null) {
                    _save(context, () => settings.setThemeMode(mode));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context, Future<void> Function() save) async {
    try {
      await save();
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.something_went_wrong_message)),
        );
      }
    }
  }
}
