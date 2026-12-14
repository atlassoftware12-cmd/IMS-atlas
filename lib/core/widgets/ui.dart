import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/widgets/motion.dart';
import 'package:atlasims/features/pos/model/sale_model.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:flutter/material.dart';

/// A bordered surface with an optional header row (title, subtitle, action).
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    this.icon,
    this.iconColor,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.xl - 4),
    this.bodyPadding,
  });

  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final IconData? icon;
  final Color? iconColor;
  final Widget child;
  final EdgeInsets padding;

  /// Overrides [padding] for the body only, e.g. zero for edge-to-edge lists.
  final EdgeInsets? bodyPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasHeader = title != null || trailing != null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasHeader)
            Padding(
              padding: EdgeInsets.fromLTRB(
                padding.left,
                padding.top,
                padding.right - (trailing != null ? 8 : 0),
                bodyPadding != null ? AppSpace.md : 0,
              ),
              child: Row(
                children: [
                  if (icon != null) ...[
                    IconBadge(
                      icon: icon!,
                      color: iconColor ?? context.palette.brand,
                    ),
                    const SizedBox(width: AppSpace.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title != null)
                          Text(
                            title!,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          Padding(
            padding:
                bodyPadding ??
                (hasHeader ? padding.copyWith(top: AppSpace.lg) : padding),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// A single headline number with a quiet label and optional footnote.
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.footnote,
    this.footnoteColor,
  });

  final String label;
  final String value;
  final String? footnote;
  final Color? footnoteColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpace.sm),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: AppTypography.tabular(theme.textTheme.headlineLarge),
            maxLines: 1,
          ),
        ),
        if (footnote != null) ...[
          const SizedBox(height: AppSpace.xs),
          Text(
            footnote!,
            style: theme.textTheme.labelSmall?.copyWith(color: footnoteColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

/// A small coloured dot used for status instead of filled pills.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 7});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Stock level as a tinted pill: green when healthy, amber when low,
/// rose when out (or negative after an allowed oversell).
class StockLevel extends StatelessWidget {
  const StockLevel({super.key, required this.product, this.compact = false});

  final ProductModel product;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final qty = '${product.stockQuantity} ${product.unit}';
    final (Color color, String label) = product.isOutOfStock
        ? (p.danger, compact ? qty : 'Out · $qty')
        : product.isLowStock
        ? (p.warning, compact ? qty : 'Low · $qty')
        : (p.positive, qty);
    return Pill(label: label, color: color, dot: true);
  }
}

/// A small tinted capsule for status, payment method or category.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.dot = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            StatusDot(color: color, size: 6),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabular(
                Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Payment method as a coloured pill.
class PaymentPill extends StatelessWidget {
  const PaymentPill(this.method, {super.key});

  final PaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (Color color, IconData icon, String label) = switch (method) {
      PaymentMethod.cash => (p.positive, Icons.payments_outlined, 'Cash'),
      PaymentMethod.card => (p.info, Icons.credit_card_rounded, 'Card'),
      PaymentMethod.qr => (p.brand, Icons.qr_code_rounded, 'QR'),
      PaymentMethod.credit => (p.warning, Icons.schedule_rounded, 'Credit'),
    };
    return Pill(label: label, color: color, icon: icon);
  }
}

/// A rounded, tinted square holding an icon.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// Initials on a colour derived from [colorKey] (or [label]).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.label,
    this.colorKey,
    this.size = 36,
    this.circle = false,
  });

  final String label;
  final String? colorKey;
  final double size;
  final bool circle;

  static String initials(String text) {
    // Use letters only, so "Coca-Cola 500ml" gives "CC", not "C5".
    final words = text
        .split(RegExp(r'[^A-Za-z]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) {
      final t = text.trim();
      return t.isEmpty ? '?' : t[0].toUpperCase();
    }
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.swatchFor(colorKey ?? label);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.14),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size * 0.28),
      ),
      child: Text(
        initials(label),
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1,
        ),
      ),
    );
  }
}

