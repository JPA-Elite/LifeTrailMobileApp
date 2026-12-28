import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flame/components.dart';

import '../world/road_route.dart';
import '../world/vehicle.dart';

/// Which step of a public-transport trip the player is in.
enum RidePhase {
  /// Free to walk around and hail a vehicle.
  idle,

  /// Raising a hand and watching for an approaching passenger vehicle.
  hailing,

  /// A bus or van answered the signal: it brakes to the kerb and opens its
  /// door while the player walks to the kerb and climbs in.
  boarding,

  /// Seated inside the vehicle while choosing a destination and paying.
  /// The vehicle waits at the stop in both views.
  booking,

  /// Paid; seated inside while the vehicle drives to the destination.
  riding,

  /// Arrived; the door opens and the player steps out.
  exiting,
}

/// Distance-based bus/van fare rules. All values are configurable here.
class TransportFare {
  /// Smallest possible fare, matching the town's jeepney/bus minimum.
  static const int minimum = 15;

  /// Distance covered by the minimum fare (world units).
  static const double includedDistance = 300;

  /// Every started block beyond [includedDistance] adds [blockFare].
  static const double blockDistance = 150;
  static const int blockFare = 5;

  /// Average road speed used for the estimated travel time.
  static const double averageSpeed = 90;

  /// Fare for a trip of [distance] world units.
  static int fareFor(double distance) {
    final d = math.max(0.0, distance);
    if (d <= includedDistance) return minimum;
    final extraBlocks = ((d - includedDistance) / blockDistance).ceil();
    return minimum + extraBlocks * blockFare;
  }

  /// Estimated travel time in seconds for [distance].
  static int durationSecondsFor(double distance) {
    final d = math.max(0.0, distance);
    return math.max(5, (d / averageSpeed).ceil());
  }

  /// Distance shown to the player in kilometres (world units / 1000).
  static double kilometresFor(double distance) => distance / 1000;
}

/// One stop the player can ride to anywhere in the town.
class RideDestination {
  final String id;
  final String name;

  /// Axis coordinate (x on a highway, y on a cross street) where the vehicle
  /// halts on the final road leg. On a same-road trip it can sit one loop
  /// past the world edge; the vehicle's wrap logic brings it back around.
  final double stopAlong;

  /// Kerb / roadside point where the player steps out.
  final Vector2 exitPoint;

  /// Road distance from the pickup stop along the calculated route.
  final double distance;

  /// False when no road stop/route connects this place to the pickup. The
  /// destination still appears in the sheet so valid places are never
  /// silently dropped, but it cannot be booked.
  final bool reachable;

  /// Short explanation shown when [reachable] is false.
  final String? unavailableReason;

  /// Multi-road route to drive to this stop. Null for a direct trip along
  /// the vehicle's current lane (legacy scalar stop handling).
  final VehicleRoute? route;

  const RideDestination({
    required this.id,
    required this.name,
    required this.stopAlong,
    required this.exitPoint,
    required this.distance,
    this.reachable = true,
    this.unavailableReason,
    this.route,
  });
}

/// The offer shown right after a hailing vehicle stops: pickup point plus
/// every drop-off stop ahead on its route.
class RideOffer {
  final String vehicleName;
  final String pickupName;
  final Vector2 pickupPoint;
  final List<RideDestination> destinations;

  const RideOffer({
    required this.vehicleName,
    required this.pickupName,
    required this.pickupPoint,
    required this.destinations,
  });
}

/// A computed fare for one destination, shown before the player confirms.
class RideQuote {
  final RideDestination destination;
  final String pickupName;
  final double distance;
  final int durationSeconds;
  final int fare;
  final int balance;

  const RideQuote({
    required this.destination,
    required this.pickupName,
    required this.distance,
    required this.durationSeconds,
    required this.fare,
    required this.balance,
  });

  int get remaining => balance - fare;
  bool get canAfford => balance >= fare;
  int get shortfall => math.max(0, fare - balance);
}

/// Result of trying to pay and board.
class RidePaymentResult {
  final bool ok;
  final String message;
  final int fare;
  final int remaining;

  const RidePaymentResult({
    required this.ok,
    required this.message,
    this.fare = 0,
    this.remaining = 0,
  });
}

/// Computes the fare quote for [dest] given the player's wallet [balance].
RideQuote quoteRide(RideOffer offer, RideDestination dest, int balance) {
  final fare = TransportFare.fareFor(dest.distance);
  return RideQuote(
    destination: dest,
    pickupName: offer.pickupName,
    distance: dest.distance,
    durationSeconds: TransportFare.durationSecondsFor(dest.distance),
    fare: fare,
    balance: balance,
  );
}

/// Human name for an eligible passenger vehicle.
String passengerVehicleName(VehicleKind kind) =>
    passengerSpecFor(kind)?.name ?? 'Vehicle';

/// Route guide drawn on the minimap and full map while riding a vehicle.
/// [points] is the world-space road path from pickup to drop-off.
class RideMapGuide {
  final List<Vector2> points;
  final String destinationName;

  const RideMapGuide({required this.points, this.destinationName = ''});

  bool get isEmpty => points.length < 2;
}

/// Small snapshot the first-person renderer needs to draw the seated
/// passenger view while the player rides a vehicle.
class RideViewData {
  final VehicleKind kind;
  final Color color;
  final bool crossStreet;
  final double along;
  final double laneCoord;
  final int dir;
  final double speed;
  final double doorOpen;
  final String destinationName;
  final String vehicleName;

  /// World point of the seated passenger's eyes inside the cabin.
  final Vector2 cameraPoint;

  /// Direction of travel in first-person yaw (0 = north, +pi/2 = east).
  final double headingYaw;

  /// True while the passenger is seated inside and choosing a destination
  /// (the vehicle is waiting, not driving yet).
  final bool booking;

  /// Height of the passenger's eyes above the road surface.
  final double eyeHeight;

  /// The vehicle being ridden. The town renderer skips its outside model so
  /// the camera inside it never draws the vehicle body around the view.
  final VehicleComponent? vehicle;

  const RideViewData({
    required this.kind,
    required this.color,
    required this.crossStreet,
    required this.along,
    required this.laneCoord,
    required this.dir,
    required this.speed,
    required this.doorOpen,
    required this.destinationName,
    required this.vehicleName,
    required this.cameraPoint,
    required this.headingYaw,
    required this.eyeHeight,
    this.booking = false,
    this.vehicle,
  });
}
