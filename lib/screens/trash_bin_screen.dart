import 'dart:math' as math;

import 'package:flutter/material.dart' hide DayPeriod;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/state/game_state.dart';
import '../models/game_time.dart';
import '../services/audio_service.dart';

/// Summary handed back to GameScreen when the trash bin scene closes.
class TrashBinResult {
  const TrashBinResult({this.message});

  final String? message;
}

class _TrashInfo {
  const _TrashInfo(this.name, this.emoji, this.refund);

  final String name;
  final String emoji;

  /// Cents returned per item by the recycling machine.
  final int refund;
}

const Map<String, _TrashInfo> _trashInfo = {
  'trash_paper': _TrashInfo('Crumpled Paper', '📄', 0),
  'trash_wrapper': _TrashInfo('Snack Wrapper', '🍬', 0),
  'trash_bottle': _TrashInfo('Plastic Bottle', '🍾', 2),
  'trash_can': _TrashInfo('Soda Can', '🥫', 3),
};

const List<String> _litterPool = [
  'trash_wrapper',
  'trash_paper',
  'trash_paper',
  'trash_bottle',
  'trash_can',
];

/// Full-screen working trash bin: pick up litter nearby, collect garbage in
/// your inventory, then throw it into the bin. Recyclables pay a small cash
/// refund, cleaning lifts your mood and charm, and each bin fills up per day
/// (the town truck empties it every morning).
class TrashBinScreen extends ConsumerStatefulWidget {
  const TrashBinScreen({super.key, required this.binId});

  final String binId;

  @override
  ConsumerState<TrashBinScreen> createState() => _TrashBinScreenState();
}

