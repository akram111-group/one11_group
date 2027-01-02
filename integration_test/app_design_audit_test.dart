import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/injection.dart';
import 'onboarding_review_test.dart' as audit_0;
import 'sign_in_design_test.dart' as audit_1;
import 'create_account_design_test.dart' as audit_2;
import 'uae_pass_sign_up_design_test.dart' as audit_3;
import 'home_design_test.dart' as audit_4;
import 'services_design_test.dart' as audit_5;
import 'account_design_test.dart' as audit_6;
import 'personal_details_design_test.dart' as audit_7;
import 'safety_box_pin_design_test.dart' as audit_8;
import 'safety_box_design_test.dart' as audit_9;
import 'suggestion_design_test.dart' as audit_10;
import 'community_design_test.dart' as audit_11;
import 'support_design_test.dart' as audit_12;
import 'calculator_design_test.dart' as audit_13;
import 'calculator_applicant_design_test.dart' as audit_14;
import 'calculator_household_design_test.dart' as audit_15;
import 'calculator_result_design_test.dart' as audit_16;
import 'visa_design_test.dart' as audit_17;
import 'visa_requirements_design_test.dart' as audit_18;
import 'news_design_test.dart' as audit_19;
import 'news_article_design_test.dart' as audit_20;
import 'applications_design_test.dart' as audit_21;
import 'payments_design_test.dart' as audit_22;
import 'appointments_design_test.dart' as audit_23;
import 'citizenship_design_test.dart' as audit_24;
import 'real_estate_design_test.dart' as audit_25;
import 'sign_in_backend_test.dart' as audit_26;
import 'password_recovery_backend_test.dart' as audit_27;
import 'account_security_backend_test.dart' as audit_28;
import 'support_backend_test.dart' as audit_29;
import 'account_deletion_backend_test.dart' as audit_30;
import 'biometric_backend_test.dart' as audit_31;
import 'home_backend_test.dart' as audit_32;
import 'home_reference_backend_test.dart' as audit_33;

/// Force cached asset layers to repaint in native integration captures.
class AppDesignAuditBinding extends IntegrationTestWidgetsFlutterBinding {
  bool _surfaceConverted = false;

  @override
  Future<void> convertFlutterSurfaceToImage() async {
    if (_surfaceConverted) return;
    await super.convertFlutterSurfaceToImage();
    _surfaceConverted = true;
    addTearDown(() => _surfaceConverted = false);
  }

  @override
  Future<List<int>> takeScreenshot(
    String name, [
    Map<String, Object?>? args,
  ]) async {
    // Functional sweeps can omit PNGs to keep the final driver RPC small.
    // Visual audits retain screenshot capture by default.
    if (!const bool.fromEnvironment(
      'AUDIT_CAPTURE_SCREENSHOTS',
      defaultValue: true,
    )) {
      return const [];
    }
    if (Platform.isAndroid) {
      await convertFlutterSurfaceToImage();
    }
    await reassembleApplication();
    await pump(const Duration(milliseconds: 250));
    return super.takeScreenshot(name, args);
  }
}

void main() {
  AppDesignAuditBinding();
  tearDown(() async {
    await resetInjection();
  });
  if (const bool.fromEnvironment('AUDIT_HOME_REFERENCE_ONLY')) {
    group('Home reference integration', audit_33.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_HOME_BACKEND_ONLY')) {
    group('Home public API', audit_32.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_BIOMETRIC_ONLY')) {
    group('biometric sign-in', audit_31.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_ACCOUNT_DELETION_ONLY')) {
    group('own-account deletion', audit_30.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_TICKETS_ONLY')) {
    group('support UI', audit_12.main);
    group('client ticket API', audit_29.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_SECURITY_UI_ONLY')) {
    group('account security', audit_28.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_SECURITY_ONLY')) {
    group('account security', audit_28.main);
    group('backend sign in', audit_26.main);
    group('recovery', audit_27.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_AUTH_PROFILE_ONLY')) {
    group('sign in', audit_1.main);
    group('create account', audit_2.main);
    group('account', audit_6.main);
    group('personal details', audit_7.main);
    group('safety box pin', audit_8.main);
    group('safety box', audit_9.main);
    group('community', audit_11.main);
    group('visa', audit_17.main);
    group('backend sign in', audit_26.main);
    group('recovery', audit_27.main);
    group('account security', audit_28.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_VISUAL_POLISH_ONLY')) {
    group('sign in', audit_1.main);
    group('services', audit_5.main);
    group('account', audit_6.main);
    group('calculator result', audit_16.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_HOME_ONLY')) {
    group('home', audit_4.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_LOGIN_ONLY')) {
    group('backend sign in', audit_26.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_CALCULATOR_ONLY')) {
    group('calculator', audit_13.main);
    return;
  }
  if (const bool.fromEnvironment('AUDIT_NAV_ONLY')) {
    group('home', audit_4.main);
    group('services', audit_5.main);
    group('applications', audit_21.main);
    group('appointments', audit_23.main);
    return;
  }
  group('onboarding review', audit_0.main);
  group('sign in', audit_1.main);
  group('create account', audit_2.main);
  group('uae pass sign up', audit_3.main);
  group('backend sign in', audit_26.main);
  group('recovery', audit_27.main);
  group('account security', audit_28.main);
  if (const bool.fromEnvironment('AUDIT_AUTH_ONLY')) return;
  group('home', audit_4.main);
  group('services', audit_5.main);
  group('account', audit_6.main);
  group('personal details', audit_7.main);
  group('safety box pin', audit_8.main);
  group('safety box', audit_9.main);
  group('suggestion', audit_10.main);
  group('community', audit_11.main);
  group('support', audit_12.main);
  group('calculator', audit_13.main);
  group('calculator applicant', audit_14.main);
  group('calculator household', audit_15.main);
  group('calculator result', audit_16.main);
  group('visa', audit_17.main);
  group('visa requirements', audit_18.main);
  group('news', audit_19.main);
  group('news article', audit_20.main);
  group('applications', audit_21.main);
  group('payments', audit_22.main);
  group('appointments', audit_23.main);
  group('citizenship', audit_24.main);
  group('real estate', audit_25.main);
}
