import 'package:flutter/material.dart';
import '../core/constants/default_categories.dart';

class CategoryIconPicker extends StatelessWidget {
  final String selectedIcon;
  final String selectedColor;
  final ValueChanged<String> onIconSelected;
  final ValueChanged<String> onColorSelected;

  const CategoryIconPicker({
    super.key,
    required this.selectedIcon,
    required this.selectedColor,
    required this.onIconSelected,
    required this.onColorSelected,
  });

  static const List<String> availableIcons = [
    'account_balance_wallet',
    'card_giftcard',
    'store',
    'volunteer_activism',
    'savings',
    'restaurant',
    'shopping_bag',
    'directions_car',
    'home',
    'school',
    'sports_esports',
    'medical_services',
    'receipt_long',
    'flight',
    'fitness_center',
    'local_gas_station',
    'pets',
    'phone_android',
    'movie',
    'coffee',
    'more_horiz',
  ];

  static const List<String> availableColors = [
    '#6C5CE7',
    '#0984E3',
    '#00B894',
    '#E17055',
    '#D63031',
    '#FD79A8',
    '#FDCB6E',
    '#00CEC9',
    '#636E72',
    '#2D3436',
    '#8E44AD',
    '#27AE60',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chọn màu sắc',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: availableColors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, index) {
              final colorHex = availableColors[index];
              final isSelected = colorHex.toLowerCase() == selectedColor.toLowerCase();
              final color = DefaultCategories.parseColor(colorHex);

              return GestureDetector(
                onTap: () => onColorSelected(colorHex),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.white : Colors.transparent,
                      width: 3,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: color.withOpacity(0.6),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            )
                          ]
                        : null,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 22)
                      : null,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Chọn biểu tượng',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: availableIcons.map((iconName) {
            final isSelected = iconName == selectedIcon;
            final currentColor = DefaultCategories.parseColor(selectedColor);

            return InkWell(
              onTap: () => onIconSelected(iconName),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isSelected
                      ? currentColor.withOpacity(0.15)
                      : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? currentColor : Colors.grey.withOpacity(0.2),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Icon(
                  DefaultCategories.getIconData(iconName),
                  color: isSelected ? currentColor : Colors.grey[700],
                  size: 24,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
