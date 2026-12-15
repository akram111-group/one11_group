import 'package:injectable/injectable.dart';
import '../../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../domain/entities/property.dart';

/// Public Figma examples, not live inventory or current immigration advice.
@lazySingleton
class RealEstateDesignContent {
  static Uri _asset(String path) => Uri(scheme: 'asset', path: path);
  List<PropertyCountry> get countries {
    final a = Assets.icons.png.realEstate;
    return List.unmodifiable([
      PropertyCountry(
        id: 'greece',
        name: const PropertyText('Greece', 'اليونان'),
        flag: '🇬🇷',
        image: _asset(a.countryGreece.path),
        propertyCount: 12,
        minimum: 250000,
        currency: 'EUR',
        programme: const PropertyText(
          'Golden Visa from €250,000',
          'الإقامة الذهبية ابتداءً من 250,000 يورو',
        ),
        searchTerms: const [
          'Athens',
          'Peristeri',
          'Lagonisi',
          'Koukaki',
          'Kifisia',
          'أثينا',
          'بيرستيري',
        ],
      ),
      PropertyCountry(
        id: 'uae',
        name: const PropertyText(
          'United Arab Emirates',
          'الإمارات العربية المتحدة',
        ),
        flag: '🇦🇪',
        image: _asset(a.countryUae.path),
        propertyCount: 18,
        minimum: 750000,
        currency: 'AED',
        programme: const PropertyText(
          'Golden Visa from AED 2M',
          'الإقامة الذهبية ابتداءً من مليوني درهم',
        ),
        searchTerms: const ['Dubai', 'Abu Dhabi', 'دبي', 'أبو ظبي'],
      ),
      PropertyCountry(
        id: 'turkiye',
        name: const PropertyText('Türkiye', 'تركيا'),
        flag: '🇹🇷',
        image: _asset(a.countryTurkiye.path),
        propertyCount: 9,
        minimum: 400000,
        currency: 'USD',
        programme: const PropertyText(
          'Citizenship from US\$400,000',
          'الجنسية ابتداءً من 400,000 دولار أمريكي',
        ),
        searchTerms: const ['Istanbul', 'إسطنبول'],
      ),
      PropertyCountry(
        id: 'italy',
        name: const PropertyText('Italy', 'إيطاليا'),
        flag: '🇮🇹',
        image: _asset(a.countryItaly.path),
        propertyCount: 6,
        minimum: 320000,
        currency: 'EUR',
        programme: const PropertyText(
          'Elective residency',
          'الإقامة الاختيارية',
        ),
      ),
      PropertyCountry(
        id: 'spain',
        name: const PropertyText('Spain', 'إسبانيا'),
        flag: '🇪🇸',
        image: _asset(a.countrySpain.path),
        propertyCount: 7,
        minimum: 290000,
        currency: 'EUR',
        programme: const PropertyText(
          'Non-lucrative visa',
          'تأشيرة الإقامة غير الربحية',
        ),
      ),
    ]);
  }

  List<Property> get properties {
    final a = Assets.icons.png.realEstate;
    return List.unmodifiable([
      Property(
        id: 'curve-park-6',
        countryId: 'greece',
        title: const PropertyText(
          'Curve Park 6 garden residence',
          'مسكن كيرف بارك 6 بحديقة',
        ),
        location: const PropertyText('Peristeri, Athens', 'بيرستيري، أثينا'),
        price: 250000,
        currency: 'EUR',
        status: PropertyStatus.sale,
        type: PropertyType.apartment,
        bedrooms: 1,
        bathrooms: 1,
        area: 33,
        images: [_asset(a.curvePark.path)],
        sourcePhotoCount: 3,
        residencyEligible: true,
        reference: 'G06',
        community: const PropertyText('Peristeri', 'بيرستيري'),
        city: const PropertyText('Athens', 'أثينا'),
        description: const PropertyText(
          'A new-build garden residence in western Athens, surrounded by parks, shopping centres and full-service hospitals. Well-equipped public amenities have drawn many Greek families to settle here. Ournazi Square, a popular leisure spot, is 1.2 km away.',
          'مسكن حديث بحديقة في غرب أثينا، تحيط به الحدائق ومراكز التسوق والمستشفيات المتكاملة. جذبت المرافق العامة المجهزة جيداً العديد من العائلات اليونانية للاستقرار هنا. تقع ساحة أورنازي، وهي وجهة ترفيهية شهيرة، على بُعد 1.2 كم.',
        ),
        eligibility: const PropertyText(
          'This property qualifies for the residency programme (Golden Visa from €250,000).',
          'هذا العقار مؤهل لبرنامج الإقامة (الإقامة الذهبية ابتداءً من 250,000 يورو).',
        ),
      ),
      Property(
        id: 'sea-view-villa',
        countryId: 'greece',
        title: const PropertyText(
          'Sea-view villa with private pool',
          'فيلا بإطلالة بحرية ومسبح خاص',
        ),
        location: const PropertyText(
          'Lagonisi, Athens Riviera',
          'لاغونيسي، ريفييرا أثينا',
        ),
        price: 890000,
        currency: 'EUR',
        status: PropertyStatus.sale,
        type: PropertyType.villa,
        bedrooms: 4,
        bathrooms: 3,
        area: 240,
        images: [_asset(a.seaView.path)],
        sourcePhotoCount: 3,
        residencyEligible: true,
      ),
      Property(
        id: 'acropolis-apartment',
        countryId: 'greece',
        title: const PropertyText(
          'Renovated two-bedroom near Acropolis',
          'شقة مجددة بغرفتي نوم بالقرب من الأكروبوليس',
        ),
        location: const PropertyText('Koukaki, Athens', 'كوكاكي، أثينا'),
        price: 310000,
        currency: 'EUR',
        status: PropertyStatus.sale,
        type: PropertyType.apartment,
        bedrooms: 2,
        bathrooms: 1,
        area: 74,
        images: [_asset(a.acropolis.path)],
        sourcePhotoCount: 2,
        residencyEligible: true,
      ),
      Property(
        id: 'family-house',
        countryId: 'greece',
        title: const PropertyText(
          'Family house with garden',
          'منزل عائلي بحديقة',
        ),
        location: const PropertyText('Kifisia, Athens', 'كيفيسيا، أثينا'),
        price: 1900,
        currency: 'EUR',
        status: PropertyStatus.rent,
        type: PropertyType.house,
        bedrooms: 3,
        bathrooms: 2,
        area: 160,
        images: [_asset(a.familyHouse.path)],
        sourcePhotoCount: 2,
        residencyEligible: false,
      ),
    ]);
  }
}
