import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../data/repositories/application_task_answers.dart';
import '../../domain/entities/application.dart';
import '../blocs/application_answer/application_answer_bloc.dart';
import '../widgets/application_components.dart';
import '../widgets/applications_styles.dart';

class ApplicationAnswerScreen extends StatefulWidget {
  const ApplicationAnswerScreen({
    required this.application,
    required this.task,
    required this.answers,
    super.key,
  });

  final ApplicationRecord application;
  final ApplicationTask task;
  final ApplicationTaskAnswers answers;

  @override
  State<ApplicationAnswerScreen> createState() =>
      _ApplicationAnswerScreenState();
}

class _ApplicationAnswerScreenState extends State<ApplicationAnswerScreen> {
  late final _answer = getIt<ApplicationAnswerBloc>(param1: widget.answers);
  final _text = TextEditingController();
  final _scroll = ScrollController();
  DateTime? _slot;
  bool _review = false, _sending = false;
  String? _error;

  bool get _appointment =>
      widget.task.responseType == TaskResponseType.appointment;

  @override
  void dispose() {
    _answer.close();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _showReview(bool review, {String? error}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _review = review;
      _error = error;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _proceed({required bool send}) {
    if (_sending || send != _review || !widget.answers.active) return;
    final l = context.l10n;
    if (_appointment &&
        !widget.answers.available(widget.task).contains(_slot)) {
      _showReview(false, error: l.task_pick_required);
      return;
    }
    if (!_appointment && _text.text.trim().isEmpty) {
      _showReview(
        false,
        error: widget.task.responseType == TaskResponseType.select
            ? l.app_select_option
            : l.task_required,
      );
      return;
    }
    if (!send) {
      _showReview(true);
      return;
    }
    setState(() => _sending = true);
    _answer.add(
      ApplicationAnswerSubmitted(
        applicationId: widget.application.id,
        task: widget.task,
        text: _text.text,
        slot: _slot,
      ),
    );
  }

  void _onResult(BuildContext context, ApplicationAnswerState state) {
    if (state is ApplicationAnswerLoading || !widget.answers.active) return;
    final l = context.l10n;
    if (state case ApplicationAnswerFailure(:final result)) {
      _sending = false;
      _showReview(
        false,
        error: result == AnswerResult.invalid
            ? l.intake_check_fields
            : l.task_check_failed,
      );
      return;
    }
    if (state case ApplicationAnswerCompleted(:final result)) {
      Navigator.of(context).pop(result);
    }
  }

  String _when(DateTime slot) {
    final locale = Localizations.localeOf(context).languageCode;
    final day = DateFormat.yMMMEd(locale).format(slot);
    return '$day · ${DateFormat.Hm(locale).format(slot)}';
  }

  List<Widget> _meetingFields() {
    final l = context.l10n;
    final slots = widget.answers.available(widget.task);
    return [
      Text(
        widget.task.meeting == TaskMeeting.physical
            ? l.appointments_office
            : l.appointments_video,
        style: context.titleMedium,
      ),
      if (widget.task.location.isNotEmpty) Text(widget.task.location),
      const SizedBox(height: 16),
      if (_review) ...[
        Text(l.appointments_time, style: context.bodySmall),
        Text(_when(_slot!), style: context.titleMedium),
        const SizedBox(height: 12),
        Text(l.task_appointment_notice),
      ] else if (slots.isEmpty)
        Text(l.task_no_slots)
      else ...[
        Text(l.task_slots, style: context.bodyMedium),
        const SizedBox(height: 6),
        RadioGroup<DateTime>(
          groupValue: _slot,
          onChanged: (value) => setState(() {
            _slot = value;
            _error = null;
          }),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final slot in slots)
                  RadioListTile<DateTime>(
                    key: ValueKey('task-slot-${slot.toIso8601String()}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(_when(slot), style: context.bodyMedium),
                    value: slot,
                  ),
              ],
            ),
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rtl = ApplicationsStyles.rtl(context);
    final app = widget.application;
    return BlocListener<ApplicationAnswerBloc, ApplicationAnswerState>(
      bloc: _answer,
      listener: _onResult,
      child: BlocBuilder<AuthBloc, AuthStatus>(
        bloc: getIt<AuthBloc>(),
        builder: (context, _) {
          final active = widget.answers.active;
          return PopScope(
            canPop: !_sending || !active,
            child: Scaffold(
              appBar: AppBar(
                automaticallyImplyLeading: false,
                leading: _sending && active ? null : const CloseButton(),
                title: Text(
                  _appointment
                      ? (_review ? l.booking_review : l.task_choose)
                      : (_review ? l.task_review : l.task_answer),
                  style: context.titleMedium,
                ),
              ),
              body: SafeArea(
                child: !active
                    ? Center(child: Text(l.applications_sign_in))
                    : Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: ListView(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                            children: [
                              Text(
                                '${app.reference ?? app.id} · ${app.label(rtl)}',
                                style: context.bodySmall?.copyWith(
                                  color: context.colors.accountSupportingText,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                widget.task.label(rtl),
                                style: context.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (_appointment || _review)
                                ApplicationPanel(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: _appointment
                                        ? _meetingFields()
                                        : [
                                            Text(
                                              l.intake_answer,
                                              style: context.bodySmall,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              _text.text.trim(),
                                              style: context.bodyLarge,
                                            ),
                                          ],
                                  ),
                                )
                              else if (widget.task.responseType ==
                                  TaskResponseType.select)
                                RadioGroup<String>(
                                  groupValue: _text.text,
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _text.text = value);
                                    }
                                  },
                                  child: Column(
                                    children: [
                                      for (final choice in widget.task.choices)
                                        RadioListTile<String>(
                                          value: rtl ? choice.ar : choice.en,
                                          title: Text(
                                            rtl ? choice.ar : choice.en,
                                          ),
                                        ),
                                    ],
                                  ),
                                )
                              else
                                TextField(
                                  key: const ValueKey('task-text'),
                                  controller: _text,
                                  minLines: 3,
                                  maxLines: 8,
                                  keyboardType: TextInputType.multiline,
                                  decoration: InputDecoration(
                                    hintText: l.intake_answer,
                                    filled: true,
                                    fillColor:
                                        context.colors.accountCardSurface,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  onChanged: (_) {
                                    if (_error != null) {
                                      setState(() => _error = null);
                                    }
                                  },
                                ),
                              if (_error != null) ...[
                                const SizedBox(height: 12),
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    _error!,
                                    style: context.bodyMedium?.copyWith(
                                      color: context.colors.error,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),
                              if (_review) ...[
                                BaseElevatedButton.primary(
                                  key: const ValueKey('task-send'),
                                  label: _appointment
                                      ? l.booking_send
                                      : l.task_send,
                                  loading: _sending,
                                  onPressed: () => _proceed(send: true),
                                ),
                                const SizedBox(height: 12),
                                BaseElevatedButton.outline(
                                  key: const ValueKey('task-edit'),
                                  label: _appointment
                                      ? l.booking_edit
                                      : l.task_edit,
                                  onPressed: _sending
                                      ? null
                                      : () => _showReview(false),
                                ),
                              ] else if (!_appointment ||
                                  widget.answers
                                      .available(widget.task)
                                      .isNotEmpty)
                                BaseElevatedButton.primary(
                                  key: const ValueKey('task-review'),
                                  label: _appointment
                                      ? l.booking_review
                                      : l.task_review,
                                  onPressed: () => _proceed(send: false),
                                ),
                            ],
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
}
