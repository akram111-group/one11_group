import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../../account/presentation/widgets/account_editor_scaffold.dart';
import '../blocs/support_contacts/support_contacts_bloc.dart';
import '../widgets/support_contacts.dart';

@RoutePage()
class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({super.key});

  @override
  Widget build(BuildContext context) => AccountEditorScaffold(
    title: context.l10n.account_contact,
    headerGap: 16,
    bodyGap: 24,
    footerGap: 0,
    bottomGap: 40,
    backLabel: context.l10n.support_back,
    backButtonKey: const ValueKey('contact-us-back'),
    onBack: () => context.router.maybePop(),
    body: BlocProvider(
      create: (_) =>
          getIt<SupportContactsBloc>()..add(SupportContactsRequested()),
      child: const SupportContactSection(showLocation: true),
    ),
  );
}
