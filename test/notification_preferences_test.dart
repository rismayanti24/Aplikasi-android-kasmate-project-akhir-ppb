import 'package:flutter_test/flutter_test.dart';
import 'package:ppb1/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    notificationService.aktifNotifier.value = true;
    notificationService.ingatkanHariSebelumNotifier.value = 1;
  });

  group('NotificationService preferences persistence', () {
    test(
        'muatPreferensi memakai default (aktif=true, H-1) saat belum tersimpan',
        () async {
      SharedPreferences.setMockInitialValues({});

      await notificationService.muatPreferensi();

      expect(notificationService.aktifNotifier.value, isTrue);
      expect(notificationService.ingatkanHariSebelumNotifier.value, 1);
    });

    test('muatPreferensi memuat nilai yang sudah tersimpan', () async {
      SharedPreferences.setMockInitialValues({
        'pengingat_tagihan_aktif': false,
        'pengingat_hari_sebelum': 2,
      });

      await notificationService.muatPreferensi();

      expect(notificationService.aktifNotifier.value, isFalse);
      expect(notificationService.ingatkanHariSebelumNotifier.value, 2);
    });

    test('setAktif dan setIngatkanHariSebelum menyimpan ke SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues({});

      await notificationService.setAktif(false);
      await notificationService.setIngatkanHariSebelum(2);

      expect(notificationService.aktifNotifier.value, isFalse);
      expect(notificationService.ingatkanHariSebelumNotifier.value, 2);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('pengingat_tagihan_aktif'), isFalse);
      expect(prefs.getInt('pengingat_hari_sebelum'), 2);
    });
  });
}
