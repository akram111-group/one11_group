enum InvoiceStatus { due, overdue, paid }

/// Monetary values are supplied in minor units; invoice totals are authoritative.
class InvoiceAmount {
  const InvoiceAmount(this.minorUnits, {this.currency = 'AED'});
  final int minorUnits;
  final String currency;
}

class InvoiceLine {
  const InvoiceLine(this.title, this.arabicTitle, this.amount);
  final String title, arabicTitle;
  final InvoiceAmount amount;
}

class Invoice {
  Invoice({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.applicationId,
    required this.application,
    required this.arabicApplication,
    required this.status,
    required this.amount,
    required this.dueDate,
    this.paidDate,
    List<InvoiceLine> lines = const [],
  }) : lines = List.unmodifiable(lines);
  final String id,
      title,
      arabicTitle,
      applicationId,
      application,
      arabicApplication;

  /// The backend owns status; the device clock never changes financial state.
  final InvoiceStatus status;
  final InvoiceAmount amount;

  /// Date-only values, without timezone conversion.
  final DateTime dueDate;
  final DateTime? paidDate;
  final List<InvoiceLine> lines;
  String label(bool rtl) => rtl ? arabicTitle : title;
  String applicationLabel(bool rtl) => rtl ? arabicApplication : application;
  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    return [
      id,
      title,
      arabicTitle,
      applicationId,
      application,
      arabicApplication,
    ].any((value) => value.toLowerCase().contains(normalized));
  }
}
