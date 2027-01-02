import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../data/repositories/application_files.dart';
import '../../domain/entities/application.dart';
import '../blocs/application_documents/application_documents_bloc.dart';
import '../blocs/application_fees/application_fees_bloc.dart';
import 'application_components.dart';
import 'applications_styles.dart';

String taskReviewText(BuildContext context, TaskReview state) {
  final l = context.l10n;
  return switch (state) {
    TaskReview.pending => l.intake_waiting,
    TaskReview.submitted => l.intake_submitted_task,
    TaskReview.approved => l.app_status_approved,
    TaskReview.rejected => l.appointments_rejected,
    TaskReview.original => l.applications_original_required,
    TaskReview.unknown => l.app_status_unknown,
  };
}

enum ApplicationPanelContent { documentsAndUploads, documents, tasks }

class ApplicationDocumentsPanel extends StatefulWidget {
  const ApplicationDocumentsPanel({
    required this.item,
    required this.refresh,
    this.content = ApplicationPanelContent.documentsAndUploads,
    super.key,
  });
  final ApplicationRecord item;
  final ApplicationPanelContent content;
  final Future<void> Function() refresh;

  @override
  State<ApplicationDocumentsPanel> createState() =>
      _ApplicationDocumentsPanelState();
}

class _ApplicationDocumentsPanelState extends State<ApplicationDocumentsPanel> {
  final _documents = getIt<ApplicationDocumentsBloc>();

  @override
  void dispose() {
    _documents.close();
    super.dispose();
  }

  bool _busy = false;
  bool _confirming = false;
  bool get _active => mounted && _documents.current;

  void _message(String value) {
    if (_active) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(value)));
    }
  }

  Future<void> _download(ApplicationDocument doc) async {
    if (_busy || !_active) return;
    setState(() => _busy = true);
    final l = context.l10n;
    try {
      final completed = _documents.stream
          .where(
            (state) =>
                state is ApplicationDocumentDownloaded ||
                state is ApplicationDocumentsFailure,
          )
          .take(1)
          .drain<void>();
      _documents.add(
        ApplicationDocumentDownloadRequested(
          applicationId: widget.item.id,
          document: doc,
        ),
      );
      await completed;
      if (!_active) return;
      final state = _documents.state;
      if (state is! ApplicationDocumentDownloaded) {
        _message(l.intake_file_unavailable);
        return;
      }
      if (await getIt<ApplicationFilePicker>().save(state.file)) {
        _message(l.intake_saved);
      }
    } on Exception {
      _message(l.intake_file_unavailable);
    } finally {
      if (mounted) {
        _documents.add(const ApplicationDocumentReleased());
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _upload({
    ApplicationDocument? document,
    ApplicationTask? task,
  }) async {
    if (_busy || !_active) return;
    setState(() => _busy = true);
    final l = context.l10n;
    try {
      final file = await getIt<ApplicationFilePicker>().pick();
      if (file == null || !mounted || !_active) return;
      setState(() => _confirming = true);
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => BlocBuilder<AuthBloc, AuthStatus>(
          bloc: getIt<AuthBloc>(),
          builder: (context, _) => !_active
              ? AlertDialog(content: Text(l.applications_sign_in))
              : AlertDialog(
                  scrollable: true,
                  title: Text(
                    document == null
                        ? l.intake_confirm_upload
                        : l.intake_confirm_replace,
                  ),
                  content: Text(file.name),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(l.account_cancel),
                    ),
                    FilledButton(
                      key: const ValueKey('document-confirm'),
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(l.intake_upload),
                    ),
                  ],
                ),
        ),
      );
      if (accepted != true || !_active) return;
      setState(() => _confirming = false);
      final completed = _documents.stream
          .where(
            (state) =>
                state is ApplicationDocumentUploaded ||
                state is ApplicationDocumentsFailure,
          )
          .take(1)
          .drain<void>();
      _documents.add(
        ApplicationDocumentUploadRequested(
          applicationId: widget.item.id,
          file: file,
          document: document,
          task: task,
        ),
      );
      await completed;
      if (!_active) return;
      _message(
        _documents.state is ApplicationDocumentUploaded
            ? l.intake_uploaded
            : l.intake_transfer_error,
      );
      await widget.refresh();
    } on Exception {
      _message(l.intake_file_error);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _confirming = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final l = context.l10n;
    final rtl = ApplicationsStyles.rtl(context);
    final tasksOnly = widget.content == ApplicationPanelContent.tasks;
    final requests = item.stages
        .expand((stage) => stage.tasks)
        .where(
          (q) =>
              tasksOnly ||
              (widget.content == ApplicationPanelContent.documentsAndUploads &&
                  q.acceptsFile),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_busy && !_confirming) const LinearProgressIndicator(),
        _ItemsPanel(
          title: tasksOnly ? l.applications_tasks : l.applications_documents,
          empty: tasksOnly
              ? (item.progressUnavailable
                    ? l.intake_progress_error
                    : l.applications_tasks_empty)
              : l.applications_documents_empty,
          children: [
            for (final q in requests)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Entry(
                    title: q.label(rtl).isEmpty ? l.intake_task : q.label(rtl),
                    lines: [
                      taskReviewText(context, q.review),
                      if (q.acceptsFile) l.intake_file_help,
                    ],
                  ),
                  if (q.acceptsFile)
                    OutlinedButton(
                      key: ValueKey('application-upload-${q.id}'),
                      onPressed: _busy ? null : () => _upload(task: q),
                      child: Text(l.intake_upload),
                    ),
                ],
              ),
            if (!tasksOnly)
              for (final doc in item.documents)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Entry(
                      title: doc.transfer
                          ? l.app_transfer
                          : doc.filename.isEmpty
                          ? l.applications_document
                          : doc.filename,
                      lines: [
                        switch (doc.review) {
                          DocumentReview.pending => l.appointments_pending,
                          DocumentReview.approved => l.app_status_approved,
                          DocumentReview.rejected => l.appointments_rejected,
                          DocumentReview.originalRequired =>
                            l.applications_original_required,
                          DocumentReview.unknown => l.app_status_unknown,
                        },
                        if (doc.comment.isNotEmpty) doc.comment,
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (doc.storagePath != null)
                          TextButton(
                            key: ValueKey('application-download-${doc.id}'),
                            onPressed: _busy ? null : () => _download(doc),
                            child: Text(l.intake_download),
                          ),
                        if (doc.canReplace && !doc.transfer)
                          TextButton(
                            key: ValueKey('application-replace-${doc.id}'),
                            onPressed: _busy
                                ? null
                                : () => _upload(document: doc),
                            child: Text(l.intake_replace),
                          ),
                      ],
                    ),
                  ],
                ),
          ],
        ),
      ],
    );
  }
}

