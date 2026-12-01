import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';
import '../../core/navigation_engine.dart';
import '../../core/services/place_search_service.dart';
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
          backgroundColor: const Color(0xFF111A2E),
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF24334D)),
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
      backgroundColor: const Color(0xFF111A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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

  String _formatFloor(int floor) {
    if (floor == 0) return 'Zemin Kat';
    return '$floor. Kat';
  }

  IconData _iconForType(NodeType type) {
    switch (type) {
      case NodeType.room:
        return Icons.meeting_room_rounded;
      case NodeType.lab:
        return Icons.science_rounded;
      case NodeType.amfi:
        return Icons.stadium_rounded;
      case NodeType.office:
        return Icons.business_center_rounded;
      case NodeType.stairs:
        return Icons.stairs_rounded;
      case NodeType.elevator:
        return Icons.elevator_rounded;
      case NodeType.staffElevator:
        return Icons.lock_rounded;
      case NodeType.entrance:
        return Icons.door_front_door_rounded;
      case NodeType.wc:
        return Icons.wc_rounded;
      case NodeType.canteen:
        return Icons.local_cafe_rounded;
      case NodeType.conference:
        return Icons.campaign_rounded;
      case NodeType.corridor:
      case NodeType.other:
        return Icons.place_rounded;
    }
  }

  Color _colorForType(NodeType type) {
    switch (type) {
      case NodeType.entrance:
        return const Color(0xFF10B981);
      case NodeType.room:
        return const Color(0xFF38BDF8);
      case NodeType.lab:
        return const Color(0xFF60A5FA);
      case NodeType.amfi:
        return const Color(0xFF818CF8);
      case NodeType.office:
        return const Color(0xFFA78BFA);
      case NodeType.stairs:
        return const Color(0xFFF59E0B);
      case NodeType.elevator:
        return const Color(0xFF22D3EE);
      case NodeType.staffElevator:
        return const Color(0xFFF43F5E);
      case NodeType.wc:
        return const Color(0xFF2DD4BF);
      case NodeType.canteen:
        return const Color(0xFFFB923C);
      case NodeType.conference:
        return const Color(0xFFE879F9);
      case NodeType.corridor:
      case NodeType.other:
        return const Color(0xFF94A3B8);
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = widget.engine.searchPlaces(
      _searchController.text,
      category: _selectedCategory,
    );

    return Column(
      children: [
        // Üst başlık
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
          child: Row(
            children: [
              Icon(
                widget.isStartSelection
                    ? Icons.trip_origin_rounded
                    : Icons.flag_rounded,
                size: 20,
                color: widget.isStartSelection
                    ? const Color(0xFF10B981)
                    : const Color(0xFFF43F5E),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFF8FAFC),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Kapat',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),

        // Arama kutusu
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Derslik, laboratuvar, kantin ara (örn: c106)...',
              hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Temizle',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFF0B1120),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2B3B58)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2B3B58)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF38BDF8)),
              ),
            ),
          ),
        ),

        // Başlangıç seçiminde QR ile konum belirleme butonu
        if (widget.isStartSelection) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleQrPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2DD4BF),
                  side: const BorderSide(color: Color(0xFF2DD4BF)),
                  backgroundColor: const Color(0x1A2DD4BF),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                label: const Text(
                  'QR Kod Okutarak Konum Belirle',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],

        // Kategori filtre çipleri
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: SizedBox(
            height: 36,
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
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                  },
                );
              },
            ),
          ),
        ),

        const Divider(height: 1, color: Color(0xFF1F2D45)),

        // Sonuç listesi
        Expanded(
          child: results.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 40,
                          color: Color(0xFF64748B),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Aramanızla eşleşen mekan bulunamadı.',
                          style: TextStyle(color: Color(0xFF94A3B8)),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    indent: 60,
                    color: Color(0xFF1A253D),
                  ),
                  itemBuilder: (context, index) {
                    final node = results[index];
                    final accent = _colorForType(node.type);
                    return ListTile(
                      dense: true,
                      onTap: () => Navigator.of(context).pop(node),
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(_iconForType(node.type),
                            size: 18, color: accent),
                      ),
                      title: Text(
                        node.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF1F5F9),
                        ),
                      ),
                      subtitle: Text(
                        '${node.block.name} Blok · ${_formatFloor(node.floor)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
