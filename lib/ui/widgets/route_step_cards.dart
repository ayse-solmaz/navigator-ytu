import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';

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
              duration: const Duration(milliseconds: 240),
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
    if (step.isBlockChange) return Icons.compare_arrows_rounded;
    if (step.isFloorChange) {
      return step.instruction.toLowerCase().contains('asansör')
          ? Icons.elevator_rounded
          : Icons.stairs_rounded;
    }
    if (index == 0) return Icons.trip_origin_rounded;
    if (index == total - 1) return Icons.flag_rounded;
    return Icons.directions_walk_rounded;
  }

  Color _accentForStep(RouteStep step, int index, int total) {
    if (step.isBlockChange) return const Color(0xFF38BDF8);
    if (step.isFloorChange) return const Color(0xFFF59E0B);
    if (index == 0) return const Color(0xFF10B981);
    if (index == total - 1) return const Color(0xFFF43F5E);
    return const Color(0xFF2DD4BF);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();

    final total = widget.steps.length;
    final activeIdx = widget.currentIndex.clamp(0, total - 1);

    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF111A2E),
          border: Border(top: BorderSide(color: Color(0xFF1F2D45))),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 92,
              child: PageView.builder(
                controller: _pageController,
                itemCount: total,
                onPageChanged: (index) {
                  if (_isAnimatingProgrammatically) return;
                  widget.onStepChanged(index, widget.steps[index]);
                },
                itemBuilder: (context, index) {
                  final step = widget.steps[index];
                  final accent = _accentForStep(step, index, total);
                  final icon = _iconForStep(step, index, total);
                  final floorText = widget.buildingData.floorNameFor(step.floorId);

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF162238),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Icon(icon, color: accent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Adım ${index + 1} / $total',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0D1526),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: const Color(0xFF2B3B58),
                                      ),
                                    ),
                                    child: Text(
                                      '${step.node.areaLabel} · $floorText',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFCBD5E1),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                step.instruction,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFF8FAFC),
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
                TextButton.icon(
                  onPressed:
                      activeIdx > 0 ? () => _goToIndex(activeIdx - 1) : null,
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('Önceki'),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(total, (index) {
                      final isCurrent = index == activeIdx;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isCurrent ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? const Color(0xFF2DD4BF)
                              : const Color(0xFF334155),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                ),
                FilledButton.icon(
                  onPressed: activeIdx < total - 1
                      ? () => _goToIndex(activeIdx + 1)
                      : null,
                  icon: Icon(
                    activeIdx < total - 1
                        ? Icons.arrow_forward_rounded
                        : Icons.check_rounded,
                    size: 16,
                  ),
                  label: Text(
                    activeIdx < total - 1 ? 'Sonraki Adım' : 'Varış',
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
