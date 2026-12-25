// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../models/sdui_section_config.dart';

/// A section that renders a flexible grid of actions/icons.
class ActionGridSection extends StatelessWidget {
  final ActionGridSectionConfig config;

  const ActionGridSection({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    if (config.actions.isEmpty) {
      return const SizedBox.shrink();
    }

    // We compute the child aspect ratio assuming standard icon sizing, but in a real scenario
    // this would be highly configurable or handled using a Wrap/Flow widget or GridView with
    // a customized delegate.
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisSpacing = config.spacing.isFinite && config.spacing >= 0
            ? config.spacing
            : 0.0;
        final mainAxisSpacing = crossAxisSpacing;
        final crossAxisCount = config.crossAxisCount > 0
            ? config.crossAxisCount
            : 4;

        // Basic calculation to ensure squares if no height is provided.
        final itemWidth =
            (constraints.maxWidth - (crossAxisSpacing * (crossAxisCount - 1))) /
            crossAxisCount;
        final itemHeight =
            itemWidth * 1.25; // Default to taller items to accommodate text
        final childAspectRatio = itemWidth / itemHeight;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: crossAxisSpacing,
            mainAxisSpacing: mainAxisSpacing,
            childAspectRatio: childAspectRatio,
          ),
          itemCount:
              config.actions.length +
              (config.hasMore ? config.crossAxisCount : 0),
          itemBuilder: (context, index) {
            if (index >= config.actions.length) {
              return const Center(child: CircularProgressIndicator());
            }
            try {
              return config.actions[index].build(context);
            } catch (_) {
              return const SizedBox.shrink();
            }
          },
        );
      },
    );
  }
}
