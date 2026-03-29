import 'package:flutter/material.dart';
import '../../utils/theme.dart';

class SplitsTab extends StatelessWidget {
  const SplitsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          const SliverAppBar(
            floating: true,
            snap: true,
            title: Text('Splits'),
          ),
          SliverFillRemaining(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: SpenseColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.people_rounded,
                      size: 36,
                      color: SpenseColors.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Split expenses with friends',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap "Split" on any transaction to share costs.\n'
                    'Groups are created automatically.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: SpenseColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create a group'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
