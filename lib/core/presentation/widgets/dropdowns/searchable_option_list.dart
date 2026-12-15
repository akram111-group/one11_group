import 'package:flutter/material.dart';
import '../../../utils/ext/build_context_ext.dart';
import '../../../utils/ext/screen_utils_ext.dart';

abstract final class SelectionSearch {
  static final _arabicMarks = RegExp('[\u0640\u064B-\u065F\u0670]');
  static final _alefVariants = RegExp('[أإآٱ]');
  static final _spaces = RegExp(r'\s+');
  static String _fold(String value) => value
      .toLowerCase()
      .replaceAll(_arabicMarks, '')
      .replaceAll(_alefVariants, 'ا');

  static bool matches(String query, Iterable<String> terms) {
    final text = _fold(terms.join(' '));
    return _fold(query.trim()).split(_spaces).every(text.contains);
  }
}

class SelectionSearchField extends StatelessWidget {
  const SelectionSearchField({
    required this.controller,
    required this.onChanged,
    super.key,
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('selection-search'),
    controller: controller,
    onChanged: onChanged,
    style: context.textStyles.input.copyWith(inherit: true),
    textInputAction: TextInputAction.search,
    autocorrect: false,
    decoration: InputDecoration(
      hintText: context.l10n.selection_search,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: context.l10n.home_clear_search,
              onPressed: () {
                controller.clear();
                onChanged('');
              },
              icon: const Icon(Icons.close),
            ),
    ),
  );
}

/// A bounded, lazy list for selection sheets. Search is the first control;
/// the whole sheet can still scroll on short screens or with enlarged text.
class SearchableOptionList<T> extends StatefulWidget {
  const SearchableOptionList({
    required this.items,
    required this.searchTerms,
    required this.itemBuilder,
    this.header,
    this.leading,
    this.footer,
    this.searchEnabled = true,
    this.itemSpacing = 0,
    super.key,
  });
  final List<T> items;
  final Iterable<String> Function(T item) searchTerms;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget? header, leading, footer;
  final bool searchEnabled;
  final double itemSpacing;

  @override
  State<SearchableOptionList<T>> createState() =>
      _SearchableOptionListState<T>();
}

class _SearchableOptionListState<T> extends State<SearchableOptionList<T>> {
  final _query = TextEditingController();
  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.items
        .where(
          (item) =>
              !widget.searchEnabled ||
              SelectionSearch.matches(_query.text, widget.searchTerms(item)),
        )
        .toList();
    return CustomScrollView(
      shrinkWrap: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (widget.header != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 12.0.hMax),
              child: widget.header,
            ),
          ),
        if (widget.searchEnabled)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 12.0.hMax),
              child: SelectionSearchField(
                controller: _query,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
        if (widget.leading != null) SliverToBoxAdapter(child: widget.leading),
        if (visible.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0.hMax),
              child: Text(
                context.l10n.selection_no_results,
                style: context.bodyMedium,
              ),
            ),
          )
        else
          SliverList.separated(
            itemCount: visible.length,
            itemBuilder: (context, index) =>
                widget.itemBuilder(context, visible[index]),
            separatorBuilder: (_, _) => SizedBox(height: widget.itemSpacing),
          ),
        if (widget.footer != null) SliverToBoxAdapter(child: widget.footer),
      ],
    );
  }
}
