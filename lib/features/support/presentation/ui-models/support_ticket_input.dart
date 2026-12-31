import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';
import '../../domain/entities/support_ticket.dart';
part 'support_ticket_input.freezed.dart';
part 'support_ticket_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
abstract class SupportTicketFormInput with _$SupportTicketFormInput {
  const factory SupportTicketFormInput({
    @FormControlAnnotation(validators: [RequiredValidator()])
    SupportTopic? topic,
    @FormControlAnnotation() @Default('') String subject,
    @FormControlAnnotation(
      validators: [
        RequiredValidator(),
        MaxLengthValidator(SupportTicketInput.maxMessageLength),
      ],
    )
    @Default('')
    String message,
  }) = _SupportTicketFormInput;
}
