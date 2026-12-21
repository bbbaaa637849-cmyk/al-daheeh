import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:study_design_system/design_system.dart';

@immutable
final class DaheehNavigationDestination {
  const DaheehNavigationDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.itemKey,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Key? itemKey;
}

/// The floating, glass navigation used by the student application on phones.
///
/// It intentionally keeps navigation behavior outside this widget: every item
/// still selects a real screen supplied by the owning feature shell.
final class DaheehBottomNavigationBar extends StatelessWidget {
  const DaheehBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
  })  : assert(destinations.length == 4 || destinations.length == 5),
        assert(selectedIndex >= 0 && selectedIndex < destinations.length);

  static const lightSurface = StudyColors.dockLightSurface;
  static const darkSurface = StudyColors.darkDock;
  static const lightBorder = StudyColors.dockLightBorder;
  static const darkBorder = StudyColors.darkBorder;
  static const lightSelected = StudyColors.dockLightSelected;
  static const darkSelected = StudyColors.turquoise;
  static const lightUnselected = StudyColors.dockLightUnselected;
  static const darkUnselected = StudyColors.darkMutedText;

  final int selectedIndex;
  final List<DaheehNavigationDestination> destinations;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? darkSurface : lightSurface;
    final border = dark ? darkBorder : lightBorder;
    final selected = dark ? darkSelected : lightSelected;
    final unselected = dark ? darkUnselected : lightUnselected;

    return RepaintBoundary(
      key: const Key('modernBottomNavigationGoldenBoundary'),
      child: Material(
        key: const Key('modernBottomNavigation'),
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(10, 4, 10, 0),
          child: SizedBox(
            height: 72,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: AlignmentDirectional.bottomCenter,
              children: [
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  top: 4,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(34),
                      boxShadow: [
                        BoxShadow(
                          color: dark
                              ? Colors.black.withValues(alpha: 0.42)
                              : StudyColors.dockLightShadow
                                  .withValues(alpha: 0.18),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(34),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: DecoratedBox(
                          key: const Key('modernBottomNavigationSurface'),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(34),
                            border: Border.all(color: border, width: 1.2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 4,
                  end: 4,
                  top: 0,
                  bottom: 0,
                  child: Row(
                    children: [
                      for (var index = 0;
                          index < destinations.length;
                          index += 1)
                        Expanded(
                          child: _DaheehNavigationItem(
                            destination: destinations[index],
                            selected: selectedIndex == index,
                            center: destinations.length == 5 && index == 2,
                            selectedColor: selected,
                            unselectedColor: unselected,
                            onTap: () => onDestinationSelected(index),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _DaheehNavigationItem extends StatelessWidget {
  const _DaheehNavigationItem({
    required this.destination,
    required this.selected,
    required this.center,
    required this.selectedColor,
    required this.unselectedColor,
    required this.onTap,
  });

  final DaheehNavigationDestination destination;
  final bool selected;
  final bool center;
  final Color selectedColor;
  final Color unselectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? selectedColor : unselectedColor;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Tooltip(
        message: destination.label,
        child: InkResponse(
          key: destination.itemKey,
          onTap: onTap,
          radius: 34,
          containedInkWell: true,
          highlightShape: BoxShape.rectangle,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(2, 7, 2, 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (center)
                    Transform.translate(
                      offset: const Offset(0, -7),
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 180),
                        scale: selected ? 1.08 : 1,
                        child: Container(
                          key: const Key('assistantNavigationOrb'),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: AlignmentDirectional.topStart,
                              end: AlignmentDirectional.bottomEnd,
                              colors: dark
                                  ? [StudyColors.cyan, StudyColors.turquoise]
                                  : [
                                      StudyColors.assistantOrbLightStart,
                                      StudyColors.assistantOrbLightEnd
                                    ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.42),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (dark
                                        ? StudyColors.cyan
                                        : StudyColors.assistantOrbLightGlow)
                                    .withValues(alpha: 0.38),
                                blurRadius: 16,
                                spreadRadius: 1,
                              ),
                              BoxShadow(
                                color: (dark
                                        ? StudyColors.turquoise
                                        : StudyColors.assistantOrbLightEnd)
                                    .withValues(alpha: 0.34),
                                blurRadius: 18,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.smart_toy_rounded,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                      ),
                    )
                  else
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 36,
                      height: 29,
                      decoration: BoxDecoration(
                        color: selected
                            ? selectedColor.withValues(alpha: 0.11)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: selectedColor.withValues(alpha: 0.2),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        selected ? destination.selectedIcon : destination.icon,
                        color: color,
                        size: 22,
                      ),
                    ),
                  if (center)
                    Transform.translate(
                      offset: const Offset(0, -5),
                      child: _NavigationLabel(
                        text: destination.label,
                        color: color,
                        selected: selected,
                      ),
                    )
                  else ...[
                    const SizedBox(height: 2),
                    _NavigationLabel(
                      text: destination.label,
                      color: color,
                      selected: selected,
                    ),
                    const Spacer(),
                    AnimatedContainer(
                      key: selected
                          ? const Key('selectedNavigationIndicator')
                          : null,
                      duration: const Duration(milliseconds: 180),
                      width: selected ? 28 : 0,
                      height: 4,
                      decoration: BoxDecoration(
                        color: selectedColor,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: selectedColor.withValues(alpha: 0.45),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _NavigationLabel extends StatelessWidget {
  const _NavigationLabel({
    required this.text,
    required this.color,
    required this.selected,
  });

  final String text;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) => Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontSize: 10,
              height: 1.1,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
            ),
      );
}
