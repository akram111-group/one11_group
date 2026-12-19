import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../utils/assets_generated/fonts.gen.dart';

/// English Figma styles normalized to the 393 x 852 app viewport.
/// See docs/design_tokens.md for sample nodes, scale and exceptions.
abstract final class AppTypography {
  static const propertyTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -.26,
  );
  static const propertyDescription = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertyCountry = TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertySupporting = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertyProgramme = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertySection = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertyFilter = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertyBadge = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertyCardPrice = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -.08,
  );
  static const propertyCardTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const propertyMetric = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertyPrice = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -.08,
  );
  static const propertyDetailTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const propertyBody = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -.08,
  );
  static const propertyFact = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const propertyDisclaimer = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const citizenshipTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.28,
  );
  static const citizenshipDescription = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const citizenshipPanelTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipPanelBody = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const citizenshipHighlight = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipSection = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipBody = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipFactCaption = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipFactValue = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipInvestmentTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipSupporting = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipTab = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipMetricCaption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipMetricValue = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );
  static const citizenshipKicker = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipCountry = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipSheetHeading = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipCta = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipStepTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );
  static const citizenshipStepTiming = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipStepBody = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const citizenshipDocumentTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const citizenshipDocumentCaption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const paymentsCardTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: -0.08,
  );
  static const paymentsMetadata = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const paymentsCardAmount = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w300,
    height: 1,
    letterSpacing: -0.08,
  );
  static const paymentsAmount = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -0.34,
  );
  static const paymentsDetailTitle = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: -0.08,
  );
  static const paymentsDetailReference = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const paymentsLineLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const paymentsLineValue = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const paymentsApplication = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const paymentsApplicationCaption = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const paymentsPay = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const applicationsCardTitle = TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const applicationsReference = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const applicationsBadge = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const applicationsFactLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const applicationsFactValue = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const applicationsNote = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const applicationsCount = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const applicationsDetailTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -.08,
  );
  static const applicationsSection = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const applicationsStage = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -.08,
  );
  static const applicationsStagePending = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w300,
    height: 1.25,
    letterSpacing: -.08,
  );
  static const applicationsStageDescription = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const appointmentsBadgeMonth = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    height: 1,
    letterSpacing: -.08,
  );
  static const appointmentsBadgeDay = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -.08,
  );

  static const appointmentsTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.26,
  );
  static const appointmentsDescription = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const appointmentsTab = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const appointmentsMonth = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const appointmentsWeekday = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const appointmentsDay = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const appointmentsDateHeading = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const appointmentsItemTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const appointmentsMetadata = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const newsArticleCountry = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const newsReadingTime = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const newsArticleTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.24,
  );
  static const newsArticleMetadata = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const newsArticleBody = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w300,
    height: 1.65,
    letterSpacing: -0.08,
  );
  static const newsAdvisor = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const newsTitle = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.3,
  );
  static const newsDescription = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const newsFilter = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const newsFeaturedMetadata = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const newsMetadata = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const newsFeaturedTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: -0.08,
  );
  static const newsCardTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: -0.08,
  );
  static const newsSummary = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );

  static const servicesTitle = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.3,
  );
  static const servicesSearch = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const servicesFilter = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const servicesSection = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const servicesTile = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -.1,
  );
  static const servicesFeaturedTile = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -.08,
  );
  static const accountDetailsTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.26,
  );
  static const accountDetailsDescription = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const accountTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.26,
  );
  static const accountName = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );
  static const accountRow = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const accountSection = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const accountDetail = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const accountBadge = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const accountFooter = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const safetyBoxTitle = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.08,
  );
  static const safetyBoxDescription = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const safetyBoxPrimaryAction = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const safetyBoxSecondaryAction = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const homeNavigation = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: -0.08,
  );
  static const homeKicker = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: 2.2,
  );
  static const homeHero = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w500,
    height: 1.15,
    letterSpacing: -0.08,
  );
  static const homeDescription = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const homeHeroAction = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const homeStatLabel = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const homeSearch = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.08,
  );
  static const homeServiceTitle = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.375,
    letterSpacing: -0.08,
  );
  // This imported community component is unscaled inside the scaled mockup.
  static const homeCommunityTitle = TextStyle(
    fontSize: 19.28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.086,
  );
  static const homeCommunityBody = TextStyle(
    fontSize: 13.93,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -0.086,
  );
  static const homeCommunityAction = TextStyle(
    fontSize: 15.53,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.086,
  );

  static const authSectionLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: 0.6,
  );
  static const authIntro = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const consent = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -0.08,
  );

  static const legal = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );

  static const serviceBadge = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const calculatorProgrammeTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );
  static const calculatorProgrammeDescription = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const calculatorProgrammePrice = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const calculatorSelected = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: 0.2625,
  );
  static const supportSection = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const supportRowTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const supportTab = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const supportTopic = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const supportMessage = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const supportAddress = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const communityTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );
  static const communityDescription = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const communityName = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const communityChoiceLabel = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const communityChoiceValue = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const communityPhotoAction = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
    decoration: TextDecoration.underline,
  );
  static const communityPrimaryAction = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const communitySecondaryAction = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const suggestionTitle = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );
  static const suggestionDescription = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );
  static const suggestionAction = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const accountPinDigit = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );
  static const accountPinHint = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -0.08,
  );
  static const accountDetailsFlag = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: 0,
  );

  static const countryFlag = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: 0,
  );

  static const metric = TextStyle(
    fontSize: 48.0,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -0.08,
  );

  static const hero = TextStyle(
    fontSize: 36.0,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -0.72,
  );

  static const amountLarge = TextStyle(
    fontSize: 36.0,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -0.72,
  );

  static const amount = TextStyle(
    fontSize: 34.0,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -0.34,
  );

  static const pageLarge = TextStyle(
    fontSize: 30.0,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.3,
  );

  static const pageStatus = TextStyle(
    fontSize: 28.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.28,
  );

  static const pageTitle = TextStyle(
    fontSize: 26.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.26,
  );

  static const articleTitle = TextStyle(
    fontSize: 24.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.24,
  );

  static const sectionTitle = TextStyle(
    fontSize: 21.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );

  static const modalTitle = TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.08,
  );

  static const cardSection = TextStyle(
    fontSize: 17.0,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const sectionCompact = TextStyle(
    fontSize: 17.0,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const button = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const buttonCompact = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const selectedValue = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const phonePrefix = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const input = TextStyle(
    inherit: false,
    fontSize: 16.0,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.08,
  );

  static const bodyLarge = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const welcomeBody = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );

  static const cardTitle = TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: -0.08,
  );

  static const contentAccent = TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const accountOption = TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const body = TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -0.08,
  );

  static const bodyCompact = TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const tab = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const statusBar = TextStyle(
    fontSize: 13.0,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const visaResultTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -.28,
  );
  static const visaRouteLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const visaSectionTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const visaRequirementTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const visaRequirementBody = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.625,
    letterSpacing: -.08,
  );
  static const visaResultLink = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const visaShare = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const visaFieldLabel = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const visaFieldValue = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const visaFlag = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w300,
    height: 1,
    letterSpacing: -.08,
  );
  static const visaHint = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const visaDisclaimer = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const calculatorResultHeader = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorResultAmount = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -.72,
  );
  static const calculatorResultCaption = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorResultRowTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorResultRowDescription = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorResultRowAmount = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorResultDisclaimer = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    height: 1.375,
    letterSpacing: -.08,
  );
  static const calculatorFamilyLabel = TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorFamilyCount = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorFamilySummary = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -.08,
  );
  static const calculatorNationality = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.5,
  );
  static const calculatorAge = TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w700,
    height: 1,
  );
  static const calculatorAgeLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: .6,
  );

  static const caption = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const tag = TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const meta = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w300,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const quickAction = TextStyle(
    fontSize: 11.0,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.08,
  );

  static const navigation = TextStyle(
    fontSize: 10.0,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: -0.08,
  );

  /// Keep the shared ScreenUtil convention and platform text scaling.
  static TextStyle resolve(
    TextStyle token, {
    String? fontFamily,
    Color? color,
  }) {
    final family = fontFamily ?? FontFamily.poppins;
    return token.copyWith(
      fontFamily: family,
      fontSize: token.fontSize!.spMin,
      // The Figma file contains only Latin text; do not apply Latin tracking
      // to the existing Arabic fallback font.
      letterSpacing: family == FontFamily.nunito
          ? 0
          : (token.letterSpacing ?? 0).spMin,
      color: color,
    );
  }
}
