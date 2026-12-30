import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../data/services/profile_photo_picker.dart';
import '../../domain/entities/personal_details.dart';
import '../../domain/entities/profile_photo_upload.dart';
import '../blocs/personal_details/personal_details_bloc.dart';
import '../ui-models/personal_details_input.dart';
import '../widgets/account_editor_scaffold.dart';
import '../widgets/account_styles.dart';
import '../widgets/delete_account_dialog.dart';
import '../widgets/personal_details_form.dart';
import '../widgets/personal_details_styles.dart';

@RoutePage()
class PersonalDetailsScreen extends StatelessWidget {
  const PersonalDetailsScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<PersonalDetailsBloc>()..add(PersonalDetailsRequested()),
    child: const _PersonalDetailsView(),
  );
}

class _PersonalDetailsView extends StatefulWidget {
  const _PersonalDetailsView();
  @override
  State<_PersonalDetailsView> createState() => _PersonalDetailsViewState();
}

class _PersonalDetailsViewState extends State<_PersonalDetailsView> {
  ProfilePhotoUpload? _photo;
  bool _pickingPhoto = false, _submitted = false;

  Future<void> _pickPhoto() async {
    if (_pickingPhoto ||
        context.read<PersonalDetailsBloc>().state is PersonalDetailsLoading) {
      return;
    }
    setState(() => _pickingPhoto = true);
    try {
      final result = await getIt<ProfilePhotoPicker>().pick();
      if (mounted && result != null) setState(() => _photo = result);
    } on ProfilePhotoException catch (error) {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          error.reason == ProfilePhotoError.tooLarge
              ? context.l10n.details_photo_size
              : context.l10n.details_photo_format,
        );
      }
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          context.l10n.details_photo_error,
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _save(
    PersonalDetailsInputForm form,
    PersonalDetails original,
  ) async {
    final bloc = context.read<PersonalDetailsBloc>();
    if (_pickingPhoto || bloc.state is PersonalDetailsLoading) return;
    form.firstNameControl.updateValue(form.firstNameControl.value?.trim());
    form.lastNameControl.updateValue(form.lastNameControl.value?.trim());
    form.emailControl.updateValue(form.emailControl.value?.trim());
    form.form.markAllAsTouched();
    if (!form.form.valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final value = form.model;
    _submitted = true;
    form.form.markAsDisabled();
    final completed = bloc.stream
        .where(
          (state) =>
              state is PersonalDetailsSuccessful ||
              state is PersonalDetailsFailure,
        )
        .take(1)
        .drain<void>();
    bloc.add(
      PersonalDetailsSaveRequested(
        PersonalDetails(
          firstName: value.firstName,
          lastName: value.lastName,
          dateOfBirth: value.dateOfBirth,
          email: value.email,
          country: value.country,
          nationalNumber: value.phone.replaceAll(RegExp(r'\s+'), ''),
          avatar: original.avatar,
        ),
        photo: _photo,
      ),
    );
    await completed;
    if (mounted) {
      form.form.markAsEnabled();
      final failure = bloc.state.failure;
      if (failure is ServerFailure) {
        final fields = {
          'name': form.firstNameControl,
          'lastName': form.lastNameControl,
          'email': form.emailControl,
          'mobile': form.phoneControl,
          'areaCode': form.countryControl,
          'dob': form.dateOfBirthControl,
        };
        for (final entry in failure.fieldErrors.entries) {
          if (entry.value.isNotEmpty) {
            fields[entry.key]?.setErrors({'server': entry.value.first});
            fields[entry.key]?.markAsTouched();
          }
        }
      }
    }
  }

  String _displayPhone(PersonalDetails data) {
    final phone = data.nationalNumber;
    if (data.country.callingCode == '+971' &&
        RegExp(r'^\d{9}$').hasMatch(phone)) {
      return '${phone.substring(0, 2)} ${phone.substring(2, 5)} ${phone.substring(5)}';
    }
    return phone;
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    listener: (context, state) {
      if (state != AuthStatus.authenticated) {
        context.router.root.replaceAll([const HomeRoute()]);
      }
    },
    child: BlocConsumer<PersonalDetailsBloc, PersonalDetailsState>(
      listener: (context, state) {
        if (state is PersonalDetailsFailure && state.data != null) {
          _submitted = false;
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        } else if (state is PersonalDetailsSuccessful && _submitted) {
          _submitted = false;
          context.router.maybePop<PersonalDetails>(state.data);
        }
      },
      builder: (context, state) {
        final data = state.data;
        if (data == null) {
          return AccountEditorScaffold(
            onBack: () => context.router.maybePop(),
            body: state is PersonalDetailsFailure
                ? BaseErrorWidget(
                    failure: state.failure,
                    onRetry: () => context.read<PersonalDetailsBloc>().add(
                      PersonalDetailsRequested(),
                    ),
                  )
                : const Center(child: CircularProgressIndicator.adaptive()),
          );
        }
        final busy = state is PersonalDetailsLoading;
        return PersonalDetailsInputFormBuilder(
          model: PersonalDetailsInput(
            firstName: data.firstName,
            lastName: data.lastName,
            dateOfBirth: data.dateOfBirth,
            email: data.email,
            country: data.country,
            phone: _displayPhone(data),
          ),
          builder: (context, form, _) => AccountEditorScaffold(
            onBack: () => context.router.maybePop(),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonalDetailsForm(
                  form: form,
                  details: data,
                  photo: _photo,
                  onPhoto: _pickPhoto,
                  busy: busy,
                  pickingPhoto: _pickingPhoto,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const ValueKey('details-delete-account'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    foregroundColor: context.colors.accountDeletion,
                    side: BorderSide(
                      color: context.colors.accountDeletion.withAlpha(0x80),
                    ),
                    textStyle: AccountStyles.text(
                      context,
                      AppTypography.accountRow,
                    ).copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
                  onPressed: busy || _pickingPhoto
                      ? null
                      : () => DeleteAccountDialog.show(context),
                  icon: PersonalDetailsStyles.icon(
                    context,
                    Assets.icons.svg.accountDetails.trash,
                    size: 18,
                    color: context.colors.accountDeletion,
                  ),
                  label: Text(context.l10n.details_delete),
                ),
              ],
            ),
            footer: SizedBox(
              width: double.infinity,
              child: ReactiveFormConsumer(
                builder: (context, group, child) => BaseElevatedButton.primary(
                  key: const ValueKey('details-save'),
                  label: context.l10n.details_save,
                  loading: busy,
                  onPressed: _pickingPhoto || busy || !group.valid
                      ? null
                      : () => _save(form, data),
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
                    textStyle: AccountStyles.text(
                      context,
                      AppTypography.button,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
