import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class StatusFilterOption {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final String? count;
  const StatusFilterOption({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    this.count,
  });
}

class StatusFilterBar extends StatelessWidget {
  final List<StatusFilterOption> options;
  final String selectedKey;
  final ValueChanged<String> onChanged;
  const StatusFilterBar({
    super.key,
    required this.options,
    required this.selectedKey,
    required this.onChanged,
  }) : assert(options.length > 0);

  Widget _buildButton({
    required String label,
    required String filterKey,
    String? count,
    required IconData icon,
    required Color color,
    required double width,
  }) {
    final isSelected = selectedKey == filterKey;
    void selectFilter() {
      HapticFeedback.selectionClick();
      onChanged(filterKey);
    }

    return Semantics(
      button: true,
      onTap: selectFilter,
      selected: isSelected,
      label: count == null ? label : '$label: $count envíos',
      excludeSemantics: true,
      child: Tooltip(
        message: count == null ? label : '$label · $count',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeInOutCubic,
          width: width,
          height: 44,
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: selectFilter,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final showLabel = isSelected && constraints.maxWidth >= 100;
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: showLabel ? 10 : 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(icon, size: 20, color: color),
                            if (count != null)
                              Positioned(
                                top: -8,
                                right: -8,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 14,
                                    minHeight: 14,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    count,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: AppTextStyles.captionSize,
                                      fontWeight: FontWeight.w800,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (showLabel) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: color,
                                fontSize: AppTextStyles.captionSize,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minimumWidth = (options.length + 2) * 40.0;
          final width = constraints.maxWidth < minimumWidth
              ? minimumWidth
              : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              child: Row(
                children: [
                  for (final option in options)
                    _buildButton(
                      label: option.label,
                      filterKey: option.value,
                      count: option.count,
                      icon: option.icon,
                      color: option.color,
                      width:
                          width *
                          (selectedKey == option.value ? 3 : 1) /
                          (options.length + 2),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
