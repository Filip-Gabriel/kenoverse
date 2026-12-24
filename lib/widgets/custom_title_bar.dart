import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

/// A custom desktop window title bar that seamlessly matches the app's theme.
/// Includes window dragging, double-click to maximize/restore,
/// and custom minimize, maximize/restore, and close buttons.
class CustomTitleBar extends StatefulWidget implements PreferredSizeWidget {
  final String title;

  const CustomTitleBar({
    super.key,
    this.title = 'kenoverse',
  });

  @override
  Size get preferredSize => const Size.fromHeight(38.0);

  @override
  State<CustomTitleBar> createState() => _CustomTitleBarState();
}

class _CustomTitleBarState extends State<CustomTitleBar> with WindowListener {
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && _isDesktopPlatform) {
      windowManager.addListener(this);
      _checkMaximized();
    }
  }

  bool get _isDesktopPlatform =>
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux;

  @override
  void dispose() {
    if (!kIsWeb && _isDesktopPlatform) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  Future<void> _checkMaximized() async {
    try {
      final isMax = await windowManager.isMaximized();
      if (mounted) {
        setState(() {
          _isMaximized = isMax;
        });
      }
    } catch (_) {}
  }

  @override
  void onWindowMaximize() {
    if (mounted) {
      setState(() {
        _isMaximized = true;
      });
    }
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) {
      setState(() {
        _isMaximized = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final backgroundColor = colorScheme.surface;
    final iconColor = colorScheme.onSurfaceVariant;

    return Container(
      height: 38.0,
      color: backgroundColor,
      child: Row(
        children: [
          // Drag handle and title area
          Expanded(
            child: DragToMoveArea(
              child: GestureDetector(
                onDoubleTap: () async {
                  if (_isMaximized) {
                    await windowManager.unmaximize();
                  } else {
                    await windowManager.maximize();
                  }
                },
                child: Container(
                  color: Colors.transparent, // Ensures hit-testing across entire drag region
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.music_note_rounded,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Minimize Button
          _WindowButton(
            icon: Icons.minimize_rounded,
            tooltip: 'Minimize',
            iconColor: iconColor,
            hoverColor: colorScheme.surfaceContainerHighest,
            hoverIconColor: colorScheme.onSurface,
            onPressed: () async {
              await windowManager.minimize();
            },
          ),
          // Maximize / Restore Button
          _WindowButton(
            icon: _isMaximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
            tooltip: _isMaximized ? 'Restore' : 'Maximize',
            iconColor: iconColor,
            hoverColor: colorScheme.surfaceContainerHighest,
            hoverIconColor: colorScheme.onSurface,
            onPressed: () async {
              if (_isMaximized) {
                await windowManager.unmaximize();
              } else {
                await windowManager.maximize();
              }
            },
          ),
          // Close Button
          _WindowButton(
            icon: Icons.close_rounded,
            tooltip: 'Close',
            iconColor: iconColor,
            hoverColor: colorScheme.error,
            hoverIconColor: colorScheme.onError,
            onPressed: () async {
              await windowManager.close();
            },
          ),
        ],
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final Color iconColor;
  final Color hoverColor;
  final Color? hoverIconColor;
  final VoidCallback onPressed;

  const _WindowButton({
    required this.icon,
    required this.tooltip,
    required this.iconColor,
    required this.hoverColor,
    this.hoverIconColor,
    required this.onPressed,
  });

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final currentColor = _isHovered
        ? (widget.hoverIconColor ?? widget.iconColor)
        : widget.iconColor;

    final buttonWidget = MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 46,
          height: 38,
          color: _isHovered ? widget.hoverColor : Colors.transparent,
          child: Center(
            child: Icon(
              widget.icon,
              size: 16,
              color: currentColor,
            ),
          ),
        ),
      ),
    );

    if (Overlay.maybeOf(context) != null) {
      return Tooltip(
        message: widget.tooltip,
        child: buttonWidget,
      );
    }

    return buttonWidget;
  }
}
