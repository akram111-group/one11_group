import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../../../../core/domain/entities/failures.dart';
import '../../../data/repositories/application_files.dart';
import '../../../domain/entities/application.dart';

part 'application_actions_event.dart';
part 'application_actions_state.dart';

@injectable
class ApplicationActionsBloc
    extends Bloc<ApplicationActionsEvent, ApplicationActionsState> {
  ApplicationActionsBloc({required this.files, required this.picker})
    : super(const ApplicationActionsInitial()) {
    on<ApplicationDeletionRequested>(_onDeletion);
    on<ApplicationExportRequested>(_onExport);
    on<AttachmentDownloadRequested>(_onAttachment);
    on<ApplicationLinkSubmitted>(_onLink);
    on<DeliverySubmitted>(_onDelivery);
    on<TrackingRequested>(_onTracking);
  }
  final ApplicationFiles files;
  final ApplicationFilePicker picker;
  final _requested = <String>{};

  Future<void> _onDeletion(
    ApplicationDeletionRequested event,
    Emitter<ApplicationActionsState> emit,
  ) async {
    if (_requested.contains(event.id)) return;
    await _perform(
      emit,
      ApplicationAction.deletion,
      () => files.requestDeletion(event.id),
    );
    if (state case ApplicationActionsSuccessful(
      action: ApplicationAction.deletion,
    )) {
      _requested.add(event.id);
    }
  }

  Future<void> _onExport(
    ApplicationExportRequested event,
    Emitter<ApplicationActionsState> emit,
  ) => _perform(
    emit,
    ApplicationAction.file,
    () => files.exportReport(event.id, event.format),
  );
  Future<void> _onAttachment(
    AttachmentDownloadRequested event,
    Emitter<ApplicationActionsState> emit,
  ) => _perform(
    emit,
    ApplicationAction.file,
    () => files.attachment(event.id, event.task),
  );
  Future<void> _onLink(
    ApplicationLinkSubmitted event,
    Emitter<ApplicationActionsState> emit,
  ) => _perform(
    emit,
    ApplicationAction.transfer,
    () => files.replaceLink(event.id, event.document, event.link),
  );
  Future<void> _onDelivery(
    DeliverySubmitted event,
    Emitter<ApplicationActionsState> emit,
  ) => _perform(
    emit,
    ApplicationAction.delivery,
    () => files.submitDelivery(
      event.id,
      event.target,
      courier: event.courier,
      tracking: event.tracking,
      documentType: event.documentType,
    ),
  );
  Future<void> _onTracking(
    TrackingRequested event,
    Emitter<ApplicationActionsState> emit,
  ) => _perform(
    emit,
    ApplicationAction.tracking,
    () => files.trackDelivery(event.id, event.target),
  );

  Future<void> _perform<T>(
    Emitter<ApplicationActionsState> emit,
    ApplicationAction action,
    Future<Either<Failure, T>> Function() operation,
  ) async {
    if (state is ApplicationActionsLoading || !files.current) return;
    emit(const ApplicationActionsLoading());
    try {
      final result = await operation();
      if (emit.isDone || !files.current) return;
      await result.fold<
        Future<void>
      >((_) async => emit(ApplicationActionsFailure(action)), (value) async {
        // The OS file picker owns the bytes only while saving. Don't retain them in state.
        if (value is ApplicationFile) {
          final saved = await picker.save(value);
          if (emit.isDone || !files.current) return;
          if (!saved) {
            emit(const ApplicationActionsInitial());
            return;
          }
        }
        emit(
          ApplicationActionsSuccessful(
            action,
            status: value is String ? value : '',
          ),
        );
      });
    } on Exception {
      if (!emit.isDone && files.current) {
        emit(ApplicationActionsFailure(action));
      }
    }
  }
}
