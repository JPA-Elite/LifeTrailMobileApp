import 'package:flutter/material.dart';

class ActionButtons extends StatelessWidget {
  final String? interactLabel;
  final bool isSeat;
  final VoidCallback onInteract;
  final VoidCallback onPhone;
  final VoidCallback onHome;

  /// False hides the HOME button (inside the home building, where it is
  /// already home).
  final bool showHome;
  final bool running;
  final ValueChanged<bool> onRunChanged;

  const ActionButtons({
    super.key,
    required this.interactLabel,
    this.isSeat = false,
    required this.onInteract,
    required this.onPhone,
    required this.onHome,
    this.showHome = true,
    required this.running,
    required this.onRunChanged,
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
                  icon: Icon(isSeat ? Icons.chair_alt : Icons.touch_app),
                  label: Text(interactLabel!),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSeat
                        ? const Color(0xFF2E7D5B)
                        : Colors.amber.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showHome) ...[
                  _roundBtn(
                    icon: Icons.home_rounded,
                    label: 'HOME',
                    onTap: onHome,
                  ),
                  const SizedBox(width: 8),
                ],
                _roundBtn(
                  icon: running ? Icons.directions_run : Icons.directions_walk,
                  label: 'RUN',
                  active: running,
                  onTap: () => onRunChanged(!running),
                ),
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
    required IconData icon,
    required String label,
    bool active = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: active ? Colors.green.shade700 : Colors.black.withAlpha(150),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white70),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}
