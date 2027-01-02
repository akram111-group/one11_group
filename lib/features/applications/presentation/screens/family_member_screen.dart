import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../data/models/family_member_draft.dart';
import '../../data/repositories/application_files.dart';
import '../../data/repositories/application_intake_repository.dart';
import '../widgets/applications_styles.dart';
import '../widgets/intake_choices.dart';

Map<FamilyRelationship, String> relationshipLabels(BuildContext context) {
  final l = context.l10n;
  return {
    FamilyRelationship.spouse: l.calculator_spouse,
    FamilyRelationship.child: l.intake_child,
    FamilyRelationship.parents: l.intake_parent,
    FamilyRelationship.sibling: l.intake_sibling,
  };
}

Map<ChildGender, String> genderLabels(BuildContext context) => {
  ChildGender.male: context.l10n.trip_male,
  ChildGender.female: context.l10n.trip_female,
};

/// Saving returns a local draft to the parent. Only the application review
/// screen submits information to the server.
class FamilyMemberScreen extends StatefulWidget {
  const FamilyMemberScreen({
    required this.visa,
    required this.repo,
    required this.otherBytes,
    this.initial,
    super.key,
  });
  final bool visa;
  final ApplicationIntakeRepository repo;
  final int otherBytes;
  final FamilyMemberDraft? initial;
  @override
  State<FamilyMemberScreen> createState() => _FamilyMemberState();
}

