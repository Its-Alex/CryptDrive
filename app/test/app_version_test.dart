import 'package:cryptdrive/src/ui/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

PackageInfo _info(String version, String buildNumber) =>
    PackageInfo(appName: 'CryptDrive', packageName: 'cryptdrive', version: version, buildNumber: buildNumber);

void main() {
  test('the version reads with its build number, which the web build may lack', () {
    expect(describeAppVersion(_info('0.2.8', '12')), '0.2.8 (build 12)');
    expect(describeAppVersion(_info('0.2.8', '')), '0.2.8');
  });

  test('the version comes from the platform at runtime', () async {
    PackageInfo.setMockInitialValues(
      appName: 'CryptDrive',
      packageName: 'cryptdrive',
      version: '9.9.9',
      buildNumber: '99',
      buildSignature: '',
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(appVersionProvider, (_, _) {});
    addTearDown(subscription.close);
    expect(await container.read(appVersionProvider.future), '9.9.9 (build 99)');
  });
}
