import 'package:injectable/injectable.dart';
import 'package:package_info_plus/package_info_plus.dart';

@lazySingleton
class AppInfo {
  Future<PackageInfo>? _info;
  Future<PackageInfo> get info => _info ??= PackageInfo.fromPlatform();
}