class _FamilyMemberState extends State<FamilyMemberScreen> {
  late final _first = TextEditingController(text: widget.initial?.first);
  late final _last = TextEditingController(text: widget.initial?.last);
  late final _link = TextEditingController(text: widget.initial?.link);
  late final _files = <ApplicationFile>[...?widget.initial?.files];
  late FamilyRelationship? _relation = widget.initial?.relationship;
  late ChildGender? _gender = widget.initial?.gender;
  late DateTime? _birth = widget.initial?.birth;
  bool _busy = false;
  String? _error;
  bool get _active => mounted && widget.repo.current;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    FocusScope.of(context).unfocus();
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: today,
      initialDate: _birth,
      helpText: context.l10n.date_of_birth,
    );
    if (_active && date != null) {
      setState(() {
        _birth = date;
        _error = null;
      });
    }
  }

  Future<void> _pick() async {
    if (_busy || !_active) return;
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      final file = await getIt<ApplicationFilePicker>().pick(
        maxBytes: widget.repo.fileLimit,
      );
      if (!_active || file == null) return;
      final bytes = _files.fold<int>(
        widget.otherBytes + file.bytes.length,
        (n, f) => n + f.bytes.length,
      );
      if (bytes > ApplicationIntakeRepository.attachmentLimit) {
        _error = l.intake_limit;
      } else {
        _error = null;
        _files.add(file);
      }
    } on Exception {
      _error = l.app_file_limit(widget.repo.fileLimitMb);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _save() {
    if (!_active || _busy) return;
    final l = context.l10n;
    final relation = _relation;
    if (relation == null ||
        (relation == FamilyRelationship.child && _gender == null)) {
      setState(() => _error = l.intake_member_required);
      return;
    }
    final member = FamilyMemberDraft(
      relationship: relation,
      gender: _gender,
      first: _first.text.trim(),
      last: _last.text.trim(),
      birth: _birth,
      files: _files,
      link: _link.text.trim(),
    );
    if (!member.validFor(visa: widget.visa, today: DateTime.now())) {
      setState(
        () => _error = widget.visa
            ? l.intake_member_required
            : member.link.isEmpty
            ? l.intake_member_docs_missing
            : l.intake_link_invalid,
      );
      return;
    }
    _busy = true;
    Navigator.pop(context, member);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<AuthBloc, AuthStatus>(
      bloc: getIt<AuthBloc>(),
      builder: (_, status) => PopScope(
        canPop: !_busy || !_active,
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: _busy && _active ? null : const CloseButton(),
            title: Text(
              widget.initial == null
                  ? l.intake_member_add
                  : l.intake_member_edit,
              style: context.titleMedium,
            ),
          ),
          body: SafeArea(
            child: !_active
                ? Center(child: Text(l.applications_sign_in))
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 14,
                          children: [
                            Text(l.intake_relation, style: context.titleMedium),
                            IntakeChoices<FamilyRelationship>(
                              prefix: 'member-relation',
                              choices: relationshipLabels(context),
                              value: _relation,
                              onChanged: _busy
                                  ? null
                                  : (value) => setState(() {
                                      _relation = value;
                                      if (value != FamilyRelationship.child) {
                                        _gender = null;
                                      }
                                      _error = null;
                                    }),
                            ),
                            if (_relation == FamilyRelationship.child) ...[
                              Text(l.intake_gender, style: context.titleMedium),
                              IntakeChoices<ChildGender>(
                                prefix: 'member-gender',
                                choices: genderLabels(context),
                                value: _gender,
                                onChanged: _busy
                                    ? null
                                    : (value) => setState(() {
                                        _gender = value;
                                        _error = null;
                                      }),
                              ),
                            ],
                            if (widget.visa) ...[
                              for (final (key, label, controller) in [
                                ('first', l.first_name, _first),
                                ('last', l.last_name, _last),
                              ])
                                TextField(
                                  key: ValueKey('member-$key'),
                                  controller: controller,
                                  onChanged: (_) {
                                    if (_error != null) {
                                      setState(() => _error = null);
                                    }
                                  },
                                  textCapitalization: TextCapitalization.words,
                                  decoration: InputDecoration(labelText: label),
                                  textInputAction: key == 'first'
                                      ? TextInputAction.next
                                      : TextInputAction.done,
                                ),
                              ListTile(
                                key: const ValueKey('member-birth'),
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  l.date_of_birth,
                                  style: context.bodyMedium,
                                ),
                                subtitle: _birth == null
                                    ? null
                                    : Text(
                                        ApplicationsStyles.date(
                                          context,
                                          _birth!,
                                        ),
                                      ),
                                trailing: const Icon(
                                  Icons.calendar_today_outlined,
                                ),
                                onTap: _chooseDate,
                              ),
                            ] else ...[
                              Text(
                                l.intake_link_hint,
                                style: context.bodyMedium,
                              ),
                              for (final (index, file) in _files.indexed)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(file.name),
                                  trailing: IconButton(
                                    key: ValueKey('member-remove-file-$index'),
                                    tooltip: l.intake_remove,
                                    icon: const Icon(Icons.close),
                                    onPressed: _busy
                                        ? null
                                        : () => setState(() {
                                            _files.removeAt(index);
                                            _error = null;
                                          }),
                                  ),
                                ),
                              if (_link.text.trim().isEmpty) ...[
                                Text(
                                  l.app_file_limit(widget.repo.fileLimitMb),
                                  style: context.bodySmall,
                                ),
                                OutlinedButton.icon(
                                  key: const ValueKey('member-add-file'),
                                  onPressed: _busy ? null : _pick,
                                  icon: const Icon(Icons.attach_file),
                                  label: Text(l.intake_add),
                                ),
                              ],
                              if (_files.isEmpty)
                                TextField(
                                  key: const ValueKey('member-link'),
                                  controller: _link,
                                  enabled: !_busy,
                                  keyboardType: TextInputType.url,
                                  textDirection: TextDirection.ltr,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  decoration: InputDecoration(
                                    labelText: l.intake_link,
                                    hintText: 'https://we.tl/…',
                                  ),
                                  onChanged: (_) =>
                                      setState(() => _error = null),
                                ),
                            ],
                            if (_error != null)
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _error!,
                                  style: TextStyle(color: context.colors.error),
                                ),
                              ),
                            BaseElevatedButton.primary(
                              key: const ValueKey('member-save'),
                              label: l.intake_member_save,
                              loading: _busy,
                              onPressed: _save,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
