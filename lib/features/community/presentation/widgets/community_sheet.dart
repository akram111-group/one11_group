import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../account/data/services/profile_photo_picker.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../domain/entities/community_setup.dart';
import '../blocs/community/community_bloc.dart';
import '../ui-models/community_input.dart';
import 'community_form.dart';
import 'community_styles.dart';

class CommunitySheet extends StatefulWidget {
  const CommunitySheet({super.key});
  static Future<bool> show(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final auth = getIt<AuthBloc>();
    if (auth.state == AuthStatus.unknown) {
      try {
        await auth.restore();
      } on Exception {
        if (context.mounted) {
          getIt<NavigationService>().showMessage(
            const CacheFailure().localizedMessage(context),
          );
        }
        return false;
      }
    }
    if (!context.mounted) return false;
    if (auth.state != AuthStatus.authenticated) {
      await context.router.root.push(SignInRoute());
      return false;
    }
    final success = context.l10n.community_success;
    final joined = await BaseSheet.show<bool>(
      context,
      useRootNavigator: true,
      showDragHandle: false,
      padding: EdgeInsetsDirectional.fromSTEB(
        24.0.wMin,
        24.0.hMax,
        24.0.wMin,
        math.max(0, 32.0.hMax - MediaQuery.viewPaddingOf(context).bottom),
      ),
      builder: (_) => BlocProvider(
        create: (_) => getIt<CommunityBloc>()..add(CommunityRequested()),
        child: const CommunitySheet(),
      ),
    );
    if (joined == true) getIt<NavigationService>().showMessage(success);
    return joined == true;
  }

  @override
  State<CommunitySheet> createState() => _CommunitySheetState();
}

