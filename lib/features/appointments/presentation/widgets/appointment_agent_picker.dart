import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/appointment_request.dart';
import '../../domain/repositories/appointment_booking_repository.dart';
import '../blocs/appointment_agents/appointment_agents_bloc.dart';

/// A dismissed dialog returns null. A confirmed null agent means no preference.
typedef AgentChoice = ({AppointmentAgent? agent});

class AppointmentAgentPicker extends StatelessWidget {
  const AppointmentAgentPicker._(this.selected);
  final AppointmentAgent? selected;

  static Future<AgentChoice?> show(
    BuildContext context, {
    required AppointmentBookingRepository repository,
    required AppointmentAgent? selected,
    required int revision,
  }) {
    final auth = getIt<AuthBloc>();
    return showDialog<AgentChoice>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        backgroundColor: context.colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420,
            maxHeight: MediaQuery.sizeOf(context).height * .72,
          ),
          child: BlocBuilder<AuthBloc, AuthStatus>(
            bloc: auth,
            builder: (context, status) {
              if (status != AuthStatus.authenticated ||
                  auth.revision != revision) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(context.l10n.appointments_sign_in),
                );
              }
              return BlocProvider(
                create: (_) =>
                    getIt<AppointmentAgentsBloc>(param1: repository)
                      ..add(const AppointmentAgentsFetchRequested()),
                child: AppointmentAgentPicker._(selected),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<AppointmentAgentsBloc, AppointmentAgentsState>(
      builder: (context, state) => CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 6, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l.booking_agent, style: context.titleSmall),
                  ),
                  const CloseButton(key: ValueKey('booking-agents-close')),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: Divider(height: 1)),
          if (state case AppointmentAgentsSuccessful(:final agents))
            SliverPadding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              sliver: SliverList.builder(
                itemCount: agents.length + 1,
                itemBuilder: (context, index) {
                  final agent = index == 0 ? null : agents[index - 1];
                  final active = selected?.id == agent?.id;
                  return Material(
                    color: active
                        ? context.colors.homeSelectedSurface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      key: ValueKey('booking-agent-${agent?.id ?? 'any'}'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      selected: active,
                      title: Text(
                        agent?.name ?? l.booking_any_agent,
                        style: active ? context.titleSmall : context.bodyMedium,
                      ),
                      onTap: () =>
                          Navigator.pop<AgentChoice>(context, (agent: agent)),
                    ),
                  );
                },
              ),
            )
          else if (state is AppointmentAgentsFailure ||
              state is AppointmentAgentsEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      state is AppointmentAgentsEmpty
                          ? l.booking_agents_empty
                          : l.booking_agents_error,
                    ),
                    TextButton(
                      key: const ValueKey('booking-agents-retry'),
                      onPressed: () => context
                          .read<AppointmentAgentsBloc>()
                          .add(const AppointmentAgentsFetchRequested()),
                      child: Text(l.retry_action),
                    ),
                  ],
                ),
              ),
            )
          else
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator.adaptive()),
              ),
            ),
        ],
      ),
    );
  }
}
