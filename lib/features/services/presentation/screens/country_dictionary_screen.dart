import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show Bidi;

import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/service_detail.dart';
import '../blocs/country_dictionary/country_dictionary_bloc.dart';

typedef _Countries = List<DictionaryCountry>;

class CountryDictionaryScreen extends StatelessWidget {
  const CountryDictionaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surface,
      appBar: AppBar(
        backgroundColor: context.colors.surface,
        foregroundColor: context.colors.onSurface,
        leading: BackButton(onPressed: () => context.router.maybePop()),
        title: Text(context.l10n.dictionary_title),
      ),
      body: SafeArea(
        top: false,
        child: BlocProvider(
          create: (_) =>
              getIt<CountryDictionaryBloc>()
                ..add(const CountryDictionaryRequested()),
          child: Builder(
            builder: (context) {
              final bloc = context.read<CountryDictionaryBloc>();
              return BlocBuilder<CountryDictionaryBloc, CountryDictionaryState>(
                bloc: bloc,
                builder: (context, state) {
                  if (state is CountryDictionaryInitial) {
                    return const SizedBox.shrink();
                  }
                  if (state is CountryDictionaryLoading) {
                    return const Center(
                      child: CircularProgressIndicator.adaptive(),
                    );
                  }
                  if (state is CountryDictionaryFailure) {
                    return BaseErrorWidget(
                      failure: state.failure,
                      onRetry: () =>
                          bloc.add(const CountryDictionaryRequested()),
                    );
                  }
                  final countries = state.data!;
                  return _CountryList(countries);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CountryList extends StatefulWidget {
  const _CountryList(this.countries);
  final _Countries countries;

  @override
  State<_CountryList> createState() => _CountryListState();
}

class _CountryListState extends State<_CountryList> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(DictionaryCountry country) {
    FocusScope.of(context).unfocus();
    BaseSheet.show<void>(
      context,
      showDragHandle: true,
      builder: (context) {
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final l = context.l10n;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    country.name.label(rtl),
                    style: context.titleLarge,
                  ),
                ),
                const CloseButton(),
              ],
            ),
            for (final section in [
              (l.dictionary_acquisition, country.acquisition.label(rtl)),
              (l.dictionary_loss, country.loss.label(rtl)),
              (l.dictionary_sources, country.sources),
            ])
              if (section.$2.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(section.$1, style: context.titleMedium),
                const SizedBox(height: 8),
                SelectableText(
                  section.$2,
                  textDirection: Bidi.detectRtlDirectionality(section.$2)
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: context.bodyLarge?.copyWith(height: 1.55),
                ),
              ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final query = _search.text.trim().toLowerCase();
    final results =
        widget.countries
            .where(
              (country) =>
                  country.name.english.toLowerCase().contains(query) ||
                  country.name.arabic.contains(query),
            )
            .toList()
          ..sort((a, b) => a.name.label(rtl).compareTo(b.name.label(rtl)));
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: TextField(
                key: const ValueKey('dictionary-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: context.l10n.dictionary_search,
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: const OutlineInputBorder(
                    borderSide: BorderSide.none,
                    borderRadius: BorderRadius.all(Radius.circular(28)),
                  ),
                  filled: true,
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).clearButtonTooltip,
                          onPressed: () => setState(_search.clear),
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? SingleChildScrollView(
                      child: BaseEmptyWidget(
                        message: context.l10n.selection_no_results,
                      ),
                    )
                  : ListView.separated(
                      key: ValueKey(query),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final country = results[index];
                        return ListTile(
                          key: ValueKey('dictionary-country-${country.id}'),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 4,
                          ),
                          title: Text(
                            country.name.label(rtl),
                            style: context.titleMedium,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _open(country),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
