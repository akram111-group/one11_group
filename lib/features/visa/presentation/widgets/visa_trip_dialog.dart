import 'package:flutter/material.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/visa_selection.dart';

class VisaTripDialog extends StatefulWidget {
  const VisaTripDialog({
    required this.request,
    required this.countries,
    super.key,
  });
  final List<VisaCountry> countries;
  final VisaCheckRequest request;
  @override
  State<VisaTripDialog> createState() => _VisaTripDialogState();
}

class _VisaTripDialogState extends State<VisaTripDialog> {
  String from = '', to = '', gender = '', birthCountry = '';
  int days = 0;
  DateTime? visit, birth, expiry;
  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final trip = visit == null || birth == null || expiry == null
        ? null
        : VisaTrip(
            from: from,
            to: to,
            gender: gender,
            days: days,
            visit: visit!,
            birth: birth!,
            birthCountry: birthCountry,
            expiry: expiry!,
          );
    final now = DateTime.now();
    Widget date(
      String title,
      DateTime? value,
      ValueChanged<DateTime> update, {
      bool past = false,
    }) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: value == null
          ? null
          : Text(MaterialLocalizations.of(context).formatMediumDate(value)),
      trailing: const Icon(Icons.calendar_today_outlined),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? (past ? DateTime(now.year - 30) : now),
          firstDate: past ? DateTime(now.year - 120) : now,
          lastDate: past ? now : DateTime(now.year + 25),
        );
        if (picked != null && mounted) setState(() => update(picked));
      },
    );
    Widget airport(String title, ValueChanged<String> update) => TextField(
      textDirection: TextDirection.ltr,
      textCapitalization: TextCapitalization.characters,
      maxLength: 3,
      autocorrect: false,
      decoration: InputDecoration(labelText: title, counterText: ''),
      onChanged: (v) => setState(() => update(v.trim().toUpperCase())),
    );
    return AlertDialog(
      scrollable: true,
      title: Text(t.trip_title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.trip_notice, style: context.bodySmall),
          const SizedBox(height: 12),
          airport(t.trip_from, (v) => from = v),
          const SizedBox(height: 12),
          airport(
            '${t.trip_to} · ${widget.request.destination.id}',
            (v) => to = v,
          ),
          const SizedBox(height: 12),
          TextField(
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: t.trip_days),
            onChanged: (v) => setState(() => days = int.tryParse(v) ?? 0),
          ),
          date(t.trip_date, visit, (v) => visit = v),
          date(t.date_of_birth, birth, (v) => birth = v, past: true),
          DropdownButtonFormField<String>(
            isExpanded: true,
            decoration: InputDecoration(labelText: t.trip_birth_country),
            items: [
              for (final c in widget.countries)
                DropdownMenuItem(
                  value: c.id,
                  child: Text(
                    c.label(Directionality.of(context) == TextDirection.rtl),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => birthCountry = v ?? ''),
          ),
          date(t.trip_expiry, expiry, (v) => expiry = v),
          DropdownButtonFormField<String>(
            isExpanded: true,
            decoration: InputDecoration(labelText: t.trip_gender),
            items: [
              DropdownMenuItem(value: 'M', child: Text(t.trip_male)),
              DropdownMenuItem(value: 'F', child: Text(t.trip_female)),
            ],
            onChanged: (v) => setState(() => gender = v ?? ''),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.account_cancel),
        ),
        FilledButton(
          onPressed: trip?.valid == true
              ? () => Navigator.pop(context, trip)
              : null,
          child: Text(t.visa_check),
        ),
      ],
    );
  }
}