/// A metric card with a coloured icon, an animated number and a footnote.
/// [highlight] renders it on the brand gradient for the headline metric.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.format,
    required this.icon,
    required this.color,
    this.footnote,
    this.footnoteColor,
    this.highlight = false,
    this.onTap,
  });

  final String label;
  final num value;
  final String Function(num) format;
  final IconData icon;
  final Color color;
  final String? footnote;
  final Color? footnoteColor;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final fg = highlight ? Colors.white : palette.textPrimary;
    final muted = highlight
        ? Colors.white.withValues(alpha: 0.78)
        : palette.textSecondary;

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.lg + 2),
        decoration: BoxDecoration(
          color: highlight ? null : theme.colorScheme.surface,
          gradient: highlight ? AppColors.brandGradient : null,
          borderRadius: BorderRadius.circular(AppSpace.radiusLg),
          border: highlight ? null : Border.all(color: palette.border),
          boxShadow: highlight
              ? [
                  BoxShadow(
                    color: AppColors.brand.withValues(alpha: 0.28),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ]
              : palette.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(color: muted),
                  ),
                ),
                highlight
                    ? Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, size: 18, color: Colors.white),
                      )
                    : IconBadge(icon: icon, color: color, size: 34),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedCount(
                value: value,
                format: format,
                style: AppTypography.tabular(
                  theme.textTheme.headlineLarge?.copyWith(color: fg),
                ),
              ),
            ),
            if (footnote != null) ...[
              const SizedBox(height: AppSpace.xs),
              Text(
                footnote!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: footnoteColor ?? muted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Uppercase column header for list/table layouts.
class TableHeaderText extends StatelessWidget {
  const TableHeaderText(this.text, {super.key, this.align = TextAlign.left});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.overline(context.palette.textTertiary),
    );
  }
}

/// Centres page content and caps its width on very wide screens.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.maxWidth = 1280});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Horizontal padding that grows with the window: 16 on phones, 32 on desktop.
EdgeInsets pagePadding(BuildContext context, {double top = AppSpace.xl}) {
  final w = MediaQuery.sizeOf(context).width;
  final h = w >= 1100 ? AppSpace.xxl : (w >= 600 ? AppSpace.xl : AppSpace.lg);
  return EdgeInsets.fromLTRB(h, top, h, AppSpace.xxl);
}

/// A full-height table: one bordered card with an optional header row and
/// hairline-separated rows. Place it inside an [Expanded].
class TableCard extends StatelessWidget {
  const TableCard({
    super.key,
    this.header,
    required this.itemCount,
    required this.itemBuilder,
    this.bottomPadding = 0,
  });

  final Widget? header;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Extra scroll space at the end, e.g. to clear a floating button.
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final border = context.palette.border;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null) ...[
            Container(
              color: context.palette.subtle.withValues(alpha: 0.6),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: AppSpace.md,
              ),
              child: header,
            ),
            Divider(color: border),
          ],
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.only(bottom: bottomPadding),
              itemCount: itemCount,
              separatorBuilder: (_, _) => Divider(color: border),
              itemBuilder: (context, index) {
                final row = itemBuilder(context, index);
                if (index >= 14) return row;
                return FadeSlideIn(
                  delay: Motion.stagger(index),
                  offset: const Offset(0, 10),
                  child: row,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact dropdown that shows "Label: Value ▾" and opens a menu.
class MenuSelect<T> extends StatelessWidget {
  const MenuSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onSelected,
  });

  final String label;
  final T value;
  final List<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: [
        for (final option in options)
          MenuItemButton(
            onPressed: () => onSelected(option),
            trailingIcon: option == value
                ? Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: palette.textPrimary,
                  )
                : null,
            child: Text(optionLabel(option)),
          ),
      ],
      builder: (context, controller, _) => OutlinedButton(
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.only(left: AppSpace.md, right: AppSpace.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label: ',
              style: theme.textTheme.labelLarge?.copyWith(
                color: palette.textTertiary,
              ),
            ),
            Text(optionLabel(value)),
            const SizedBox(width: 2),
            Icon(
              Icons.expand_more_rounded,
              size: 18,
              color: palette.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
