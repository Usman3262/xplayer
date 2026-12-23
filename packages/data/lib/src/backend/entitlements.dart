// Plan entitlements (`get_my_entitlements`). Parsed leniently: bad fields are
// dropped, never thrown. Guests and a missing reply keep [Entitlements.unrestricted]
// so a plan never hides a feature the admin flags still allow.

import 'json_util.dart';
import '../remote/json_read.dart';

class Entitlements {
  const Entitlements({
    this.planKey = '',
    this.planName = '',
    this.description = '',
    this.priceLabel = '',
    this.status = 'default',
    this.startsAt,
    this.endsAt,
    this.maxDevices,
    this.maxProfiles,
    this.maxPanels,
    this.features = const {},
    this.granted = false,
  });

  /// No plan loaded: every flag stays as the admin config says.
  static const unrestricted = Entitlements();

  final String planKey;
  final String planName;
  final String description;
  final String priceLabel;

  /// default | active | expired | revoked
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? maxDevices;
  final int? maxProfiles;
  final int? maxPanels;

  /// Only keys the plan turns off (`false`). Missing = inherit the flag.
  final Map<String, bool> features;
  final bool granted;

  bool get loaded => planKey.isNotEmpty;

  /// Plan can only hide a feature. Unknown / true → allowed.
  bool allows(String flag) => features[flag] != false;

  static Entitlements? tryParse(Object? json) {
    final j = jsonMap(json);
    final key = jsonStr(j['plan_key']);
    final name = jsonStr(j['plan_name']);
    if (key == null || name == null) return null;
    final features = <String, bool>{};
    jsonMap(j['features']).forEach((k, v) {
      final b = jsonBool(v);
      if (b != null) features[k] = b;
    });
    return Entitlements(
      planKey: key,
      planName: name,
      description: jsonStr(j['description']) ?? '',
      priceLabel: jsonStr(j['price_label']) ?? '',
      status: jsonStr(j['status']) ?? 'default',
      startsAt: jsonDate(j['starts_at']),
      endsAt: jsonDate(j['ends_at']),
      maxDevices: jsonInt(j['max_devices']),
      maxProfiles: jsonInt(j['max_profiles']),
      maxPanels: jsonInt(j['max_panels']),
      features: features,
      granted: jsonBool(j['granted']) ?? false,
    );
  }
}
