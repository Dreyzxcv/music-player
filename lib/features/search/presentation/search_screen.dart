import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmptyState(
        icon: Icons.search_rounded,
        title: 'Search your music',
        message: 'Search arrives once the library exists.',
      );
}