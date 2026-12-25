import 'dart:async';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/domain/repositories/portal_access_repository.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../../account/presentation/widgets/account_editor_scaffold.dart';
import '../../data/services/support_contact_actions.dart';
import '../../data/services/support_screenshot_picker.dart';
import '../../domain/entities/support_ticket.dart';
import '../../domain/repositories/support_repository.dart';
import '../blocs/support_cubits.dart';
import '../ui-models/support_ticket_input.dart';
import '../widgets/support_contacts.dart';
import '../widgets/support_styles.dart';
import '../widgets/support_ticket_form.dart';
import '../widgets/support_ticket_history.dart';
import '../widgets/support_ticket_tabs.dart';
import '../widgets/support_visit.dart';

@RoutePage()
class SupportScreen extends StatelessWidget {
  const SupportScreen({this.initialMessage = '', super.key});
  final String initialMessage;
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<SupportTicketsCubit>()),
      BlocProvider(create: (_) => getIt<CreateSupportTicketCubit>()),
    ],
    child: _SupportView(initialMessage: initialMessage),
  );
}

class _SupportView extends StatefulWidget {
  const _SupportView({required this.initialMessage});
  final String initialMessage;
  @override
  State<_SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<_SupportView> {
  bool _history = false,
      _picking = false,
      _attempted = false,
      _openingContact = false,
      _submitting = false;
  String? _attachmentError;
  int _submissionRevision = 0;
  SupportScreenshot? _screenshot;
  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  Future<void> _restore() async {
    try {
      final auth = getIt<AuthCubit>();
      if (auth.state == AuthStatus.unknown) await auth.restore();
      if (mounted && auth.state == AuthStatus.authenticated) {
        await context.read<SupportTicketsCubit>().load();
      }
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          const CacheFailure().localizedMessage(context),
        );
      }
    }
  }

  // Route guards do not run again when an expired session is renewed in place.
  Future<bool>? _accessCheck;
  int? _checkedRevision;
  Failure? _accessFailure;
  bool _checkingAccess = false;

  Future<bool> _recheckAccess() {
    final auth = getIt<AuthCubit>();
    final revision = auth.revision;
    if (_checkedRevision == revision && _accessCheck != null) {
      return _accessCheck!;
    }
    _checkedRevision = revision;
    setState(() {
      _checkingAccess = true;
      _accessFailure = null;
    });
    return _accessCheck = getIt<PortalAccessRepository>()
        .check(PortalFeature.support)
        .then((result) {
          if (!mounted ||
              auth.revision != revision ||
              auth.state != AuthStatus.authenticated) {
            return false;
          }
          setState(() {
            _checkingAccess = false;
            _accessFailure = result.fold((failure) => failure, (_) => null);
          });
          if (result.isRight()) {
            unawaited(context.read<SupportTicketsCubit>().load());
          }
          return result.isRight();
        });
  }

  Future<bool> _signIn() async {
    if (getIt<AuthCubit>().state == AuthStatus.authenticated) {
      return _accessCheck ?? Future.value(true);
    }
    final router = context.router.root;
    await router.push(
      SignInRoute(
        onAuthenticated: () {
          router.maybePop();
        },
      ),
    );
    if (!mounted || getIt<AuthCubit>().state != AuthStatus.authenticated) {
      return false;
    }
    return _recheckAccess();
  }

  Future<void> _openContact(SupportContact action) async {
    if (_openingContact) return;
    _openingContact = true;
    try {
      final result = await getIt<SupportContactActions>().open(action);
      if (mounted && result != SupportLinkResult.opened) {
        getIt<NavigationService>().showMessage(
          result == SupportLinkResult.notConfigured
              ? context.l10n.support_link_pending
              : context.l10n.support_launch_error,
        );
      }
    } finally {
      _openingContact = false;
    }
  }

  Future<void> _pickScreenshot() async {
    if (_picking ||
        context.read<CreateSupportTicketCubit>().state.status ==
            RequestStatus.loading) {
      return;
    }
    final revision = getIt<AuthCubit>().revision;
    setState(() {
      _picking = true;
      _attachmentError = null;
    });
    try {
      final image = await getIt<SupportScreenshotPicker>().pick();
      if (mounted && getIt<AuthCubit>().revision == revision && image != null) {
        setState(() => _screenshot = image);
      }
    } on ProfilePhotoException catch (error) {
      if (mounted && getIt<AuthCubit>().revision == revision) {
        setState(
          () => _attachmentError = error.reason == ProfilePhotoError.tooLarge
              ? context.l10n.details_photo_size
              : context.l10n.details_photo_format,
        );
      }
    } on Exception {
      if (mounted && getIt<AuthCubit>().revision == revision) {
        setState(() => _attachmentError = context.l10n.details_photo_error);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit(SupportTicketFormInputForm form) async {
    final cubit = context.read<CreateSupportTicketCubit>();
    if (_submitting ||
        _picking ||
        cubit.state.status == RequestStatus.loading) {
      return;
    }
    setState(() => _attempted = true);
    form.messageControl.updateValue(form.messageControl.value?.trim());
    form.form.markAllAsTouched();
    if (!form.form.valid) return;
    final revision = ++_submissionRevision;
    setState(() => _submitting = true);
    try {
      if (!await _signIn() || !mounted || revision != _submissionRevision) {
        return;
      }
      final input = form.model;
      FocusManager.instance.primaryFocus?.unfocus();
      form.form.markAsDisabled();
      await cubit.submit(
        SupportTicketInput(topic: input.topic!, message: input.message),
        screenshot: _screenshot,
      );
    } finally {
      if (mounted && revision == _submissionRevision) {
        form.form.markAsEnabled();
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => SupportTicketFormInputFormBuilder(
    model: SupportTicketFormInput(
      message: widget.initialMessage,
      topic: widget.initialMessage.isEmpty ? null : SupportTopic.other,
    ),
    builder: (context, form, _) => MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthStatus>(
          bloc: getIt<AuthCubit>(),
          listenWhen: (previous, current) =>
              previous == AuthStatus.authenticated ||
              current == AuthStatus.authenticated,
          listener: (context, status) {
            if (status == AuthStatus.authenticated) {
              unawaited(_recheckAccess());
            } else {
              _checkedRevision = null;
              _accessCheck = null;
              _checkingAccess = false;
              _accessFailure = null;
              context.read<SupportTicketsCubit>().reset();
              context.read<CreateSupportTicketCubit>().reset();
              form.form.reset(value: {'topic': null, 'message': ''});
              form.form.markAsEnabled();
              setState(() {
                _submissionRevision++;
                _submitting = false;
                _screenshot = null;
                _attachmentError = null;
                _attempted = false;
              });
            }
          },
        ),
        BlocListener<CreateSupportTicketCubit, RequestState<SupportTicket>>(
          listener: (context, state) {
            if (state.status == RequestStatus.success) {
              form.form.reset(value: {'topic': null, 'message': ''});
              form.form.markAsEnabled();
              setState(() {
                _screenshot = null;
                _attachmentError = null;
                _attempted = false;
                _history = true;
              });
              context.read<SupportTicketsCubit>().load(refresh: true);
              getIt<NavigationService>().showMessage(
                context.l10n.support_ticket_opened,
              );
            }
          },
        ),
      ],
      child:
          BlocBuilder<SupportTicketsCubit, RequestState<List<SupportTicket>>>(
            builder: (context, tickets) =>
                BlocBuilder<
                  CreateSupportTicketCubit,
                  RequestState<SupportTicket>
                >(
                  builder: (context, submission) => AccountEditorScaffold(
                    title: context.l10n.support_title,
                    description: context.l10n.support_description,
                    headerGap: 16,
                    descriptionGap: 4,
                    bodyGap: 24,
                    footerGap: 0,
                    bottomGap: 40,
                    backLabel: context.l10n.support_back,
                    backButtonKey: const ValueKey('support-back'),
                    onBack: () => context.router.maybePop(),
                    body: _checkingAccess
                        ? const Center(
                            child: CircularProgressIndicator.adaptive(),
                          )
                        : _accessFailure != null
                        ? BaseErrorWidget(
                            key: const ValueKey('support-access-error'),
                            failure: _accessFailure,
                            onRetry: () {
                              _accessCheck = null;
                              unawaited(_recheckAccess());
                            },
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SupportContacts(onOpen: _openContact),
                              SizedBox(height: 28.0.hMax),
                              SupportStyles.heading(
                                context,
                                context.l10n.support_tickets,
                              ),
                              SizedBox(height: 12.0.hMax),
                              SupportTicketTabs(
                                history: _history,
                                count: tickets.data?.length,
                                onSelected: (value) {
                                  setState(() => _history = value);
                                  if (value &&
                                      getIt<AuthCubit>().state ==
                                          AuthStatus.authenticated) {
                                    context.read<SupportTicketsCubit>().load(
                                      refresh: true,
                                    );
                                  }
                                },
                              ),
                              SizedBox(height: 16.0.hMax),
                              if (_history)
                                SupportTicketHistory(
                                  authenticated:
                                      getIt<AuthCubit>().state ==
                                      AuthStatus.authenticated,
                                  cubit: context.read<SupportTicketsCubit>(),
                                  onSignIn: () {
                                    _signIn();
                                  },
                                )
                              else
                                SupportTicketForm(
                                  form: form,
                                  attachmentsSupported:
                                      getIt<SupportRepository>()
                                          .supportsAttachments,
                                  busy:
                                      _submitting ||
                                      submission.status ==
                                          RequestStatus.loading,
                                  picking: _picking,
                                  screenshot: _screenshot,
                                  onPick: _pickScreenshot,
                                  onRemove: () =>
                                      setState(() => _screenshot = null),
                                  onSubmit: () => _submit(form),
                                  onTopicChanged: () => setState(() {}),
                                  error:
                                      _attachmentError ??
                                      (submission.status ==
                                              RequestStatus.failure
                                          ? _submissionError(
                                              context,
                                              submission.failure!,
                                            )
                                          : _attempted &&
                                                form.topicControl.value == null
                                          ? context.l10n.support_required
                                          : null),
                                ),
                              SizedBox(height: 28.0.hMax),
                              SupportVisit(onOpen: _openContact),
                            ],
                          ),
                  ),
                ),
          ),
    ),
  );

  String _submissionError(BuildContext context, Failure failure) {
    if (failure is ServerFailure &&
        ((failure.statusCode ?? 0) >= 500 ||
            failure.errorCode == ServerErrorCode.timeout ||
            failure.errorCode == ServerErrorCode.noInternetConnection ||
            (failure.errorCode == ServerErrorCode.invalidData &&
                failure.statusCode == null))) {
      return context.l10n.support_creation_uncertain;
    }
    return failure.localizedMessage(context);
  }
}
