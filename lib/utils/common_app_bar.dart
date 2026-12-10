import 'package:flutter/material.dart';

import '../app/theme.dart';

class CommonAppBar extends StatelessWidget {
  const CommonAppBar({
    required this.onSearch,
    required this.onActivity,
    required this.onProfile,
    super.key,
  });

  final VoidCallback onSearch;
  final VoidCallback onActivity;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.blue.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.multiline_chart_rounded,
                  color: colors.blue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '021Trade',
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Diamond Hands LLP',
                      style: TextStyle(color: colors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Find stocks',
                onPressed: onSearch,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.search_rounded, size: 21),
              ),
              IconButton(
                tooltip: 'Order activity',
                onPressed: onActivity,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.notifications_none_rounded, size: 21),
              ),
              IconButton(
                tooltip: 'Profile',
                onPressed: onProfile,
                style: IconButton.styleFrom(
                  backgroundColor: colors.blue.withValues(alpha: .12),
                  foregroundColor: colors.blue,
                ),
                icon: const ExcludeSemantics(
                  child: Text(
                    'P',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }
}
