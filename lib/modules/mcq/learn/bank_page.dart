import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import 'mcq_providers.dart';
import 'mock_tab.dart';
import 'practise_tab.dart';

enum BankTab { practise, mock }

/// One bank: Practise and Mock test, as two tabs on one page.
class BankPage extends ConsumerWidget {
  const BankPage({
    super.key,
    required this.bankId,
    this.tab = BankTab.practise,
    this.place,
    this.filter,
    this.sectionIds,
  });

  final String bankId;

  /// The tab it opens on.
  final BankTab tab;

  /// A place in the book to start Practise on (a place id such as `41`).
  final String? place;

  /// `wrong` or `bookmarked`, for Practise.
  final String? filter;

  /// Only questions in these sections, for Practise (null = all).
  final List<String>? sectionIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bankByIdProvider(bankId));
    final bank = async.value;
    if (bank == null) {
      return AppPage(
        title: '',
        body: Center(
          child: async.isLoading
              ? const FCircularProgress()
              : Text(
                  'This bank is not available.',
                  style: TextStyle(color: context.colours.text),
                ),
        ),
      );
    }
    return AppPage(
      title: bank.meta.title,
      body: FTabs(
        expands: true,
        control: FTabControl.managed(initial: tab.index),
        // Tall enough to tap easily.
        style: const .delta(minHeight: 48),
        children: [
          FTabEntry(
            label: const Text('Practise'),
            child: PractiseTab(
              bankId: bankId,
              sectionIds: sectionIds,
              filter: filter,
            ),
          ),
          FTabEntry(
            label: const Text('Mock test'),
            child: MockTab(bankId: bankId),
          ),
        ],
      ),
    );
  }
}
