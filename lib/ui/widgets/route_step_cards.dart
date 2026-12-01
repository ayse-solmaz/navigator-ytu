import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';
import '../../core/theme/app_theme.dart';

class RouteStepCards extends StatefulWidget {
  const RouteStepCards({
    super.key,
    required this.buildingData,
    required this.steps,
    required this.currentIndex,
    required this.onStepChanged,
  });

  final BuildingData buildingData;
  final List<RouteStep> steps;
  final int currentIndex;
  final void Function(int index, RouteStep step) onStepChanged;

  @override
  State<RouteStepCards> createState() => _RouteStepCardsState();
}

class _RouteStepCardsState extends State<RouteStepCards> {
  late PageController _pageController;
  bool _isAnimatingProgrammatically = false;

  @override
  void initState() {
    super.initState();
    final safeInitial = widget.steps.isEmpty
        ? 0
        : widget.currentIndex.clamp(0, widget.steps.length - 1);
    _pageController = PageController(initialPage: safeInitial);
  }

  @override
  void didUpdateWidget(covariant RouteStepCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.steps.isEmpty) return;

    final clampedTarget = widget.currentIndex.clamp(0, widget.steps.length - 1);
    if (oldWidget.steps != widget.steps) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        _isAnimatingProgrammatically = true;
        _pageController.jumpToPage(clampedTarget);
        _isAnimatingProgrammatically = false;
      });
    } else if (oldWidget.currentIndex != widget.currentIndex &&
        _pageController.hasClients) {
      final currentPage = _pageController.page?.round() ?? 0;
      if (currentPage != clampedTarget) {
        _isAnimatingProgrammatically = true;
        _pageController
            .animateToPage(
              clampedTarget,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(() {
          _isAnimatingProgrammatically = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToIndex(int targetIndex) {
    if (targetIndex < 0 || targetIndex >= widget.steps.length) return;
    widget.onStepChanged(targetIndex, widget.steps[targetIndex]);
  }

  IconData _iconForStep(RouteStep step, int index, int total) {
    if (step.isBlockChange) return Icons.compare_arrows;
    if (step.isFloorChange) {
      return step.instruction.toLowerCase().contains('asansör')
          ? Icons.elevator_outlined
          : Icons.stairs_outlined;
    }
    if (index == 0) return Icons.trip_origin;
    if (index == total - 1) return Icons.location_on_outlined;
    return Icons.directions_walk;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();

    final total = widget.steps.length;
    final activeIdx = widget.currentIndex.clamp(0, total - 1);
    final remaining = total - 1 - activeIdx;

    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surfaceWhite,
          border: Border(top: BorderSide(color: AppColors.borderSubtle)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 82,
              child: PageView.builder(
                controller: _pageController,
                itemCount: total,
                onPageChanged: (index) {
                  if (_isAnimatingProgrammatically) return;
                  widget.onStepChanged(index, widget.steps[index]);
                },
                itemBuilder: (context, index) {
                  final step = widget.steps[index];
                  final floorText =
                      widget.buildingData.floorNameFor(step.floorId);

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvasBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceWhite,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.wallInner),
                          ),
                          child: Icon(
                            _iconForStep(step, index, total),
                            size: 19,
                            color: index == 0
                                ? AppColors.startEmerald
                                : index == total - 1
                                    ? AppColors.targetCoral
                                    : AppColors.routeBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Adım ${index + 1} / $total',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.routeBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${step.node.areaLabel} · $floorText',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                step.instruction,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed:
                      activeIdx > 0 ? () => _goToIndex(activeIdx - 1) : null,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.navyPrimary,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Önceki'),
                ),
                Expanded(
                  child: Text(
                    remaining > 0 ? '$remaining adım kaldı' : 'Hedefe ulaşıldı',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: activeIdx < total - 1
                      ? () => _goToIndex(activeIdx + 1)
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    activeIdx < total - 1 ? 'Sonraki Adım' : 'Tamamlandı',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