class _TrashBinScreenState extends ConsumerState<TrashBinScreen>
    with TickerProviderStateMixin {
  static const int capacity = 12;
  static const int maxLitterPerDay = 4;

  late final AnimationController _ambient;
  late final AnimationController _throwAnim;
  final math.Random _rnd = math.Random();

  String? _notice;
  bool _noticeOk = true;
  String? _lastSummary;
  int _thrownNow = 0;

  String get _dayKey => 'bin_${widget.binId}_day';
  String get _fillKey => 'bin_${widget.binId}_fill';
  String get _litterDayKey => 'bin_${widget.binId}_litter_day';
  String get _litterKey => 'bin_${widget.binId}_litter';

  int _fill(GameState gs) =>
      gs.flags[_dayKey] == gs.time.day ? (gs.flags[_fillKey] ?? 0) : 0;

  int _litterPicked(GameState gs) =>
      gs.flags[_litterDayKey] == gs.time.day ? (gs.flags[_litterKey] ?? 0) : 0;

  int _heldTrash(GameState gs) {
    var total = 0;
    for (final id in _trashInfo.keys) {
      total += gs.itemCount(id);
    }
    return total;
  }

  int _recycleRefund(GameState gs) {
    var refund = 0;
    _trashInfo.forEach((id, info) {
      refund += gs.itemCount(id) * info.refund;
    });
    return refund;
  }

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
    _throwAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _ambient.dispose();
    _throwAnim.dispose();
    super.dispose();
  }

  void _pickLitter() {
    final gs = ref.read(gameStateProvider);
    if (_litterPicked(gs) >= maxLitterPerDay) {
      HapticFeedback.heavyImpact();
      setState(() {
        _notice =
            'The pavement around this bin is clean for today. Come back '
            'tomorrow.';
        _noticeOk = false;
      });
      return;
    }
    if (gs.player.energy < 2) {
      HapticFeedback.heavyImpact();
      setState(() {
        _notice = 'You are too tired to bend down right now. Rest first.';
        _noticeOk = false;
      });
      return;
    }
    final id = _litterPool[_rnd.nextInt(_litterPool.length)];
    final info = _trashInfo[id]!;
    gs.flags[_litterDayKey] = gs.time.day;
    gs.flags[_litterKey] = _litterPicked(gs) + 1;
    gs.addItem(id, 1);
    gs.advanceMinutes(10);
    gs.changeEnergy(-2);
    gs.addHappiness(1);
    AudioService().interact();
    HapticFeedback.mediumImpact();
    final message =
        'You pick up a ${info.name.toLowerCase()} from the pavement. '
        'It is in your bag — throw it in the bin. Mood +1, Energy -2.';
    _lastSummary = message;
    setState(() {
      _notice = message;
      _noticeOk = true;
    });
  }

  void _throwGarbage() {
    final gs = ref.read(gameStateProvider);
    final fill = _fill(gs);
    final space = capacity - fill;
    if (space <= 0) {
      HapticFeedback.heavyImpact();
      setState(() {
        _notice = 'This bin is full. The town truck empties it every morning.';
        _noticeOk = false;
      });
      return;
    }
    var remaining = space;
    var total = 0;
    var refund = 0;
    for (final entry in _trashInfo.entries) {
      final count = gs.itemCount(entry.key);
      if (count <= 0) continue;
      final take = count < remaining ? count : remaining;
      if (take <= 0) break;
      gs.removeItem(entry.key, take);
      total += take;
      remaining -= take;
      refund += take * entry.value.refund;
    }
    if (total == 0) {
      HapticFeedback.heavyImpact();
      setState(() {
        _notice =
            'You have no garbage to throw. Pick up litter around the bin '
            'first.';
        _noticeOk = false;
      });
      return;
    }
    gs.flags[_dayKey] = gs.time.day;
    gs.flags[_fillKey] = fill + total;
    gs.advanceMinutes(5);
    gs.addHappiness(2);
    gs.addCharm(1);
    if (refund > 0) gs.addMoney(refund);
    _thrownNow = total;
    _throwAnim.forward(from: 0);
    AudioService().interact();
    HapticFeedback.mediumImpact();
    final left = _heldTrash(gs);
    final message =
        'You throw $total ${total == 1 ? 'piece' : 'pieces'} of garbage into '
        'the bin. Mood +2, Charm +1'
        '${refund > 0 ? ', recycling refund +₱$refund' : ''}'
        '${left > 0 ? '. $left still in your bag.' : '.'}';
    _lastSummary = message;
    setState(() {
      _notice = message;
      _noticeOk = true;
    });
  }

  void _close() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop(TrashBinResult(message: _lastSummary));
  }

  @override
  Widget build(BuildContext context) {
    final gs = ref.watch(gameStateProvider);
    final fill = _fill(gs).clamp(0, capacity);
    final held = _heldTrash(gs);
    final refund = _recycleRefund(gs);
    final picked = _litterPicked(gs);
    final period = gs.time.period;
    final binGreen =
        (widget.binId.codeUnits.fold<int>(0, (a, b) => a + b) % 2) == 0;

    return Scaffold(
      backgroundColor: const Color(0xFF10151A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([_ambient, _throwAnim]),
            builder: (context, _) => CustomPaint(
              painter: _BinScenePainter(
                t: _ambient.value,
                period: period,
                binColor: binGreen
                    ? const Color(0xFF2E8B57)
                    : const Color(0xFF3A7CA5),
                fill: fill,
                capacity: capacity,
                throwProgress: _throwAnim.isAnimating ? _throwAnim.value : 0,
                thrownNow: _thrownNow,
              ),
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                return Column(
                  children: [
                    _topBar(gs, period),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: wide ? 400 : 460,
                            maxHeight: wide
                                ? constraints.maxHeight - 60
                                : constraints.maxHeight * 0.82,
                          ),
                          child: _panel(
                            gs,
                            fill: fill,
                            held: held,
                            refund: refund,
                            picked: picked,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(GameState gs, DayPeriod period) {
    return Row(
      children: [
        Material(
          color: Colors.black.withAlpha(145),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: _close,
            borderRadius: BorderRadius.circular(999),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(9, 6, 12, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_back_rounded,
                    size: 16,
                    color: Color(0xFFEAF4EE),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Step back',
                    style: TextStyle(
                      color: Color(0xFFEAF4EE),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TOWN TRASH BIN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
              Text(
                'Keep the streets clean — pick up litter, throw garbage',
                style: TextStyle(
                  color: Color(0xFFCFE3D6),
                  fontSize: 9.5,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                ),
              ),
            ],
          ),
        ),
        _Pill(
          icon: Icons.schedule_rounded,
          label: gs.time.clockLabel,
          tint: const Color(0xFF9BD8FF),
        ),
      ],
    );
  }

  Widget _panel(
    GameState gs, {
    required int fill,
    required int held,
    required int refund,
    required int picked,
  }) {
    final isFull = fill >= capacity;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF17211C).withAlpha(240),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF6FCF97).withAlpha(70)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6FCF97), Color(0xFF2E8B57)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Icon(
                      Icons.delete_sweep_rounded,
                      color: Color(0xFF10241B),
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Street Bin',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'A neat green bin with a recycling symbol.',
                          style: TextStyle(
                            color: Color(0xFFB7CBBE),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Pill(
                    icon: Icons.payments_rounded,
                    label: '₱${gs.player.money}',
                    tint: const Color(0xFF9BE38E),
                  ),
                  _Pill(
                    icon: Icons.bolt_rounded,
                    label: '${gs.player.energy} energy',
                    tint: const Color(0xFFFFD36E),
                  ),
                  _Pill(
                    icon: Icons.favorite_rounded,
                    label: '${gs.player.happiness} mood',
                    tint: const Color(0xFFFF9EC4),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _fillMeter(fill, isFull),
              if (_notice != null) ...[
                const SizedBox(height: 10),
                _noticeBox(),
              ],
              const SizedBox(height: 12),
              _sectionTitle('IN YOUR BAG'),
              const SizedBox(height: 6),
              if (held == 0)
                const Text(
                  'No garbage yet. Pick up litter near the bin.',
                  style: TextStyle(
                    color: Color(0xFF9DB3A5),
                    fontSize: 11,
                    height: 1.3,
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in _trashInfo.entries)
                      if (gs.itemCount(entry.key) > 0)
                        _TrashChip(
                          emoji: entry.value.emoji,
                          label:
                              '${entry.value.name} ×${gs.itemCount(entry.key)}'
                              '${entry.value.refund > 0 ? ' · ₱${entry.value.refund}' : ''}',
                        ),
                  ],
                ),
              const SizedBox(height: 12),
              _sectionTitle('THINGS TO DO'),
              const SizedBox(height: 7),
              _actionButton(
                icon: Icons.cleaning_services_rounded,
                label: 'Pick up litter nearby',
                detail:
                    'Spend 10 min and a little energy to clean the pavement '
                    '($picked/$maxLitterPerDay today).',
                enabled: picked < maxLitterPerDay,
                onTap: _pickLitter,
                color: const Color(0xFF6FCF97),
              ),
              const SizedBox(height: 7),
              _actionButton(
                icon: Icons.delete_forever_rounded,
                label: held > 0
                    ? 'Throw garbage in the bin ($held)'
                    : 'Throw garbage in the bin',
                detail: isFull
                    ? 'The bin is full until the morning truck comes.'
                    : held > 0
                    ? 'Empty your bag into the bin. '
                          '${refund > 0 ? 'Recyclables pay ₱$refund. ' : ''}'
                          'Mood +2, Charm +1.'
                    : 'Collect garbage first by picking up litter.',
                enabled: held > 0 && !isFull,
                onTap: _throwGarbage,
                color: const Color(0xFF4A86E8),
              ),
              const SizedBox(height: 9),
              Text(
                'Garbage is kept in your bag across the town. Recyclables '
                '(bottles and cans) earn a small cash refund when thrown in.',
                style: const TextStyle(
                  color: Color(0xFF93A89B),
                  fontSize: 9,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fillMeter(int fill, bool isFull) {
    final ratio = fill / capacity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.inventory_2_rounded,
              size: 13,
              color: Color(0xFFB8E6CF),
            ),
            const SizedBox(width: 5),
            const Text(
              'BIN FILL LEVEL',
              style: TextStyle(
                color: Color(0xFFB8E6CF),
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
            const Spacer(),
            Text(
              '$fill / $capacity${isFull ? ' · FULL' : ''}',
              style: TextStyle(
                color: isFull
                    ? const Color(0xFFFF9A8A)
                    : const Color(0xFFEAF4EE),
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 9,
            backgroundColor: Colors.white10,
            valueColor: AlwaysStoppedAnimation(
              isFull ? const Color(0xFFFF8A8A) : const Color(0xFF6FCF97),
            ),
          ),
        ),
      ],
    );
  }

  Widget _noticeBox() {
    final good = _noticeOk;
    final color = good ? const Color(0xFF6FCF97) : const Color(0xFFFF8A8A);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(75)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            good ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: color,
            size: 16,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              _notice!,
              style: TextStyle(color: color, fontSize: 11, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFFB8E6CF),
        fontSize: 9.5,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.4,
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required String detail,
    required bool enabled,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: Colors.white.withAlpha(9),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 9, 9, 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white.withAlpha(20)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withAlpha(enabled ? 36 : 18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: Color(0xFFEAF4EE),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        detail,
                        style: const TextStyle(
                          color: Color(0xFFB7CBBE),
                          fontSize: 10,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.tint});

  final IconData icon;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(120),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: tint, size: 13),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFEAF4EE),
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrashChip extends StatelessWidget {
  const _TrashChip({required this.emoji, required this.label});

  final String emoji;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withAlpha(24)),
      ),
      child: Text(
        '$emoji $label',
        style: const TextStyle(
          color: Color(0xFFEAF4EE),
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BinScenePainter extends CustomPainter {
  _BinScenePainter({
    required this.t,
    required this.period,
    required this.binColor,
    required this.fill,
    required this.capacity,
    required this.throwProgress,
    required this.thrownNow,
  });

  final double t;
  final DayPeriod period;
  final Color binColor;
  final int fill;
  final int capacity;
  final double throwProgress;
  final int thrownNow;

  bool get _night => period == DayPeriod.night;
  bool get _evening => period == DayPeriod.evening;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bg = Offset.zero & size;
    canvas.drawRect(
      bg,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _night
              ? const [Color(0xFF0B1224), Color(0xFF17233A), Color(0xFF0E1312)]
              : _evening
              ? const [Color(0xFF3B2A4A), Color(0xFFB4566B), Color(0xFF4A3A2A)]
              : const [Color(0xFF7FCDE8), Color(0xFFBFE6F2), Color(0xFF8DB56F)],
          stops: const [0, 0.5, 0.56],
        ).createShader(bg),
    );

    // Soft sun or moon glow.
    final sun = Offset(w * 0.78, h * 0.18);
    final sunColor = _night
        ? const Color(0xFFE6ECFF)
        : _evening
        ? const Color(0xFFFFB347)
        : const Color(0xFFFFF2B8);
    canvas.drawCircle(
      sun,
      70,
      Paint()
        ..shader = RadialGradient(
          colors: [sunColor.withAlpha(70), Colors.transparent],
        ).createShader(Rect.fromCircle(center: sun, radius: 70)),
    );
    canvas.drawCircle(sun, _night ? 18 : 24, Paint()..color = sunColor);

    // Far buildings.
    final skyline = Paint()
      ..color = _night
          ? const Color(0xFF16223A)
          : _evening
          ? const Color(0xFF5A3A4E)
          : const Color(0xFF8FB0BF).withAlpha(180);
    for (var i = 0; i < 9; i++) {
      final bw = w * (0.07 + (i % 3) * 0.02);
      final bh = h * (0.12 + (i % 4) * 0.05);
      canvas.drawRect(
        Rect.fromLTWH(w * 0.04 + i * w * 0.11, h * 0.5 - bh, bw, bh),
        skyline,
      );
    }

    // Grass verge, sidewalk and road.
    final grassTop = h * 0.52;
    canvas.drawRect(
      Rect.fromLTWH(0, grassTop, w, h * 0.12),
      Paint()
        ..color = _night ? const Color(0xFF1B3324) : const Color(0xFF6F9A58),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.64, w, h * 0.11),
      Paint()
        ..color = _night ? const Color(0xFF242A38) : const Color(0xFFC9C4B8),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.75, w, h * 0.25),
      Paint()
        ..color = _night ? const Color(0xFF10131C) : const Color(0xFF4A4A4A),
    );
    // Lane dashes.
    final dash = Paint()..color = Colors.white.withAlpha(_night ? 40 : 120);
    for (var x = 20.0; x < w; x += 120) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, h * 0.86, 64, 7),
          const Radius.circular(3),
        ),
        dash,
      );
    }
    // A tree on the left of the verge.
    final treeBase = Offset(w * 0.1, h * 0.64);
    canvas.drawRect(
      Rect.fromLTWH(treeBase.dx - 7, treeBase.dy - h * 0.2, 14, h * 0.2),
      Paint()..color = const Color(0xFF6B4423),
    );
    final leaf = Paint()
      ..color = _night ? const Color(0xFF1F3A2A) : const Color(0xFF4E7D51);
    canvas.drawCircle(
      Offset(treeBase.dx, treeBase.dy - h * 0.24),
      h * 0.09,
      leaf,
    );
    canvas.drawCircle(
      Offset(treeBase.dx - h * 0.05, treeBase.dy - h * 0.21),
      h * 0.06,
      leaf,
    );

    // Hero bin.
    final wide = w >= 760;
    final scale = wide
        ? (h / 640).clamp(0.85, 1.35).toDouble()
        : (w / 520).clamp(0.7, 1.1).toDouble();
    final base = wide ? Offset(w * 0.3, h * 0.8) : Offset(w * 0.5, h * 0.36);
    _drawBin(canvas, base, scale);
  }

  void _drawBin(Canvas canvas, Offset base, double s) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.scale(s);

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 4), width: 250, height: 56),
      Paint()..color = Colors.black.withAlpha(70),
    );

    const bodyW = 190.0;
    const bodyH = 250.0;
    const left = -bodyW / 2;
    const top = -bodyH - 24;

    // Wheels.
    for (final wx in const [-72.0, 72.0]) {
      canvas.drawCircle(
        Offset(wx, -14),
        21,
        Paint()..color = const Color(0xFF1F1A17),
      );
      canvas.drawCircle(
        Offset(wx, -14),
        8,
        Paint()..color = const Color(0xFF7A7A7A),
      );
    }
    // Body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(left, top, bodyW, bodyH),
        const Radius.circular(24),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color.lerp(binColor, Colors.white, 0.2)!,
            binColor,
            Color.lerp(binColor, Colors.black, 0.3)!,
          ],
        ).createShader(const Rect.fromLTWH(left, top, bodyW, bodyH)),
    );
    // Vertical ribs.
    final rib = Paint()
      ..color = Colors.black.withAlpha(30)
      ..strokeWidth = 6;
    for (final f in const [0.28, 0.5, 0.72]) {
      canvas.drawLine(
        Offset(left + bodyW * f, top + 34),
        Offset(left + bodyW * f, top + bodyH - 34),
        rib,
      );
    }
    // Highlight stripe.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(left + 18, top + 22, 14, bodyH - 44),
        const Radius.circular(7),
      ),
      Paint()..color = Colors.white.withAlpha(34),
    );

    // Recycling mark on the front.
    final mark = Paint()
      ..color = Colors.white.withAlpha(220)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final markCenter = const Offset(0, -112);
    canvas.drawArc(
      Rect.fromCenter(center: markCenter, width: 78, height: 78),
      -0.5,
      2.2,
      false,
      mark,
    );
    canvas.drawArc(
      Rect.fromCenter(center: markCenter, width: 78, height: 78),
      2.2,
      2.2,
      false,
      mark,
    );
    final tip = markCenter + const Offset(30, -28);
    final head = Path()
      ..moveTo(tip.dx - 22, tip.dy - 4)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - 4, tip.dy + 22);
    canvas.drawPath(head, mark);

    // Garbage peeking over the top when the bin is mostly full.
    final ratio = (fill / capacity).clamp(0.0, 1.0);
    if (ratio > 0.55) {
      final peek = ((ratio - 0.55) / 0.45);
      final pile = Paint()..color = const Color(0xFF3A3A3A);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, top - 10 - 20 * peek),
          width: 130 * peek + 60,
          height: 42 * peek + 16,
        ),
        pile,
      );
      canvas.drawCircle(
        Offset(-22, top - 16 - 28 * peek),
        16 * peek + 8,
        Paint()..color = const Color(0xFFD4CEC0),
      );
      canvas.drawCircle(
        Offset(26, top - 12 - 20 * peek),
        13 * peek + 7,
        Paint()..color = const Color(0xFF6FA8DC),
      );
    }

    // Lid: hinged at the back, flips open during a throw.
    final open = throwProgress > 0
        ? math.sin(throwProgress * math.pi).clamp(0.0, 1.0) * 0.85
        : 0.0;
    canvas.save();
    canvas.translate(left - 10, top - 6);
    canvas.rotate(-open);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, -16, bodyW + 20, 26),
        const Radius.circular(12),
      ),
      Paint()..color = Color.lerp(binColor, Colors.black, 0.32)!,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset((bodyW + 20) / 2, -19),
          width: 64,
          height: 12,
        ),
        const Radius.circular(6),
      ),
      Paint()..color = Color.lerp(binColor, Colors.black, 0.5)!,
    );
    canvas.restore();

    // Garbage flying in during a throw.
    if (throwProgress > 0) {
      final count = thrownNow.clamp(1, 5);
      for (var i = 0; i < count; i++) {
        final p = ((throwProgress - i * 0.07) / 0.75).clamp(0.0, 1.0);
        if (p <= 0) continue;
        final startX = -230.0 - i * 10;
        final startY = -170.0 - i * 8;
        final endX = -25.0 + i * 16;
        final endY = top - 8;
        final x = startX + (endX - startX) * p;
        final y = startY + (endY - startY) * p - math.sin(p * math.pi) * 90;
        final spin = p * 5 + i;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(spin);
        final colors = const [
          Color(0xFFD4CEC0),
          Color(0xFF6FA8DC),
          Color(0xFFE06666),
          Color(0xFF93C47D),
          Color(0xFFB4A7D6),
        ];
        if (i.isEven) {
          canvas.drawCircle(
            Offset.zero,
            13.0 - i,
            Paint()..color = colors[i % colors.length],
          );
        } else {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: 20.0 - i,
                height: 12.0,
              ),
              const Radius.circular(4),
            ),
            Paint()..color = colors[i % colors.length],
          );
        }
        canvas.restore();
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BinScenePainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.period != period ||
      oldDelegate.fill != fill ||
      oldDelegate.binColor != binColor ||
      oldDelegate.throwProgress != throwProgress ||
      oldDelegate.thrownNow != thrownNow;
}
