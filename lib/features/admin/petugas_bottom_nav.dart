import 'package:flutter/material.dart';
import 'package:resik/theme/app_colors.dart';

enum PetugasNavItem { home, scan, penjemputan, riwayat }

class PetugasBottomNav extends StatelessWidget {
  final PetugasNavItem active;
  final bool showScan;
  final ValueChanged<PetugasNavItem>? onSelected;

  const PetugasBottomNav({
    super.key,
    required this.active,
    this.showScan = true,
    this.onSelected,
  });

  static const _items = <(PetugasNavItem, IconData, String)>[
    (PetugasNavItem.home, Icons.home_outlined, 'Home'),
    (PetugasNavItem.scan, Icons.qr_code_scanner, 'Scan'),
    (PetugasNavItem.penjemputan, Icons.local_shipping_outlined, 'Penjemputan'),
    (PetugasNavItem.riwayat, Icons.history, 'Riwayat'),
  ];

  @override
  Widget build(BuildContext context) {
    final items = _items
        .where((item) => showScan || item.$1 != PetugasNavItem.scan)
        .toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.cardBg),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              for (final item in items)
                Expanded(child: _buildItem(item.$1, item.$2, item.$3)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(PetugasNavItem item, IconData icon, String label) {
    final isActive = item == active;
    final onTap = isActive || onSelected == null
        ? null
        : () => onSelected!(item);

    return Semantics(
      label: label,
      selected: isActive,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 64,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 26,
                color: isActive ? Colors.white : AppColors.primary,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
