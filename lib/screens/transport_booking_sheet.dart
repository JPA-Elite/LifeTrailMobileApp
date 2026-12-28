import 'package:flutter/material.dart';

import '../game/systems/transport_system.dart';

/// Booking sheet shown after a passenger vehicle stops for the player. Shows
/// the pickup place, destination picker, distance, time, fare, wallet balance
/// and the remaining balance, then validates and pays the fare once.
class RideBookingDialog extends StatefulWidget {
  final RideOffer offer;
  final int walletBalance;
  final RidePaymentResult Function(String destinationId) onConfirm;
  final VoidCallback onCancel;
  final ValueChanged<RidePaymentResult>? onPaid;

  const RideBookingDialog({
    super.key,
    required this.offer,
    required this.walletBalance,
    required this.onConfirm,
    required this.onCancel,
    this.onPaid,
  });

  @override
  State<RideBookingDialog> createState() => _RideBookingDialogState();
}

class _RideBookingDialogState extends State<RideBookingDialog> {
  int _selected = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Start on the first bookable place if any are listed as unavailable.
    final first = widget.offer.destinations.indexWhere((d) => d.reachable);
    if (first >= 0) _selected = first;
  }

  RideDestination get _dest => widget.offer.destinations[_selected];

  RideQuote get _quote => quoteRide(widget.offer, _dest, widget.walletBalance);

  void _cancel() {
    widget.onCancel();
    Navigator.of(context).pop();
  }

  void _confirm() {
    if (!_dest.reachable) {
      setState(() {
        _error =
            '${_dest.name} is not reachable right now. '
                    '${_dest.unavailableReason ?? ''}'
                .trim();
      });
      return;
    }
    final result = widget.onConfirm(_dest.id);
    if (!result.ok) {
      setState(() => _error = result.message);
      return;
    }
    widget.onPaid?.call(result);
    Navigator.of(context).pop();
  }

  String _distanceLabel(double units) {
    final km = TransportFare.kilometresFor(units);
    if (km < 1) return '${(units).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  String _timeLabel(int seconds) {
    final mins = (seconds / 60).ceil();
    return mins <= 1 ? 'about 1 min' : 'about $mins min';
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    final available = _dest.reachable;
    final canAfford = available && quote.canAfford;
    return Dialog(
      backgroundColor: const Color(0xFFFDF8EE),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE08A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.directions_bus_filled,
                      color: Color(0xFF4A3600),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ride with the ${widget.offer.vehicleName}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2B211B),
                          ),
                        ),
                        Text(
                          'You are inside. Pickup: ${widget.offer.pickupName}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B5B4C),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Destination',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B5B4C),
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                initialValue: _selected,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  for (var i = 0; i < widget.offer.destinations.length; i++)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Text(
                        widget.offer.destinations[i].reachable
                            ? '${widget.offer.destinations[i].name}  '
                                  '(₱${TransportFare.fareFor(widget.offer.destinations[i].distance)})'
                            : '${widget.offer.destinations[i].name}  (Unavailable)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selected = value;
                    _error = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              _InfoCard(
                rows: [
                  ('Pickup', widget.offer.pickupName),
                  ('Destination', _dest.name),
                  ('Estimated distance', _distanceLabel(quote.distance)),
                  ('Estimated time', _timeLabel(quote.durationSeconds)),
                ],
              ),
              const SizedBox(height: 10),
              _InfoCard(
                highlight: true,
                rows: [
                  ('Fare', available ? '₱${quote.fare}' : '—'),
                  ('Wallet balance', '₱${widget.walletBalance}'),
                  (
                    'Balance after payment',
                    available
                        ? '₱${quote.remaining < 0 ? 0 : quote.remaining}'
                        : '—',
                  ),
                ],
              ),
              if (!available) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E0),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE06666)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB3261E),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_dest.name} is currently unavailable. '
                          '${_dest.unavailableReason ?? 'No road connection.'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF7A1F18),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (available && !canAfford) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E0),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE06666)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB3261E),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You need ₱${quote.shortfall} more for this trip. '
                          'Choose a shorter destination or earn more money first.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF7A1F18),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB3261E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancel,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: canAfford ? _confirm : null,
                      icon: const Icon(Icons.payments, size: 18),
                      label: Text(
                        available ? 'Pay ₱${quote.fare} & Ride' : 'Unavailable',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<(String, String)> rows;
  final bool highlight;

  const _InfoCard({required this.rows, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFF1CC) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ? const Color(0xFFE5C15C) : const Color(0xFFE3D9C6),
        ),
      ),
      child: Column(
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      row.$1,
                      style: TextStyle(
                        fontSize: 12,
                        color: const Color(0xFF6B5B4C),
                        fontWeight: highlight
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    row.$2,
                    style: TextStyle(
                      fontSize: highlight ? 14 : 12,
                      color: const Color(0xFF2B211B),
                      fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
