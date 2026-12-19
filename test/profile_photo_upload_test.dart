import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';

void main() {
  final png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
  final jpeg = Uint8List.fromList([255, 216, 255]);
  test('photo format must agree with its bytes', () {
    expect(ProfilePhotoUpload(name: 'photo.PNG', bytes: png).bytes, png);
    expect(ProfilePhotoUpload(name: 'photo.jpeg', bytes: jpeg).bytes, jpeg);
    for (final name in ['photo.svg', 'photo.jpg', 'photo']) {
      expect(
        () => ProfilePhotoUpload(name: name, bytes: png),
        throwsA(
          isA<ProfilePhotoException>().having(
            (e) => e.reason,
            'reason',
            ProfilePhotoError.format,
          ),
        ),
      );
    }
    expect(
      () => ProfilePhotoUpload(name: 'photo.png', bytes: Uint8List(0)),
      throwsA(isA<ProfilePhotoException>()),
    );
  });
  test('5 MB is accepted and larger photos are rejected', () {
    final bytes = Uint8List(ProfilePhotoUpload.maxBytes)..setAll(0, png);
    expect(
      ProfilePhotoUpload(name: 'photo.png', bytes: bytes).bytes.length,
      ProfilePhotoUpload.maxBytes,
    );
    expect(
      () => ProfilePhotoUpload(
        name: 'photo.png',
        bytes: Uint8List(ProfilePhotoUpload.maxBytes + 1),
      ),
      throwsA(
        isA<ProfilePhotoException>().having(
          (e) => e.reason,
          'reason',
          ProfilePhotoError.tooLarge,
        ),
      ),
    );
  });
}
