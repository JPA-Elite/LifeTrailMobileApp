import 'package:flutter/material.dart';

class ActionButtons extends StatelessWidget {
  final String? interactLabel;
  final bool isSeat;
  final VoidCallback onInteract;
  final VoidCallback onPhone;
  final bool running;
  final ValueChanged<bool> onRunChanged;

  /// Hailing a passenger vehicle. Hidden when [onHail] is null (indoors or
  /// during a ride). [hailReady] lights the button when a bus or van is close.
  final VoidCallback? onHail;
  final bool hailReady;
  final bool hailActive;

  /// Stops the passenger vehicle early while riding. Non-null only during a
  /// paid ride; it replaces the RUN control while seated inside.
  final VoidCallback? onStopRide;
  final bool stopRequested;

  const ActionButtons({
    super.key,
    required this.interactLabel,
    this.isSeat = false,
    required this.onInteract,
    required this.onPhone,
    required this.running,
    required this.onRunChanged,
    this.onHail,
    this.hailReady = false,
    this.hailActive = false,
    this.onStopRide,
    this.stopRequested = false,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 24,
      bottom: 24,
      child: SafeArea(
        // Bottom inset only so left/right gutters stay symmetric
        // (matching the joystick's 24px margin) on cutout phones.
        top: false,
        left: false,
        right: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          // Pin everything to the right edge: when the (usually wider)
          // interact button appears/disappears, the RUN/PHONE row keeps
          // its right edge and never slides sideways.
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (interactLabel != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ElevatedButton.icon(
                  onPressed: onInteract,
                  icon: Icon(
                    isSeat ? Icons.chair_alt : Icons.touch_app,
                    size: 19,
                  ),
                  label: Text(interactLabel!),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSeat
                        ? const Color(0xFF2E7D5B)
                        : const Color(0xFFE0A100),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.38),
                        width: 1.2,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onHail != null) ...[
                  _roundBtn(
                    icon: Icons.pan_tool_alt,
                    label: 'HAIL',
                    active: hailActive || hailReady,
                    activeColor: hailActive || !hailReady
                        ? const Color(0xFF2E7D5B)
                        : const Color(0xFFE6A100),
                    onTap: onHail!,
                  ),
                  const SizedBox(width: 8),
                ],
                if (onStopRide != null) ...[
                  _roundBtn(
                    key: const ValueKey('action_stop_ride'),
                    icon: stopRequested
                        ? Icons.hourglass_top_rounded
                        : Icons.stop_rounded,
                    label: stopRequested ? 'STOPPING' : 'STOP',
                    active: true,
                    activeColor: const Color(0xFFC62828),
                    onTap: stopRequested ? null : onStopRide,
                  ),
                ] else ...[
                  _roundBtn(
                    icon: running
                        ? Icons.directions_run
                        : Icons.directions_walk,
                    label: 'RUN',
                    active: running,
                    onTap: () => onRunChanged(!running),
                  ),
                ],
                const SizedBox(width: 8),
                _roundBtn(
                  icon: Icons.smartphone,
                  label: 'PHONE',
                  onTap: onPhone,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundBtn({
    Key? key,
    required IconData icon,
    required String label,
    bool active = false,
    Color? activeColor,
    required VoidCallback? onTap,
  }) {
    final accent = activeColor ?? const Color(0xFF2E7D5B);
    final gradient = active
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_shade(accent, 0.16), _shade(accent, -0.14)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xB33D3B56), Color(0xB31C1B2B)],
          );
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          gradient: gradient,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: active ? 0.60 : 0.38),
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: InkWell(
          key: key,
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 23),
              const SizedBox(height: 1),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _shade(Color color, double amount) {
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}
