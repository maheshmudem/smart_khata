import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/core/crypto/digest_sha256.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/qr/qr_matrix.dart';
import 'package:smart_khata/core/qr/upi_uri.dart';

void main() {
  group('DigestSha256 (FIPS 180-4 vectors)', () {
    test('matches empty string digest', () {
      expect(
        DigestSha256.hexOfUtf8(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
    });

    test('matches "abc" digest', () {
      expect(
        DigestSha256.hexOfUtf8('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('matches two-block 448-bit NIST test message', () {
      expect(
        DigestSha256.hexOfUtf8(
          'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
        ),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });
  });

  group('UpiUriBuilder', () {
    test('validates optional and required VPA handles', () {
      expect(UpiUriBuilder.isValidOptionalVpa(null), isTrue);
      expect(UpiUriBuilder.isValidOptionalVpa('   '), isTrue);
      expect(UpiUriBuilder.isValidOptionalVpa('srilakshmikiran@upi'), isTrue);
      expect(UpiUriBuilder.isValidOptionalVpa('shop.9876@okhdfcbank'), isTrue);
      expect(UpiUriBuilder.isValidOptionalVpa('not-a-vpa'), isFalse);
      expect(UpiUriBuilder.isValidVpa(''), isFalse);
      expect(UpiUriBuilder.isValidVpa('owner@ybl'), isTrue);
    });

    test('formats integer paise without floating-point rounding', () {
      expect(UpiUriBuilder.formatAmountForUpi(Money.fromPaise(50000)), '500');
      expect(
        UpiUriBuilder.formatAmountForUpi(Money.fromPaise(243050)),
        '2430.50',
      );
      expect(
        UpiUriBuilder.formatAmountForUpi(Money.fromPaise(1005)),
        '10.05',
      );
      expect(UpiUriBuilder.formatAmountForUpi(Money.fromPaise(9)), '0.09');
    });

    test('builds complete NPCI UPI deep link with amount and voucher ref', () {
      final uri = UpiUriBuilder.build(
        vpa: '  SriLakshmiKiran@UPI ',
        payeeName: 'Sri Lakshmi Kirana',
        amount: Money.fromPaise(243050),
        transactionRef: 'SK-261219-7BFB',
        note: 'Bill payment',
      );
      expect(uri, isNotNull);
      expect(uri, startsWith('upi://pay?'));
      expect(uri, contains('pa=srilakshmikiran%40upi'));
      expect(uri, contains('pn=Sri+Lakshmi+Kirana'));
      expect(uri, contains('cu=INR'));
      expect(uri, contains('am=2430.50'));
      expect(uri, contains('tr=SK-261219-7BFB'));
      expect(uri, contains('tn=Bill+payment'));
    });

    test('omits am for open-amount counter standee QR and rejects bad VPA', () {
      final open = UpiUriBuilder.build(
        vpa: 'shop@ybl',
        payeeName: 'My Shop',
      );
      expect(open, isNotNull);
      expect(open, isNot(contains('am=')));
      expect(
        UpiUriBuilder.build(vpa: 'bad_vpa', payeeName: 'My Shop'),
        isNull,
      );
    });

    test(
      'caps long Telugu shop & customer names cleanly inside QR capacity',
      () {
        final uri = UpiUriBuilder.build(
          vpa: 'srilakshmikiran@okhdfcbank',
          payeeName: 'శ్రీ లక్ష్మి కిరాణా మరియు జనరల్ స్టోర్స్ హైదరాబాద్',
          amount: Money.fromPaise(185050),
          transactionRef: 'SK-261219-BD7F',
          note: 'మీనా కిరాణా స్టోర్స్ నెలవారీ సరుకులు బిల్లు',
        );
        expect(uri, isNotNull);
        expect(uri!.length, lessThanOrEqualTo(213));
        final matrix = QrMatrix.encode(uri);
        expect(matrix.version, inInclusiveRange(1, 10));
      },
    );
  });

  group('QrMatrix', () {
    test('encodes short, typical UPI, and long Version 10 payloads cleanly', () {
      final v1 = QrMatrix.encode('HELLO');
      expect(v1.version, 1);
      expect(v1.size, 21);

      final upi = UpiUriBuilder.build(
        vpa: 'srilakshmikiran@upi',
        payeeName: 'Sri Lakshmi Kirana',
        amount: Money.fromPaise(243050),
        transactionRef: 'SK-261219-7BFB',
        note: 'Khata due',
      )!;
      final vUpi = QrMatrix.encode(upi);
      expect(vUpi.version, inInclusiveRange(4, 7));
      expect(vUpi.size, vUpi.version * 4 + 17);

      // Verify top-left, top-right, and bottom-left finder centers & dark module.
      for (final (r, c) in [
        (3, 3),
        (3, vUpi.size - 4),
        (vUpi.size - 4, 3),
        (vUpi.size - 8, 8),
      ]) {
        expect(vUpi.isDark(r, c), isTrue);
      }

      // Version 7+ exercises version BCH info strips; Version 10 exercises 16-bit length.
      final v7 = QrMatrix.encode('A' * 115);
      expect(v7.version, 7);
      expect(v7.size, 45);

      final v10 = QrMatrix.encode('B' * 200);
      expect(v10.version, 10);
      expect(v10.size, 57);

      expect(() => QrMatrix.encode('C' * 220), throwsArgumentError);
    });
  });
}