class _CommunitySheetState extends State<CommunitySheet> {
  ProfilePhotoUpload? _photo;
  bool _picking = false, _attempted = false;
  String? _photoError;
  Future<void> _pickPhoto() async {
    if (_picking || context.read<CommunityBloc>().state is CommunityLoading) {
      return;
    }
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final photo = await getIt<ProfilePhotoPicker>().pick();
      if (mounted && photo != null) setState(() => _photo = photo);
    } on ProfilePhotoException catch (error) {
      if (mounted) {
        setState(
          () => _photoError = error.reason == ProfilePhotoError.tooLarge
              ? context.l10n.details_photo_size
              : context.l10n.details_photo_format,
        );
      }
    } on Exception {
      if (mounted) {
        setState(() => _photoError = context.l10n.details_photo_error);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _join(CommunityInputForm form, CommunitySetup setup) async {
    final bloc = context.read<CommunityBloc>();
    if (_picking || bloc.state is CommunityLoading) return;
    setState(() => _attempted = true);
    form.occupationControl.updateValue(form.occupationControl.value?.trim());
    form.form.markAllAsTouched();
    if (!form.form.valid) return;
    final input = form.model;
    if (!setup.nationalities.any((c) => c.id == input.nationalityId) ||
        !setup.communities.any((c) => c.id == input.communityId)) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    form.form.markAsDisabled();
    final completed = bloc.stream
        .where(
          (state) => state is CommunitySuccessful || state is CommunityFailure,
        )
        .take(1)
        .drain<void>();
    bloc.add(
      CommunityJoinRequested(
        CommunityMembershipInput(
          nationalityId: input.nationalityId!,
          communityId: input.communityId!,
          occupation: input.occupation.isEmpty ? null : input.occupation,
        ),
        photo: _photo,
      ),
    );
    await completed;
    if (mounted) {
      form.form.markAsEnabled();
      final failure = bloc.state.failure;
      if (failure is ServerFailure) {
        final controls = {
          'nationality': form.nationalityIdControl,
          'social_community_id': form.communityIdControl,
          'job_title': form.occupationControl,
        };
        for (final error in failure.fieldErrors.entries) {
          if (error.value.isNotEmpty) {
            controls[error.key]?.setErrors({'server': error.value.first});
            controls[error.key]?.markAsTouched();
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    listener: (context, status) {
      if (status != AuthStatus.authenticated) Navigator.of(context).pop(false);
    },
    child: Column(
      key: const ValueKey('community-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48.0.wMin,
              height: 48.0.wMin,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.theme.brightness == Brightness.light
                    ? context.colors.gold100
                    : context.colors.gold900,
              ),
              child: CommunityStyles.icon(
                context,
                Assets.icons.svg.community.members,
                size: 26,
                color: context.theme.brightness == Brightness.light
                    ? context.colors.warmGray800
                    : context.colors.onSurface,
              ),
            ),
            const Spacer(),
            IconButton(
              key: const ValueKey('community-close'),
              tooltip: context.l10n.community_close,
              onPressed: () => Navigator.of(context).pop(false),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              alignment: AlignmentDirectional.topEnd,
              icon: Container(
                width: 36.0.wMin,
                height: 36.0.wMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.colors.accountCardSurface,
                ),
                child: CommunityStyles.icon(
                  context,
                  Assets.icons.svg.community.close,
                  size: 16,
                  color: context.colors.onSurface,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.0.hMax),
        Semantics(
          header: true,
          child: Text(
            context.l10n.home_join_community,
            style: CommunityStyles.text(context, AppTypography.communityTitle),
          ),
        ),
        SizedBox(height: 6.0.hMax),
        Text(
          context.l10n.community_description,
          style: CommunityStyles.text(
            context,
            AppTypography.communityDescription,
            color: context.colors.secondaryText,
          ),
        ),
        SizedBox(height: 20.0.hMax),
        BlocConsumer<CommunityBloc, CommunityState>(
          listener: (context, state) {
            if (state is CommunitySuccessful && state.data?.joined == true) {
              Navigator.of(context).pop(true);
            }
          },
          builder: (context, state) {
            final setup = state.data?.setup;
            if (setup == null) {
              return BlocBuilder<CommunityBloc, CommunityState>(
                bloc: context.read<CommunityBloc>(),
                builder: (context, state) {
                  if (state is CommunityInitial) return const SizedBox.shrink();
                  if (state is CommunityLoading) {
                    return const Center(
                      child: CircularProgressIndicator.adaptive(),
                    );
                  }
                  if (state is CommunityFailure) {
                    return BaseErrorWidget(
                      failure: state.failure,
                      onRetry: () => context.read<CommunityBloc>().add(
                        CommunityRequested(),
                      ),
                    );
                  }

                  return const SizedBox.shrink();
                },
              );
            }
            return CommunityInputFormBuilder(
              model: CommunityInput(
                nationalityId:
                    setup.nationalities.any((c) => c.id == setup.nationalityId)
                    ? setup.nationalityId
                    : null,
                communityId:
                    setup.communities.any((c) => c.id == setup.communityId)
                    ? setup.communityId
                    : null,
                occupation: setup.occupation,
              ),
              builder: (context, form, _) => ReactiveFormConsumer(
                builder: (context, group, child) => CommunityForm(
                  form: form,
                  setup: setup,
                  photo: _photo,
                  picking: _picking,
                  busy: state is CommunityLoading,
                  onPhoto: _pickPhoto,
                  onNationalityChanged: (nationality) {
                    if (setup.nationalityId == nationality &&
                        setup.communities.isNotEmpty &&
                        state is! CommunityFailure) {
                      return;
                    }
                    FocusManager.instance.primaryFocus?.unfocus();
                    form.communityIdControl.reset();
                    context.read<CommunityBloc>().add(
                      CommunityNationalitySelected(
                        nationality,
                        occupation: form.occupationControl.value ?? '',
                      ),
                    );
                  },
                  onJoin: () => _join(form, setup),
                  error:
                      _photoError ??
                      (state is CommunityFailure
                          ? state.failure.localizedMessage(context)
                          : _attempted &&
                                (!form.nationalityIdControl.valid ||
                                    !form.communityIdControl.valid)
                          ? context.l10n.community_required
                          : null),
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}
