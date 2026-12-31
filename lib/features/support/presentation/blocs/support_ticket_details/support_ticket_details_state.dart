part of 'support_ticket_details_bloc.dart';

sealed class SupportTicketDetailsState {
  const SupportTicketDetailsState([this.data]);

  final SupportTicket? data;
  Failure? get failure => null;
  bool get busy =>
      this is SupportTicketDetailsLoading ||
      this is SupportTicketReading ||
      this is SupportTicketSending ||
      this is SupportScreenshotLoading ||
      this is SupportTicketDownloading;
}

final class SupportTicketDetailsInitial extends SupportTicketDetailsState {
  const SupportTicketDetailsInitial();
}

final class SupportTicketDetailsLoading extends SupportTicketDetailsState {
  const SupportTicketDetailsLoading([super.data]);
}

final class SupportTicketDetailsSuccessful extends SupportTicketDetailsState {
  const SupportTicketDetailsSuccessful(SupportTicket super.data, {this.image});
  final SupportScreenshot? image;
}

final class SupportTicketDetailsFailure extends SupportTicketDetailsState {
  const SupportTicketDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class SupportScreenshotLoading extends SupportTicketDetailsSuccessful {
  const SupportScreenshotLoading(super.data);
}

final class SupportScreenshotFailure extends SupportTicketDetailsSuccessful {
  const SupportScreenshotFailure(super.data);
}

final class SupportTicketReading extends SupportTicketDetailsSuccessful {
  const SupportTicketReading(super.data, {super.image});
}

final class SupportTicketReadFailure extends SupportTicketDetailsSuccessful {
  const SupportTicketReadFailure(super.data, {super.image});
}

final class SupportTicketSending extends SupportTicketDetailsSuccessful {
  const SupportTicketSending(super.data, {super.image});
}

final class SupportTicketReplySent extends SupportTicketDetailsSuccessful {
  const SupportTicketReplySent(super.data, {super.image});
}

final class SupportTicketReplyFailure extends SupportTicketDetailsSuccessful {
  const SupportTicketReplyFailure(super.data, this.failure, {super.image});
  @override
  final Failure failure;
}

final class SupportTicketDownloading extends SupportTicketDetailsSuccessful {
  const SupportTicketDownloading(super.data, this.file, {super.image});
  final SupportAttachment file;
}

final class SupportTicketDownloadFailure
    extends SupportTicketDetailsSuccessful {
  const SupportTicketDownloadFailure(super.data, {super.image});
}

final class SupportTicketFileReady extends SupportTicketDownloading {
  const SupportTicketFileReady(
    super.data,
    super.file,
    this.bytes, {
    super.image,
  });
  final Uint8List bytes;
}
