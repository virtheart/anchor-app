import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/device_label.dart';

void main() {
  test('Android 优先使用 ro.product.marketname', () {
    expect(
      androidDeviceLabel(
        manufacturer: 'Xiaomi',
        model: '25019PNF3C',
        marketName: 'Xiaomi 15 Ultra',
      ),
      'Xiaomi 15 Ultra',
    );
  });

  test('市场名不带厂商时补上厂商', () {
    expect(
      androidDeviceLabel(
        manufacturer: 'Samsung',
        model: 'SM-S9180',
        marketName: 'Galaxy S23 Ultra',
      ),
      'Samsung Galaxy S23 Ultra',
    );
  });

  test('市场名缺失时回退到厂商 + 机型代码', () {
    expect(
      androidDeviceLabel(manufacturer: 'Xiaomi', model: '25019PNF3C'),
      'Xiaomi 25019PNF3C',
    );
  });

  test('全部为空时回退到 Android', () {
    expect(androidDeviceLabel(manufacturer: ' ', model: ' '), 'Android');
  });
}