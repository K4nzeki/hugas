import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/sibling.dart';

// M3 Dark Theme palette
class HugasTheme {
  static const Color darkBackground = Color(0xFF050A14); // Near-black navy
  static const Color darkCard = Color(0xFF121A2B); // Raised navy card
  static const Color darkCardBorder = Color(0xFF1E293B);
  static const Color accentBlue = Color(0xFF38BDF8); // Bright sky blue
  static const Color awayOrange = Color(0xFFF97316);
  static const Color confirmedGreen = Color(0xFF22C55E);
  static const Color destructiveRed = Color(0xFFEF4444);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);

  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: accentBlue,
        surface: darkCard,
        background: darkBackground,
        error: destructiveRed,
        onPrimary: Colors.black,
        onSurface: textPrimary,
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkCardBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkCard,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkCard,
        indicatorColor: accentBlue.withValues(alpha: 0.2),
        iconTheme: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const IconThemeData(color: accentBlue);
          }
          return const IconThemeData(color: textSecondary);
        }),
        labelTextStyle: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const TextStyle(color: accentBlue, fontWeight: FontWeight.bold, fontSize: 12);
          }
          return const TextStyle(color: textSecondary, fontSize: 12);
        }),
      ),
    );
  }
}

// Haptics Helper
class HugasHaptics {
  static void light() => HapticFeedback.lightImpact();
  static void medium() => HapticFeedback.mediumImpact();
  static void heavy() => HapticFeedback.heavyImpact();
}

// HUD Pill Overlay (Floating confirmation pill auto-dismissing in 2s)
class HudPill {
  static void show(BuildContext context, String message, {bool isError = false}) {
    HugasHaptics.medium();
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 12,
        left: 24,
        right: 24,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isError ? HugasTheme.destructiveRed : HugasTheme.darkCard,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: isError ? Colors.transparent : HugasTheme.accentBlue, width: 1.5),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isError ? Icons.error_outline : Icons.check_circle,
                    color: isError ? Colors.white : HugasTheme.accentBlue,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    message,
                    style: TextStyle(
                      color: isError ? Colors.white : HugasTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 2200), () {
      entry.remove();
    });
  }
}

// Short Pop Icon Animation (<200ms)
class PopIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;

  const PopIcon({super.key, required this.icon, required this.color, this.size = 24});

  @override
  State<PopIcon> createState() => _PopIconState();
}

class _PopIconState extends State<PopIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 50),
    ]).animate(_controller);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Icon(widget.icon, color: widget.color, size: widget.size),
    );
  }
}

// Turn Order Queue Visualizer (circles joined by a line, highlighting next washer and away status)
class TurnQueueVisualizer extends StatelessWidget {
  final List<Sibling> siblings;
  final Sibling? nextSibling;

  const TurnQueueVisualizer({super.key, required this.siblings, this.nextSibling});

  @override
  Widget build(BuildContext context) {
    if (siblings.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TURN ROTATION QUEUE',
          style: TextStyle(color: HugasTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: siblings.length,
            separatorBuilder: (_, __) => Container(
              width: 24,
              height: 2,
              margin: const EdgeInsets.only(top: 20),
              color: HugasTheme.darkCardBorder,
            ),
            itemBuilder: (context, index) {
              final sibling = siblings[index];
              final isNext = nextSibling?.id == sibling.id;
              final isAway = sibling.isAway;

              return Column(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isNext
                          ? HugasTheme.accentBlue
                          : isAway
                              ? HugasTheme.awayOrange.withValues(alpha: 0.2)
                              : HugasTheme.darkCard,
                      border: Border.all(
                        color: isNext
                            ? HugasTheme.accentBlue
                            : isAway
                                ? HugasTheme.awayOrange
                                : HugasTheme.darkCardBorder,
                        width: isNext ? 2.5 : 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        sibling.name.isNotEmpty ? sibling.name[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: isNext ? Colors.black : HugasTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAway ? '${sibling.name} (Away)' : sibling.name,
                    style: TextStyle(
                      color: isNext
                          ? HugasTheme.accentBlue
                          : isAway
                              ? HugasTheme.awayOrange
                              : HugasTheme.textSecondary,
                      fontSize: 10,
                      fontWeight: isNext ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
