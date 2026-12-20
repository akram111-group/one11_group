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
      mobile = _text(data['mobile']),
      areaCode = _text(data['areaCode']).replaceFirst(RegExp(r'^\+'), ''),
      birthDate = _date(data['dob']),
      avatar =
          profileImageUrl(data['profileImage'], base) ??
          profileImageUrl(data['image'], base),
      linkedToUaePass =
          data['userUaePass'] is Map && (data['userUaePass'] as Map).isNotEmpty,
      pinStatus = !data.containsKey('pin')
          ? null
          : data['pin'] == null
          ? SafetyBoxPinStatus.notSet
          : SafetyBoxPinStatus.configured {
    if (data['id'] is! num || (data['id'] as num) <= 0 || email.isEmpty) {
      throw const FormatException('Invalid profile identity');
    }
  }
  final String firstName, lastName, email, mobile, areaCode;
  final DateTime? birthDate;
  final Uri? avatar;
  final bool linkedToUaePass;
  final SafetyBoxPinStatus? pinStatus;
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
    name: [firstName, lastName].where((part) => part.isNotEmpty).join(' '),
    email: email,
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
