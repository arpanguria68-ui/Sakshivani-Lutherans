import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_tokens.dart';

/// Physical 3D-lipped tactile button inspired by Duolingo's latest layout and
/// Emil Kowalski's motion engineering curve (`Cubic(0.23, 1, 0.32, 1)`).
///
/// Press down is instant and tactile (`90ms`), release rebounds smoothly
/// (`180ms`), fully interruptible, supports keyboard `Tab`/`Enter`/`Space`
/// with a visible focus ring, blocks double-taps when [isLoading] is true,
/// and respects `MediaQuery.disableAnimations`.
class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color = AppColors.primary,
    this.lipColor,
    this.borderRadius = AppRadii.lg,
    this.lipHeight = 4,
    this.minHeight = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
    this.border,
    this.isLoading = false,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final Color? lipColor;
  final double borderRadius;
  final double lipHeight;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final BoxBorder? border;
  final bool isLoading;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _pressed = false;
  bool _focused = false;

  static Color _darken(Color c, double amount) {
    final HSLColor hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }

  void _setPressed(bool value) {
    if (widget.onPressed == null || widget.isLoading || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _activate() {
    if (widget.onPressed == null || widget.isLoading) return;
    HapticFeedback.lightImpact();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final bool disabled = widget.onPressed == null || widget.isLoading;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final double depth = disabled ? 0.0 : widget.lipHeight;
    final Color effectiveLip = widget.lipColor ?? _darken(widget.color, 0.14);
    final double shiftY = (_pressed && !disabled) ? (depth - 1.0).clamp(0.0, depth) : 0.0;
    final double activeLip = (_pressed && !disabled) ? 1.0 : depth;
    final Color focusRingColor = Theme.of(context).colorScheme.primary;

    final Widget content = widget.isLoading
        ? const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
          )
        : widget.child;

    return Semantics(
      button: true,
      enabled: !disabled,
      child: FocusableActionDetector(
        enabled: !disabled,
        onShowFocusHighlight: (bool show) {
          if (_focused != show) setState(() => _focused = show);
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _activate();
            return null;
          }),
        },
        child: Listener(
          onPointerDown: (_) => _setPressed(true),
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: disabled ? null : _activate,
            child: Padding(
              padding: EdgeInsets.only(bottom: depth),
              child: AnimatedContainer(
                duration: reduced
                    ? Duration.zero
                    : Duration(milliseconds: _pressed ? 90 : 180),
                curve: _pressed ? Curves.easeOut : const Cubic(0.23, 1.0, 0.32, 1.0),
                transform: Matrix4.translationValues(0, shiftY, 0),
                constraints: BoxConstraints(minHeight: widget.minHeight),
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  border: _focused
                      ? Border.all(color: focusRingColor, width: 2.5)
                      : widget.border,
                  boxShadow: disabled || activeLip <= 0
                      ? null
                      : <BoxShadow>[
                          BoxShadow(
                            color: effectiveLip,
                            offset: Offset(0, activeLip),
                            blurRadius: 0,
                          ),
                        ],
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Smooth sliding pill segment bar with constant font weight (no layout shift),
/// shared color tokens, and keyboard focus support.
class TactileSegmentBar extends StatelessWidget {
  const TactileSegmentBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Color track = isDark ? AppColors.darkTrack : AppColors.creamTrack;
    final Color thumb = isDark ? AppColors.primary : Colors.white;
    final Color activeText = isDark ? Colors.white : AppColors.inkDark;
    final Color idleText = isDark ? AppColors.darkInkMuted : AppColors.inkMuted;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double segWidth = constraints.maxWidth / labels.length;
          return Stack(
            children: <Widget>[
              AnimatedPositioned(
                duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
                curve: const Cubic(0.23, 1.0, 0.32, 1.0),
                left: segWidth * selectedIndex,
                top: 0,
                bottom: 0,
                width: segWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: thumb,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    boxShadow: isDark
                        ? null
                        : <BoxShadow>[
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                ),
              ),
              Row(
                children: List<Widget>.generate(labels.length, (int i) {
                  final bool selected = i == selectedIndex;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        onTap: () {
                          if (!selected) {
                            HapticFeedback.selectionClick();
                            onSelected(i);
                          }
                        },
                        child: Center(
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: selected ? activeText : idleText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}
