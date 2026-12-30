import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../../services/domain/entities/service_detail.dart';
import '../../data/models/family_member_draft.dart';
import '../../data/repositories/application_files.dart';
import '../../data/repositories/application_intake_repository.dart';
import '../../domain/entities/application_intake.dart';
import '../blocs/application_intake_options/application_intake_options_bloc.dart';
import '../blocs/application_questions/application_questions_bloc.dart';
import '../blocs/application_submission/application_submission_bloc.dart';
import '../widgets/application_session.dart';
import '../widgets/applications_styles.dart';
import '../widgets/intake_choices.dart';
import 'family_member_screen.dart';

class ApplicationIntakeScreen extends StatefulWidget {
  const ApplicationIntakeScreen._(this.service);
  final PublicService service;
  static Future<void> open(BuildContext context, PublicService service) async {
    final auth = getIt<AuthBloc>();
    if (auth.state != AuthStatus.authenticated) {
      final router = context.router.root;
      await router.push(SignInRoute(onAuthenticated: () => router.maybePop()));
    }
    if (!context.mounted || auth.state != AuthStatus.authenticated) return;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ApplicationIntakeScreen._(service),
      ),
    );
  }

  @override
  State<ApplicationIntakeScreen> createState() => _IntakeState();
}

class _IntakeState extends State<ApplicationIntakeScreen> {
  ApplicationIntakeRepository get _repo => _options.applicationIntakeRepository;
  final _options = getIt<ApplicationIntakeOptionsBloc>();
  late final _questionBloc = getIt<ApplicationQuestionsBloc>(param1: _repo);
  late final _submission = getIt<ApplicationSubmissionBloc>(param1: _repo);
  final _scroll = ScrollController();
  final _first = TextEditingController(), _last = TextEditingController();
  final _transfer = TextEditingController();
  final _files = <ApplicationFile>[];
  final _members = <FamilyMemberDraft>[];
  bool _family = false;
  bool _editingMember = false;
  int get _totalBytes =>
      _files.fold<int>(0, (n, f) => n + f.bytes.length) +
      (_family ? _members.fold<int>(0, (n, m) => n + m.bytes) : 0);

