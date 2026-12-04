import 'package:flutter_test/flutter_test.dart';
import 'package:player_mobile/core/cloud_devices.dart';

void main() {
  test('user_devices row → label: name, else model, else platform', () {
    final named = CloudDeviceRow.fromJson({'device_id': 'abc12345', 'name': ' Kitchen ', 'platform': 'android', 'model': 'Pixel 8'});
    expect(named.id, 'abc12345');
    expect(named.label, 'Kitchen');
    expect(CloudDeviceRow.fromJson({'device_id': 'x', 'platform': 'android', 'model': 'Pixel 8'}).label, 'Pixel 8');
    expect(CloudDeviceRow.fromJson({'device_id': 'x', 'platform': 'ios', 'model': ' '}).label, 'ios');
    expect(CloudDeviceRow.fromJson({'device_id': 'x'}).platform, 'other');
  });
}
