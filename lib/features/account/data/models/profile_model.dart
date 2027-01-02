import '../../../../core/utils/files/profile_image_url.dart';
import '../../domain/entities/account_overview.dart';
import '../../domain/entities/personal_details.dart';
import '../../../auth/domain/entities/dialing_country.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';

/// Select only display/edit fields; never retain raw PIN hashes or OTP tokens.
class ProfileModel {
  ProfileModel(Map<String, dynamic> data, Uri base)
    : firstName = _text(data['name']),
      lastName = _text(data['lastName']),
      email = _text(data['email']),
      mobile = _phoneText(data['mobile']),
      areaCode = _phoneText(data['areaCode']).replaceFirst(RegExp(r'^\+'), ''),
      birthDate = _date(data['dob']),
      avatar =
          profileImageUrl(data['profileImage'], base) ??
          profileImageUrl(data['image'], base),
      linkedToUaePass =
          data['userUaePass'] is Map && (data['userUaePass'] as Map).isNotEmpty,
      roles = _roles(data['roles']),
      pinStatus = !data.containsKey('pin')
          ? null
          : data['pin'] == null
          ? SafetyBoxPinStatus.notSet
          : SafetyBoxPinStatus.configured {
    if (data['id'] is! int || (data['id'] as int) <= 0 || email.isEmpty) {
      throw const FormatException('Invalid profile identity');
    }
    userId = data['id'] as int;
  }
  final String firstName, lastName, email, mobile, areaCode;
  late final int userId;
  final DateTime? birthDate;
  final Uri? avatar;
  final bool linkedToUaePass;
  final Set<String> roles;
  static Set<String> _roles(Object? value) {
    if (value == null) return const {};
    if (value is! List) throw const FormatException('Invalid profile roles');
    final names = <String>{};
    for (final row in value) {
      if (row is! Map ||
          row['name'] is! String ||
          (row['name'] as String).trim().isEmpty) {
        throw const FormatException('Invalid profile role');
      }
      names.add((row['name'] as String).trim());
    }
    return Set.unmodifiable(names);
  }

  final SafetyBoxPinStatus? pinStatus;
  static String _phoneText(Object? value) =>
      value is int && value >= 0 ? value.toString() : _text(value).trim();

  // A read-only contact number does not depend on the PIN/profile editor's
  // limited country picker. Preserve national numbers without a calling code.
  String get _contactNumber {
    if (!RegExp(r'^\+?[0-9 ()-]+$').hasMatch(mobile)) return '';
    final digits = mobile.replaceAll(RegExp(r'[^0-9]'), '');
    final code = areaCode.replaceFirst(RegExp(r'^00'), '');
    final String number;
    if (mobile.startsWith('+')) {
      number = '+$digits';
    } else if (digits.startsWith('00')) {
      number = '+${digits.substring(2)}';
    } else if (!RegExp(r'^[1-9][0-9]{0,2}$').hasMatch(code)) {
      number = digits;
    } else if (digits.startsWith(code) && digits.length > 10) {
      number = '+$digits';
    } else {
      final national = code == '39'
          ? digits
          : digits.replaceFirst(RegExp(r'^0'), '');
      number = '+$code$national';
    }
    return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(number) ? number : '';
  }

  static String _text(Object? value) => value == null
      ? ''
      : value is String
      ? value
      : throw const FormatException('Invalid profile field');
  static DateTime? _date(Object? value) {
    if (value == null || value == '') return null;
    if (value is! String) throw const FormatException('Invalid birthday');
    final result = DateTime.tryParse(value);
    if (result == null ||
        !value.startsWith(
          '${result.year.toString().padLeft(4, '0')}-${result.month.toString().padLeft(2, '0')}-${result.day.toString().padLeft(2, '0')}',
        )) {
      throw const FormatException('Invalid birthday');
    }
    return DateTime(result.year, result.month, result.day);
  }

  AccountOverview get overview => AccountOverview(
    userId: userId,
    roles: roles,
    name: [firstName, lastName].where((part) => part.isNotEmpty).join(' '),
    firstName: firstName.trim(),
    lastName: lastName.trim(),
    areaCode: areaCode.trim(),
    nationalNumber: mobile.trim(),
    email: email,
    mobile: _contactNumber,
    avatar: avatar,
    verifiedWithUaePass: linkedToUaePass,
    pinStatus: pinStatus,
  );
  PersonalDetails get details {
    final countries = DialingCountry.values.where(
      (country) => country.callingCode == '+$areaCode',
    );
    if (countries.isEmpty) {
      throw const FormatException('Unsupported profile calling code');
    }
    return PersonalDetails(
      firstName: firstName,
      lastName: lastName,
      dateOfBirth: birthDate,
      email: email,
      country: countries.first,
      nationalNumber: mobile,
      avatar: avatar,
    );
  }
}
