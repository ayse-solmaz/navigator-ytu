import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';
import '../../core/navigation_engine.dart';
import '../../core/services/place_search_service.dart';
import '../../core/theme/app_theme.dart';
import '../qr_scanner_screen.dart';

class PlacePickerSheet extends StatefulWidget {
  const PlacePickerSheet({
    super.key,
    required this.engine,
    required this.title,
    this.isStartSelection = false,
    this.onQrScanRequested,
  });

  final NavigationEngine engine;
  final String title;
  final bool isStartSelection;
  final VoidCallback? onQrScanRequested;

  static Future<MapNode?> show(
    BuildContext context, {
    required NavigationEngine engine,
    required String title,
    bool isStartSelection = false,
    VoidCallback? onQrScanRequested,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 640;

    if (isWide) {
      return showDialog<MapNode>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: AppColors.surfaceWhite,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
            child: PlacePickerSheet(
              engine: engine,
              title: title,
              isStartSelection: isStartSelection,
              onQrScanRequested: onQrScanRequested,
            ),
          ),
        ),
      );
    }

    return showModalBottomSheet<MapNode>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.85;
        return SizedBox(
          height: maxHeight,
          child: PlacePickerSheet(
            engine: engine,
            title: title,
            isStartSelection: isStartSelection,
            onQrScanRequested: onQrScanRequested,
          ),
        );
      },
    );
  }

  @override
  State<PlacePickerSheet> createState() => _PlacePickerSheetState();
}

class _PlacePickerSheetState extends State<PlacePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = PlaceCategory.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleQrPressed() async {
    if (widget.onQrScanRequested != null) {
      widget.onQrScanRequested!();
      return;
    }

    final scannedNode = await Navigator.of(context).push<MapNode>(
      MaterialPageRoute(
        builder: (_) => QrScannerScreen(engine: widget.engine),
      ),
    );
    if (!mounted || scannedNode == null) return;
    Navigator.of(context).pop<MapNode>(scannedNode);
  }

  IconData _iconForType(NodeType type) {
    switch (type) {
      case NodeType.room:
        return Icons.meeting_room_outlined;
      case NodeType.lab:
        return Icons.science_outlined;
      case NodeType.amfi:
        return Icons.stadium_outlined;
      case NodeType.office:
        return Icons.business_center_outlined;
      case NodeType.stairs:
        return Icons.stairs_outlined;
      case NodeType.elevator:
        return Icons.elevator_outlined;
      case NodeType.entrance:
        return Icons.door_front_door_outlined;
      case NodeType.wc:
        return Icons.wc_outlined;
      case NodeType.conference:
        return Icons.campaign_outlined;
      case NodeType.corridor:
      case NodeType.other:
        return Icons.place_outlined;
    }
  }

  Color _fillForType(NodeType type) {
    switch (type) {
      case NodeType.room:
      case NodeType.amfi:
        return AppColors.roomFill;
      case NodeType.lab:
        return AppColors.labFill;
      case NodeType.office:
      case NodeType.conference:
        return AppColors.officeFill;
      case NodeType.other:
        return AppColors.otherFill;
      case NodeType.stairs:
      case NodeType.elevator:
      case NodeType.wc:
      case NodeType.entrance:
      case NodeType.corridor:
        return AppColors.commonFill;
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = widget.engine.searchPlaces(
      _searchController.text,
      category: _selectedCategory,
    );
    final building = widget.engine.buildingData;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.isStartSelection
                      ? AppColors.startEmerald
                      : AppColors.targetCoral,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Kapat',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Derslik, laboratuvar veya birim ara...',
              hintStyle: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13.5,
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 19,
                color: AppColors.textSecondary,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Temizle',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close, size: 18),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.canvasBg,
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.borderSubtle),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.routeBlue),
              ),
            ),
          ),
        ),
        if (widget.isStartSelection)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleQrPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.borderSubtle),
                  backgroundColor: AppColors.canvasBg,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner, size: 18),
                label: const Text(
                  'QR Kod Okutarak Konum Belirle',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: PlaceCategory.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final category = PlaceCategory.values[index];
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                  },
                );
              },
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.borderSubtle),
        Expanded(
          child: results.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Aramanızla eşleşen mekan bulunamadı.',
                      style: TextStyle(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    indent: 60,
                    color: AppColors.borderSubtle,
                  ),
                  itemBuilder: (context, index) {
                    final node = results[index];
                    return ListTile(
                      dense: true,
                      onTap: () => Navigator.of(context).pop(node),
                      leading: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _fillForType(node.type),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.wallInner),
                        ),
                        child: Icon(
                          _iconForType(node.type),
                          size: 17,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                      title: Text(
                        node.label,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        '${node.areaLabel} · ${building.floorNameFor(node.floorId)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