class ApplicationFeesPanel extends StatelessWidget {
  const ApplicationFeesPanel({required this.applicationId, super.key});
  final String applicationId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<ApplicationFeesBloc>()
          ..add(ApplicationFeesFetchRequested(applicationId: applicationId)),
    child: BlocBuilder<ApplicationFeesBloc, ApplicationFeesState>(
      builder: (context, state) {
        if (state is ApplicationFeesFailure) {
          return BaseErrorWidget(
            failure: state.failure,
            onRetry: () => context.read<ApplicationFeesBloc>().add(
              ApplicationFeesFetchRequested(applicationId: applicationId),
            ),
          );
        }
        final fees = state.data;
        if (fees == null) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        return _ItemsPanel(
          title: context.l10n.applications_fees,
          empty: context.l10n.applications_fees_empty,
          children: [for (final fee in fees) _fee(context, fee)],
        );
      },
    ),
  );

  Widget _fee(BuildContext context, ApplicationFee fee) {
    final l = context.l10n;
    final title = ApplicationsStyles.rtl(context) ? fee.arabicTitle : fee.title;
    // Isolate decimal strings so LTR currency codes stay together in Arabic.
    String amount(String value) => '\u2066$value ${fee.currency}\u2069';
    return _Entry(
      title: title.isEmpty ? l.applications_fee : title,
      lines: [
        switch (fee.status) {
          FeeStatus.paid => l.payments_paid,
          FeeStatus.partial => l.applications_fee_partial,
          FeeStatus.failed => l.applications_fee_failed,
          FeeStatus.pending => l.appointments_pending,
          FeeStatus.review => l.app_status_review,
          FeeStatus.rejected => l.app_status_rejected,
          FeeStatus.originalRequired => l.applications_original_required,
          FeeStatus.unknown => l.app_status_unknown,
        },
        if (fee.price == null || fee.currency == null)
          l.applications_fee_unavailable
        else
          '${l.applications_fee_amount}  ${amount(fee.price!)}',
        if (fee.paid != null && fee.currency != null)
          '${l.applications_fee_paid}  ${amount(fee.paid!)}',
        if (fee.remaining != null && fee.currency != null)
          '${l.applications_fee_remaining}  ${amount(fee.remaining!)}',
        if (fee.dueDate != null)
          l.payments_due_date(ApplicationsStyles.date(context, fee.dueDate!)),
      ],
    );
  }
}

class _ItemsPanel extends StatelessWidget {
  const _ItemsPanel({
    required this.title,
    required this.empty,
    required this.children,
  });
  final String title, empty;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ApplicationPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: ApplicationsStyles.text(
            context,
            AppTypography.applicationsSection,
          ),
        ),
        SizedBox(height: 12.0.hMax),
        if (children.isEmpty)
          Text(
            empty,
            style: ApplicationsStyles.text(
              context,
              AppTypography.applicationsNote,
            ),
          ),
        for (final child in children) ...[
          if (child != children.first) Divider(height: 24.0.hMax),
          child,
        ],
      ],
    ),
  );
}

class _Entry extends StatelessWidget {
  const _Entry({required this.title, required this.lines});
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        title,
        style: ApplicationsStyles.text(
          context,
          AppTypography.applicationsNote,
        ).copyWith(fontWeight: FontWeight.w600),
      ),
      for (final line in lines)
        Padding(
          padding: EdgeInsets.only(top: 4.0.hMax),
          child: Text(
            line,
            style: ApplicationsStyles.text(
              context,
              AppTypography.applicationsStageDescription,
              color: context.colors.accountSupportingText,
            ),
          ),
        ),
    ],
  );
}