  final _answers = <int, String>{};
  List<FormQuestion>? _questions;
  String? _nationality, _residence, _type, _package, _error, _receipt;
  DateTime? _dob;
  int? _destination;
  bool _busy = false, _review = false, _uncertain = false;
  bool get _visa => widget.service == PublicService.visaApplication;
  bool get _active => mounted && _repo.current;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _options.add(
      ApplicationIntakeOptionsFetchRequested(service: widget.service),
    );
  }

  void _onOptions(BuildContext context, ApplicationIntakeOptionsState state) {
    if (!_active) return;
    if (state case ApplicationIntakeOptionsSuccessful(:final data?)) {
      _first.text = data.applicant.first;
      _last.text = data.applicant.last;
      _dob = data.applicant.birth;
    }
  }

  @override
  void dispose() {
    _transfer.dispose();
    _first.dispose();
    _last.dispose();
    _scroll.dispose();
    _questionBloc.close();
    _submission.close();
    _options.close();
    super.dispose();
  }

  Future<T?> _choose<T>(String label, Map<T, String> values) async {
    FocusScope.of(context).unfocus();
    return BaseSheet.show<T>(
      context,
      scrollable: false,
      showDragHandle: true,
      builder: (context) => SearchableOptionList<T>(
        items: values.keys.toList(),
        searchTerms: (id) => [values[id]!],
        searchEnabled: values.length >= 8,
        header: Text(label, style: context.titleMedium),
        itemBuilder: (context, id) => ListTile(
          key: ValueKey('intake-choice-$id'),
          title: Text(values[id]!),
          onTap: () => Navigator.pop(context, id),
        ),
      ),
    );
  }

  void _destinationChanged(int id) {
    if (!_active || _busy) return;
    setState(() {
      _destination = id;
      _answers.clear();
      _questions = null;
      _busy = true;
      _error = null;
    });
    _questionBloc.add(ApplicationQuestionsRequested(destination: id));
  }

  void _onQuestions(BuildContext context, ApplicationQuestionsState state) {
    if (state is ApplicationQuestionsLoading || !_active) return;
    setState(() {
      _busy = false;
      _questions = state.data;
    });
  }

  Future<void> _birthDate() async {
    final now = DateTime.now();
    final latest = DateTime(now.year - 18, now.month, now.day);
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: latest,
      initialDate: _dob != null && adultOn(_dob!, now) ? _dob : latest,
    );
    if (value != null && _active) setState(() => _dob = value);
  }

  Future<void> _pick() async {
    final l = context.l10n;
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await getIt<ApplicationFilePicker>().pick(
        maxBytes: _repo.fileLimit,
      );
      if (!_active || file == null) return;
      if (_totalBytes + file.bytes.length >
          ApplicationIntakeRepository.attachmentLimit) {
        _setPage(error: l.intake_limit);
        return;
      }
      setState(() {
        _files.add(file);
        _error = null;
      });
    } on Exception {
      if (_active) _setPage(error: l.app_file_limit(_repo.fileLimitMb));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editMember([int? index]) async {
    if (!_active || _busy || _editingMember) return;
    _editingMember = true;
    FocusScope.of(context).unfocus();
    try {
      final old = index == null ? null : _members[index];
      final result = await Navigator.of(context).push<FamilyMemberDraft>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => FamilyMemberScreen(
            visa: _visa,
            repo: _repo,
            initial: old,
            otherBytes: _totalBytes - (old?.bytes ?? 0),
          ),
        ),
      );
      if (!_active || result == null) return;
      setState(() {
        if (index == null) {
          _members.add(result);
        } else {
          _members[index] = result;
        }
        _error = null;
      });
    } finally {
      _editingMember = false;
    }
  }

  Future<void> _removeMember(int index) async {
    final l = context.l10n;
    final remove = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.intake_member_remove),
        content: Text(l.intake_member_delete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.account_cancel),
          ),
          TextButton(
            key: const ValueKey('member-confirm-remove'),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.remove_action),
          ),
        ],
      ),
    );
    if (_active && remove == true) setState(() => _members.removeAt(index));
  }

  Widget _memberCard(int index, FamilyMemberDraft member) {
    final l = context.l10n;
    final relation = relationshipLabels(context)[member.relationship]!;
    final gender = genderLabels(context)[member.gender];
    return Material(
      key: ValueKey('member-card-$index'),
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l.intake_member} ${ApplicationsStyles.number(context, index + 1)}',
                    style: context.titleSmall,
                  ),
                ),
                if (!_review) ...[
                  IconButton(
                    key: ValueKey('member-edit-$index'),
                    tooltip: l.intake_member_edit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: _busy ? null : () => _editMember(index),
                  ),
                  IconButton(
                    key: ValueKey('member-remove-$index'),
                    tooltip: l.intake_member_remove,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: _busy ? null : () => _removeMember(index),
                  ),
                ],
              ],
            ),
            Text(
              gender == null ? relation : '$relation · $gender',
              style: context.bodyMedium,
            ),
            if (_visa) ...[
              Text('${member.first} ${member.last}', style: context.titleSmall),
              Text(ApplicationsStyles.date(context, member.birth!)),
            ] else ...[
              for (final file in member.files)
                Text(file.name, textDirection: TextDirection.ltr),
              if (member.link.isNotEmpty)
                Text(member.link, textDirection: TextDirection.ltr),
            ],
          ],
        ),
      ),
    );
  }

  void _setPage({bool review = false, String? error}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _review = review;
      _error = error;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next(IntakeOptions options, {required bool submit}) {
    if (!_active ||
        _busy ||
        submit != _review ||
        _receipt != null ||
        _uncertain) {
      return;
    }
    final l = context.l10n;
    if (_family && _members.isEmpty) {
      _setPage(error: l.intake_member_missing);
      return;
    }
    if (_totalBytes > ApplicationIntakeRepository.attachmentLimit) {
      _setPage(error: l.intake_limit);
      return;
    }
    if (!_visa &&
        _transfer.text.trim().isNotEmpty &&
        !FamilyMemberDraft.validLink(_transfer.text.trim())) {
      _setPage(error: l.intake_link_invalid);
      return;
    }
    if (_first.text.trim().isEmpty ||
        _last.text.trim().isEmpty ||
        _nationality == null ||
        _residence == null ||
        (_visa
            ? (_dob == null ||
                  _destination == null ||
                  _questions == null ||
                  _questions!.any(
                    (q) => (_answers[q.index] ?? '').trim().isEmpty,
                  ))
            : ((_files.isEmpty && _transfer.text.trim().isEmpty) ||
                  _type == null ||
                  (!_family && _package == null)))) {
      _setPage(error: l.intake_missing);
      return;
    }
    if (_visa && !adultOn(_dob!, DateTime.now())) {
      _setPage(error: l.intake_age);
      return;
    }
    if (!submit) {
      _setPage(review: true);
      return;
    }
    final draft = ApplicationDraft(
      options: options,
      first: _first.text,
      last: _last.text,
      nationality: _nationality!,
      residence: _residence!,
      birth: _dob,
      destination: _destination,
      answers: Map.unmodifiable(_answers),
      transferLink: _transfer.text.trim(),
      attestationType: _type,
      package: _family && !_visa ? 'FamilyPackage' : _package,
    );
    setState(() => _busy = true);
    _submission.add(
      ApplicationSubmissionRequested(
        draft: draft,
        files: List.unmodifiable(_files),
        family: _family ? List.unmodifiable(_members) : null,
      ),
    );
  }

  void _onResult(BuildContext context, ApplicationSubmissionState state) {
    if (state is ApplicationSubmissionLoading || !_active) return;
    final l = context.l10n;
    setState(() => _busy = false);
    if (state case ApplicationSubmissionFailure(:final checkBeforeRetry)) {
      _uncertain = checkBeforeRetry;
      _setPage(error: _uncertain ? null : l.intake_check_fields);
    } else if (state case ApplicationSubmissionSuccessful(:final receipt)) {
      _receipt = receipt;
      _files.clear();
      _members.clear();
      ApplicationSession.applicationCreated.value++;
      _setPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = _visa ? l.home_visa_application : l.home_attestation;
    return MultiBlocListener(
      listeners: [
        BlocListener<
          ApplicationIntakeOptionsBloc,
          ApplicationIntakeOptionsState
        >(bloc: _options, listener: _onOptions),
        BlocListener<ApplicationQuestionsBloc, ApplicationQuestionsState>(
          bloc: _questionBloc,
          listener: _onQuestions,
        ),
        BlocListener<ApplicationSubmissionBloc, ApplicationSubmissionState>(
          bloc: _submission,
          listener: _onResult,
        ),
      ],
      child: BlocBuilder<AuthBloc, AuthStatus>(
        bloc: getIt<AuthBloc>(),
        builder: (context, _) => PopScope(
          canPop: !_busy || !_active,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: _busy && _active ? null : const CloseButton(),
              title: Text(title, style: context.titleMedium, maxLines: 2),
            ),
            body: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: !_active
                      ? Text(l.applications_sign_in)
                      : BlocBuilder<
                          ApplicationIntakeOptionsBloc,
                          ApplicationIntakeOptionsState
                        >(
                          bloc: _options,
                          builder: (context, state) {
                            if (state is ApplicationIntakeOptionsInitial) {
                              return const SizedBox.shrink();
                            }
                            if (state is ApplicationIntakeOptionsLoading) {
                              return const Center(
                                child: CircularProgressIndicator.adaptive(),
                              );
                            }
                            if (state is ApplicationIntakeOptionsFailure) {
                              return BaseErrorWidget(
                                failure: state.failure,
                                onRetry: _load,
                              );
                            }
                            final options = state.data!;
                            return SingleChildScrollView(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(
                                22,
                                16,
                                22,
                                32,
                              ),
                              child: _form(options),
                            );
                          },
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(IntakeOptions options) {
    final l = context.l10n;
    final applicant = options.applicant;
    if (!applicant.hasContact) return Text(l.intake_contact_missing);
    if (_receipt != null || _uncertain) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Icon(
            _uncertain ? Icons.info_outline : Icons.check_circle_outline,
            size: 48,
            color: context.colors.primary,
          ),
          Text(
            _uncertain ? l.intake_uncertain : l.intake_success,
            style: context.titleMedium,
          ),
          if (_receipt != null) _field(l.applications_reference, _receipt!),
          BaseElevatedButton(
            label: l.intake_done,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
    }
    final rtl = ApplicationsStyles.rtl(context);
    final review = _review;
    final types = {
      'Government': l.intake_government,
      'CBI': 'CBI',
      'RBI': 'RBI',
      'other': l.intake_other,
    };
    final packages = {
      'SinglePackage': l.intake_single,
      'PerDocument': l.intake_per_doc,
    };
    final birth = _dob == null ? null : ApplicationsStyles.date(context, _dob!);
    final nationality = options.nationalities.values.toSet().toList()..sort();
    final residence = options.nationalities.keys.toList()..sort();
    Widget entry(String label, String? value, String key, VoidCallback onTap) =>
        review
        ? _field(label, value ?? '')
        : ListTile(
            key: ValueKey('intake-$key'),
            contentPadding: EdgeInsets.zero,
            title: Text(label, style: context.bodyMedium),
            subtitle: value == null
                ? null
                : Text(value, style: context.titleSmall),
            trailing: const Icon(Icons.expand_more),
            onTap: _busy ? null : onTap,
          );
    Widget name(String label, TextEditingController controller, String key) =>
        review
        ? _field(label, controller.text.trim())
        : TextField(
            key: ValueKey(key),
            controller: controller,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: label),
            textInputAction: TextInputAction.next,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text(
          review ? l.intake_review : l.intake_new,
          style: context.titleLarge,
        ),
        if (!review)
          IntakeChoices<bool>(
            prefix: 'intake-family',
            choices: {false: l.intake_individual, true: l.intake_family},
            value: _family,
            onChanged: _busy
                ? null
                : (value) => setState(() {
                    _family = value;
                    _error = null;
                  }),
          ),
        if (_family)
          Text(
            review
                ? l.intake_family_title
                : _visa
                ? l.intake_family_visa_hint
                : l.intake_family_docs_hint,
            style: review ? context.titleMedium : context.bodyMedium,
          ),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: _field(
            l.intake_profile,
            '${applicant.email}\n+${applicant.dial} ${applicant.mobile}',
          ),
        ),
        name(l.first_name, _first, 'intake-first'),
        name(l.last_name, _last, 'intake-last'),
        entry(l.calculator_nationality, _nationality, 'nationality', () async {
          final choice = await _choose(l.calculator_nationality, {
            for (final value in nationality) value: value,
          });
          if (_active && choice != null) setState(() => _nationality = choice);
        }),
        entry(l.intake_residence, _residence, 'residence', () async {
          final choice = await _choose(l.intake_residence, {
            for (final value in residence) value: value,
          });
          if (_active && choice != null) setState(() => _residence = choice);
        }),
        if (_visa) ...[
          entry(l.date_of_birth, birth, 'birth', _birthDate),
          entry(
            l.intake_destination,
            options.destinations[_destination],
            'destination',
            () async {
              final choice = await _choose(
                l.intake_destination,
                options.destinations,
              );
              if (_active && choice != null && choice != _destination) {
                _destinationChanged(choice);
              }
            },
          ),
          if (!_busy && _destination != null && _questions == null)
            OutlinedButton(
              onPressed: () => _destinationChanged(_destination!),
              child: Text(l.retry_action),
            ),
          for (final q in _questions ?? <FormQuestion>[]) ...[
            if (review)
              _field(rtl ? q.ar : q.en, _answers[q.index] ?? '')
            else ...[
              Text(rtl ? q.ar : q.en, style: context.bodyMedium),
              TextFormField(
                key: ValueKey('intake-answer-$_destination-${q.index}'),
                initialValue: _answers[q.index],
                onChanged: (value) => _answers[q.index] = value,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(labelText: l.intake_answer),
              ),
            ],
          ],
        ] else ...[
          entry(l.intake_type, types[_type], 'type', () async {
            final choice = await _choose(l.intake_type, types);
            if (_active && choice != null) setState(() => _type = choice);
          }),
          if (_family)
            _field(l.intake_package, l.intake_family_package)
          else
            entry(l.intake_package, packages[_package], 'package', () async {
              final choice = await _choose(l.intake_package, packages);
              if (_active && choice != null) setState(() => _package = choice);
            }),
          Text(
            _family ? l.intake_your_docs : l.applications_documents,
            style: context.titleSmall,
          ),
          for (final file in _files)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(file.name),
              trailing: review
                  ? null
                  : IconButton(
                      tooltip: l.intake_remove,
                      icon: const Icon(Icons.close),
                      onPressed: _busy
                          ? null
                          : () => setState(() => _files.remove(file)),
                    ),
            ),
          if (_files.isEmpty && !review)
            TextField(
              key: const ValueKey('intake-link'),
              controller: _transfer,
              keyboardType: TextInputType.url,
              enabled: !_busy,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l.intake_link,
                helperText: l.intake_link_hint,
                helperMaxLines: 3,
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
          if (review && _transfer.text.trim().isNotEmpty)
            Text(_transfer.text.trim()),
          if (!review && _transfer.text.trim().isEmpty) ...[
            Text(l.app_file_limit(_repo.fileLimitMb), style: context.bodySmall),
            OutlinedButton.icon(
              key: const ValueKey('intake-add-file'),
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.attach_file),
              label: Text(l.intake_add),
            ),
          ],
        ],
        if (_family) ...[
          const Divider(),
          Text(l.calculator_result_family, style: context.titleMedium),
          for (final (index, member) in _members.indexed)
            _memberCard(index, member),
          if (!review)
            OutlinedButton.icon(
              key: const ValueKey('intake-add-member'),
              onPressed: _busy ? null : () => _editMember(),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: Text(l.intake_member_add),
            ),
        ],
        if (review)
          Text(
            _family ? l.intake_family_notice : l.intake_notice,
            style: context.bodyMedium,
          ),
        BaseElevatedButton(
          key: ValueKey(review ? 'intake-submit' : 'intake-review'),
          loading: _busy,
          label: review ? l.intake_submit : l.intake_review,
          onPressed: _busy ? null : () => _next(options, submit: review),
        ),
        if (review)
          TextButton(
            key: const ValueKey('intake-edit'),
            onPressed: _busy ? null : () => _setPage(),
            child: Text(l.intake_edit),
          ),
      ],
    );
  }

  Widget _field(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(
        label,
        style: context.bodySmall?.copyWith(
          color: context.colors.accountSupportingText,
        ),
      ),
      Text(value, style: context.titleSmall),
    ],
  );
}
