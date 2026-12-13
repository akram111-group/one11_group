/// Form input for the suggestion endpoint. No example contact data or identity.
class Suggestion {
  const Suggestion({
    required this.firstName,
    required this.email,
    required this.message,
    this.mobile,
  });
  final String firstName, email, message;
  final String? mobile;
}
