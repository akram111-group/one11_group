import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../../account/presentation/widgets/account_editor_scaffold.dart';
import '../../data/services/support_contact_actions.dart';
import '../../data/services/support_screenshot_picker.dart';
import '../../domain/entities/support_ticket.dart';
import '../blocs/create_support_ticket/create_support_ticket_bloc.dart';
import '../blocs/support_contacts/support_contacts_bloc.dart';
import '../blocs/support_access/support_access_bloc.dart';
import '../blocs/support_tickets/support_tickets_bloc.dart';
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
      BlocProvider(
        create: (_) =>
            getIt<SupportContactsBloc>()..add(SupportContactsRequested()),
      ),
      BlocProvider(create: (_) => getIt<SupportAccessBloc>()),
      BlocProvider(create: (_) => getIt<SupportTicketsBloc>()),
      BlocProvider(create: (_) => getIt<CreateSupportTicketBloc>()),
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
      final auth = getIt<AuthBloc>();
      if (auth.state == AuthStatus.unknown) await auth.restore();
      if (mounted && auth.state == AuthStatus.authenticated) {
        context.read<SupportTicketsBloc>().add(SupportTicketsRequested());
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
  Future<bool> _recheckAccess() {
    final access = context.read<SupportAccessBloc>();
    final revision = access.auth.revision;
    if (_checkedRevision == revision && _accessCheck != null) {
      return _accessCheck!;
    }
    _checkedRevision = revision;
    final checked = access.stream
        .where((state) => state is! SupportAccessLoading)
        .take(1)
        .drain<void>();
    access.add(SupportAccessRequested(revision: revision));
    return _accessCheck = checked.then((_) {
      if (!mounted ||
          !access.current(revision) ||
          access.state is! SupportAccessSuccessful) {
        return false;
      }
      context.read<SupportTicketsBloc>().add(SupportTicketsRequested());
      return true;
    });
  }

  Future<bool> _signIn() async {
    if (getIt<AuthBloc>().state == AuthStatus.authenticated) {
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
    if (!mounted || getIt<AuthBloc>().state != AuthStatus.authenticated) {
      return false;
    }
    return _recheckAccess();
  }

  Future<void> _openContact(SupportContact action) async {
    if (_openingContact) return;
    _openingContact = true;
    try {
      final result = await getIt<SupportContactActions>().open(
        action,
        config: context.read<SupportContactsBloc>().state.data,
      );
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

  void _selectHistory(bool value) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_history != value) setState(() => _history = value);
    if (value && getIt<AuthBloc>().state == AuthStatus.authenticated) {
      context.read<SupportTicketsBloc>().add(SupportTicketsRequested());
    }
  }

  Future<void> _pickScreenshot() async {
    if (_picking ||
        context.read<CreateSupportTicketBloc>().state
            is CreateSupportTicketLoading) {
      return;
    }
    final revision = getIt<AuthBloc>().revision;
    setState(() {
      _picking = true;
      _attachmentError = null;
    });
    try {
      final image = await getIt<SupportScreenshotPicker>().pick();
      if (mounted && getIt<AuthBloc>().revision == revision && image != null) {
        setState(() => _screenshot = image);
      }
    } on ProfilePhotoException catch (error) {
      if (mounted && getIt<AuthBloc>().revision == revision) {
        setState(
          () => _attachmentError = error.reason == ProfilePhotoError.tooLarge
              ? context.l10n.details_photo_size
              : context.l10n.support_image_format,
        );
      }
    } on Exception {
      if (mounted && getIt<AuthBloc>().revision == revision) {
        setState(() => _attachmentError = context.l10n.details_photo_error);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit(SupportTicketFormInputForm form) async {
    final bloc = context.read<CreateSupportTicketBloc>();
    if (_submitting || _picking || bloc.state is CreateSupportTicketLoading) {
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
      final completed = bloc.stream
          .where((state) => state is! CreateSupportTicketLoading)
          .take(1)
          .drain<void>();
      bloc.add(
        CreateSupportTicketRequested(
          SupportTicketInput(topic: input.topic!, message: input.message),
          screenshot: _screenshot,
        ),
      );
      await completed;
    } finally {
      if (mounted && revision == _submissionRevision) {
        form.form.markAsEnabled();
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = context.watch<SupportAccessBloc>().state;
    return SupportTicketFormInputFormBuilder(
      model: SupportTicketFormInput(
        message: widget.initialMessage,
        topic: widget.initialMessage.isEmpty ? null : SupportTopic.other,
      ),
      builder: (context, form, _) => MultiBlocListener(
        listeners: [
          BlocListener<AuthBloc, AuthStatus>(
            bloc: getIt<AuthBloc>(),
            listenWhen: (previous, current) =>
                previous == AuthStatus.authenticated ||
                current == AuthStatus.authenticated,
            listener: (context, status) {
              if (status == AuthStatus.authenticated) {
                unawaited(_recheckAccess());
              } else {
                _checkedRevision = null;
                _accessCheck = null;
                context.read<SupportAccessBloc>().add(
                  const SupportAccessCleared(),
                );
                context.read<SupportTicketsBloc>().add(SupportTicketsReset());
                context.read<CreateSupportTicketBloc>().add(
                  CreateSupportTicketReset(),
                );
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
          BlocListener<CreateSupportTicketBloc, CreateSupportTicketState>(
            listener: (context, state) {
              if (state is CreateSupportTicketSuccessful) {
                form.form.reset(value: {'topic': null, 'message': ''});
                form.form.markAsEnabled();
                setState(() {
                  _screenshot = null;
                  _attachmentError = null;
                  _attempted = false;
                  _history = true;
                });
                context.read<SupportTicketsBloc>().add(
                  SupportTicketsRequested(refresh: true),
                );
                getIt<NavigationService>().showMessage(
                  context.l10n.support_ticket_opened,
                );
              }
            },
          ),
        ],
        child: BlocBuilder<SupportTicketsBloc, SupportTicketsState>(
          builder: (context, tickets) =>
              BlocBuilder<CreateSupportTicketBloc, CreateSupportTicketState>(
                builder: (context, submission) => PopScope(
                  canPop: !_history,
                  onPopInvokedWithResult: (popped, _) {
                    if (!popped && _history) _selectHistory(false);
                  },
                  child: AccountEditorScaffold(
                    key: ValueKey(_history),
                    title: _history
                        ? context.l10n.support_tickets
                        : context.l10n.support_title,
                    description: context.l10n.support_description,
                    headerGap: _history ? 24 : 16,
                    descriptionGap: _history ? 8 : 4,
                    bodyGap: _history ? 21 : 24,
                    footerGap: 0,
                    bottomGap: 40,
                    backLabel: context.l10n.support_back,
                    backButtonKey: const ValueKey('support-back'),
                    backInset: _history ? 16 : 20,
                    backIcon: _history
                        ? SupportStyles.icon(
                            context,
                            Assets.icons.svg.support.ticketBack,
                            size: 21,
                            directional: true,
                          )
                        : null,
                    onBack: _history
                        ? () => _selectHistory(false)
                        : () => context.router.maybePop(),
                    body: access is SupportAccessLoading
                        ? const Center(
                            child: CircularProgressIndicator.adaptive(),
                          )
                        : access is SupportAccessFailure
                        ? BaseErrorWidget(
                            key: const ValueKey('support-access-error'),
                            failure: access.failure,
                            onRetry: () {
                              _accessCheck = null;
                              unawaited(_recheckAccess());
                            },
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!_history) ...[
                                SupportContacts(onOpen: _openContact),
                                SizedBox(height: 28.0.hMax),
                                SupportStyles.heading(
                                  context,
                                  context.l10n.support_tickets,
                                ),
                                SizedBox(height: 12.0.hMax),
                              ],
                              SupportTicketTabs(
                                history: _history,
                                count: tickets.page?.total,
                                onSelected: _selectHistory,
                              ),
                              SizedBox(
                                height: _history ? 11.0.hMax : 16.0.hMax,
                              ),
                              if (_history)
                                SupportTicketHistory(
                                  authenticated:
                                      getIt<AuthBloc>().state ==
                                      AuthStatus.authenticated,
                                  bloc: context.read<SupportTicketsBloc>(),
                                  onSignIn: () {
                                    _signIn();
                                  },
                                )
                              else ...[
                                SupportTicketForm(
                                  form: form,
                                  attachmentsSupported: context
                                      .read<CreateSupportTicketBloc>()
                                      .supportsAttachments,
                                  busy:
                                      _submitting ||
                                      submission is CreateSupportTicketLoading,
                                  picking: _picking,
                                  screenshot: _screenshot,
                                  onPick: _pickScreenshot,
                                  onRemove: () {
                                    if (_uploadUnavailable(
                                      submission.failure,
                                    )) {
                                      context
                                          .read<CreateSupportTicketBloc>()
                                          .add(CreateSupportTicketReset());
                                    }
                                    setState(() => _screenshot = null);
                                  },
                                  onSubmit: () => _submit(form),
                                  onTopicChanged: () => setState(() {}),
                                  error:
                                      _attachmentError ??
                                      (submission is CreateSupportTicketFailure
                                          ? _submissionError(
                                              context,
                                              submission.failure,
                                            )
                                          : _attempted &&
                                                form.topicControl.value == null
                                          ? context.l10n.support_required
                                          : null),
                                ),
                                SizedBox(height: 28.0.hMax),
                                SupportVisit(onOpen: _openContact),
                              ],
                            ],
                          ),
                  ),
                ),
              ),
        ),
      ),
    );
  }

  // The mobile API documents 503 for screenshot storage failures. A 503
  // can also come from a gateway, so never assume it is safe to resend.
  bool _uploadUnavailable(Failure? failure) =>
      _screenshot != null &&
      failure is ServerFailure &&
      failure.statusCode == 503;

  String _submissionError(BuildContext context, Failure failure) {
    if (_uploadUnavailable(failure)) {
      return context.l10n.support_upload_unavailable;
    }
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
