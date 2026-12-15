import 'package:injectable/injectable.dart';
import '../../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../domain/entities/citizenship_programme.dart';

/// Figma preview content, including its displayed prices and timelines.
/// Programme rules and current availability must come from the backend.
@lazySingleton
class CitizenshipDesignContent {
  Uri _image(String path) => Uri(scheme: 'asset', path: path);
  CitizenshipOverview get overview => CitizenshipOverview(
    title: const ProgrammeText(
      "Citizenship by Investment",
      "الجنسية بالاستثمار",
    ),
    description: const ProgrammeText(
      "A second citizenship through a carefully structured investment, giving you global mobility and a range of benefits for your family.",
      "جنسية ثانية من خلال استثمار مدروس، تمنحك حرية التنقل عالميًا ومزايا متنوعة لعائلتك.",
    ),
    image: _image(Assets.icons.png.citizenship.landingHero.path),
    highlights: [
      const ProgrammeText("5 countries", "٥ دول"),
      const ProgrammeText(
        "From US\$200,000",
        "ابتداءً من ٢٠٠٬٠٠٠ دولار أمريكي",
      ),
      const ProgrammeText("3–9 months", "٣–٩ أشهر"),
    ],
    sections: [
      ProgrammeSection(
        kind: ProgrammeSectionKind.overview,
        title: const ProgrammeText(
          "Programme overview",
          "نظرة عامة على البرنامج",
        ),
        description: const ProgrammeText(
          "Obtain citizenship or residency in a foreign country by making a qualifying investment. The route is structured and fully managed by 111 Group, from first consultation to passport delivery.",
          "احصل على الجنسية أو الإقامة في دولة أخرى من خلال استثمار مؤهل. تتولى 111 Group إدارة الإجراءات بالكامل، من الاستشارة الأولى حتى تسليم جواز السفر.",
        ),
      ),
      ProgrammeSection(
        kind: ProgrammeSectionKind.investment,
        title: const ProgrammeText("Investment options", "خيارات الاستثمار"),
        bullets: [
          const ProgrammeText(
            "Government fund contribution",
            "المساهمة في صندوق حكومي",
          ),
          const ProgrammeText("Approved real estate", "عقارات معتمدة"),
          const ProgrammeText("Government bonds", "سندات حكومية"),
          const ProgrammeText("Business development", "تطوير الأعمال"),
        ],
      ),
      ProgrammeSection(
        kind: ProgrammeSectionKind.eligibility,
        title: const ProgrammeText("Eligibility criteria", "شروط الأهلية"),
        bullets: [
          const ProgrammeText(
            "Minimum investment for the chosen country",
            "الحد الأدنى للاستثمار في الدولة المختارة",
          ),
          const ProgrammeText("Clean criminal record", "سجل جنائي نظيف"),
          const ProgrammeText(
            "Legitimate, documented source of funds",
            "مصدر أموال مشروع وموثّق",
          ),
          const ProgrammeText(
            "Spouse, children and parents can be included",
            "يمكن إدراج الزوج أو الزوجة والأطفال والوالدين",
          ),
        ],
      ),
      ProgrammeSection(
        kind: ProgrammeSectionKind.process,
        title: const ProgrammeText("Application process", "إجراءات التقديم"),
        description: const ProgrammeText(
          "Detailed documentation, a background check and due diligence by the programme authorities, then submission through 111 Group as the licensed agent. Typical timelines are three to six months.",
          "تشمل الإجراءات تجهيز المستندات والتحقق من الخلفية والعناية الواجبة من سلطات البرنامج، ثم التقديم عبر 111 Group بصفتها الوكيل المرخص. المدة المعتادة من ثلاثة إلى ستة أشهر.",
        ),
      ),
      ProgrammeSection(
        kind: ProgrammeSectionKind.benefits,
        title: const ProgrammeText("Benefits", "المزايا"),
        bullets: [
          const ProgrammeText(
            "Visa-free travel to 70–155 countries",
            "السفر دون تأشيرة إلى ٧٠–١٥٥ دولة",
          ),
          const ProgrammeText(
            "Business and investment access",
            "فرص للأعمال والاستثمار",
          ),
          const ProgrammeText(
            "Quality education and healthcare",
            "تعليم ورعاية صحية بجودة عالية",
          ),
          const ProgrammeText(
            "Citizenship passes to future generations",
            "انتقال الجنسية إلى الأجيال القادمة",
          ),
        ],
      ),
    ],
  );
  List<CitizenshipCountry> get countries => List.unmodifiable([
    CitizenshipCountry(
      id: "antigua-barbuda",
      name: const ProgrammeText("Antigua & Barbuda", "أنتيغوا وبربودا"),
      flag: "🇦🇬",
      minimumInvestment: 230000,
      timeline: const ProgrammeText("3–5 months", "٣–٥ أشهر"),
      visaFreeCountries: 150,
      image: _image(Assets.icons.png.citizenship.antigua.path),
    ),
    CitizenshipCountry(
      id: "dominica",
      name: const ProgrammeText("Dominica", "دومينيكا"),
      flag: "🇩🇲",
      minimumInvestment: 200000,
      timeline: const ProgrammeText("3–4 months", "٣–٤ أشهر"),
      visaFreeCountries: 140,
      image: _image(Assets.icons.png.citizenship.dominica.path),
    ),
    CitizenshipCountry(
      id: "st-kitts-nevis",
      name: const ProgrammeText("St Kitts & Nevis", "سانت كيتس ونيفيس"),
      flag: "🇰🇳",
      minimumInvestment: 250000,
      timeline: const ProgrammeText("4–6 months", "٤–٦ أشهر"),
      visaFreeCountries: 155,
      image: _image(Assets.icons.png.citizenship.landingHero.path),
    ),
    CitizenshipCountry(
      id: "turkiye",
      name: const ProgrammeText("Türkiye", "تركيا"),
      flag: "🇹🇷",
      minimumInvestment: 400000,
      timeline: const ProgrammeText("3–4 months", "٣–٤ أشهر"),
      visaFreeCountries: 110,
      image: _image(Assets.icons.png.citizenship.turkiye.path),
    ),
    CitizenshipCountry(
      id: "egypt",
      name: const ProgrammeText("Egypt", "مصر"),
      flag: "🇪🇬",
      minimumInvestment: 250000,
      timeline: const ProgrammeText("6–9 months", "٦–٩ أشهر"),
      visaFreeCountries: 70,
      image: _image(Assets.icons.png.citizenship.egypt.path),
    ),
  ]);
  CountryInformation get antigua => CountryInformation(
    description: const ProgrammeText(
      "Situated in the Eastern Caribbean Sea, Antigua and Barbuda is a twin-island country with over 365 beaches. The government offers generous tax legislation and an attractive business environment for foreign investors.",
      "تقع أنتيغوا وبربودا في شرق البحر الكاريبي، وتتكون من جزيرتين وتضم أكثر من ٣٦٥ شاطئًا. توفر الحكومة تشريعات ضريبية مرنة وبيئة أعمال جاذبة للمستثمرين الأجانب.",
    ),
    facts: [
      CountryFact(
        CountryFactKind.capital,
        const ProgrammeText("Capital", "العاصمة"),
        const ProgrammeText("Saint John's", "سانت جونز"),
      ),
      CountryFact(
        CountryFactKind.language,
        const ProgrammeText("Language", "اللغة"),
        const ProgrammeText("English", "الإنجليزية"),
      ),
      CountryFact(
        CountryFactKind.currency,
        const ProgrammeText("Currency", "العملة"),
        const ProgrammeText(
          "XCD (tied to USD)",
          "دولار شرق الكاريبي (مرتبط بالأمريكي)",
        ),
      ),
      CountryFact(
        CountryFactKind.area,
        const ProgrammeText("Area", "المساحة"),
        const ProgrammeText("442.6 sq. km", "٤٤٢٫٦ كم²"),
      ),
    ],
    investments: [
      InvestmentOption(
        InvestmentKind.fund,
        const ProgrammeText(
          "Government fund contribution",
          "المساهمة في صندوق حكومي",
        ),
        const ProgrammeText(
          "One-time, non-refundable payment to the National Development Fund.",
          "دفعة واحدة غير قابلة للاسترداد إلى صندوق التنمية الوطني.",
        ),
      ),
      InvestmentOption(
        InvestmentKind.realEstate,
        const ProgrammeText("Approved real estate", "عقارات معتمدة"),
        const ProgrammeText(
          "Buy a government-approved property and hold it for the required period.",
          "شراء عقار معتمد من الحكومة والاحتفاظ به للفترة المطلوبة.",
        ),
      ),
      InvestmentOption(
        InvestmentKind.business,
        const ProgrammeText("Business investment", "الاستثمار في الأعمال"),
        const ProgrammeText(
          "Invest in an approved business or development project.",
          "الاستثمار في مشروع أعمال أو مشروع تطوير معتمد.",
        ),
      ),
    ],
    eligibility: [
      const ProgrammeText(
        "Aged 18 or over with a clean criminal record",
        "عمر ١٨ سنة أو أكثر مع سجل جنائي نظيف",
      ),
      const ProgrammeText("Legitimate source of funds", "مصدر أموال مشروع"),
      const ProgrammeText(
        "Spouse, dependent children and parents can be included",
        "يمكن إدراج الزوج أو الزوجة والأطفال المعالين والوالدين",
      ),
      const ProgrammeText(
        "No residency or language requirement",
        "لا يشترط الإقامة أو إتقان اللغة",
      ),
    ],
    steps: [
      ProgrammeStep(
        const ProgrammeText("Free consultation", "استشارة مجانية"),
        const ProgrammeText("Day 1", "اليوم الأول"),
        const ProgrammeText(
          "We confirm eligibility and the best investment route for you.",
          "نتحقق من الأهلية ونحدد مسار الاستثمار الأنسب لك.",
        ),
      ),
      ProgrammeStep(
        const ProgrammeText("Document collection", "جمع المستندات"),
        const ProgrammeText("Weeks 1–3", "الأسابيع ١–٣"),
        const ProgrammeText(
          "We prepare and check every form and supporting document.",
          "نجهز كل نموذج ومستند داعم ونتحقق منه.",
        ),
      ),
      ProgrammeStep(
        const ProgrammeText("Due diligence", "العناية الواجبة"),
        const ProgrammeText("Weeks 4–12", "الأسابيع ٤–١٢"),
        const ProgrammeText(
          "Background checks and source-of-funds review by the programme authorities.",
          "تجري سلطات البرنامج فحوص الخلفية وتراجع مصدر الأموال.",
        ),
      ),
      ProgrammeStep(
        const ProgrammeText("Submission", "التقديم"),
        const ProgrammeText("Week 12", "الأسبوع ١٢"),
        const ProgrammeText(
          "Your complete application and fees are filed through 111 Group as the licensed agent.",
          "يُقدم طلبك المكتمل والرسوم عبر 111 Group بصفتها الوكيل المرخص.",
        ),
      ),
      ProgrammeStep(
        const ProgrammeText("Approval in principle", "الموافقة المبدئية"),
        const ProgrammeText("Month 3–5", "الأشهر ٣–٥"),
        const ProgrammeText(
          "Once approved, you complete the investment.",
          "بعد الموافقة، تستكمل الاستثمار.",
        ),
      ),
      ProgrammeStep(
        const ProgrammeText("Certificate and passport", "الشهادة وجواز السفر"),
        const ProgrammeText("Month 5–6", "الأشهر ٥–٦"),
        const ProgrammeText(
          "Citizenship is granted and passports are issued for every applicant.",
          "تُمنح الجنسية وتُصدر جوازات السفر لكل مقدم طلب.",
        ),
      ),
    ],
    documents: [
      ProgrammeDocument(
        const ProgrammeText("Valid passport", "جواز سفر سارٍ"),
        const ProgrammeText(
          "All pages, for every applicant",
          "جميع الصفحات، لكل مقدم طلب",
        ),
      ),
      ProgrammeDocument(
        const ProgrammeText("Birth certificate", "شهادة الميلاد"),
        const ProgrammeText("Certified copy", "نسخة مصدقة"),
      ),
      ProgrammeDocument(
        const ProgrammeText("Police clearance", "شهادة حسن السيرة والسلوك"),
        const ProgrammeText(
          "From every country lived in over 6 months",
          "من كل دولة أقمت فيها أكثر من ٦ أشهر",
        ),
      ),
      ProgrammeDocument(
        const ProgrammeText("Proof of address", "إثبات العنوان"),
        const ProgrammeText(
          "Utility bill or bank statement under 3 months",
          "فاتورة خدمات أو كشف حساب بنكي خلال آخر ٣ أشهر",
        ),
      ),
      ProgrammeDocument(
        const ProgrammeText("Source of funds", "مصدر الأموال"),
        const ProgrammeText(
          "Bank statements and supporting letters",
          "كشوف حساب بنكية وخطابات داعمة",
        ),
      ),
      ProgrammeDocument(
        const ProgrammeText("Medical certificate", "شهادة طبية"),
        const ProgrammeText(
          "Including HIV test",
          "تشمل فحص فيروس نقص المناعة البشرية",
        ),
      ),
      ProgrammeDocument(
        const ProgrammeText("Marriage certificate", "شهادة الزواج"),
        const ProgrammeText(
          "If applying with a spouse",
          "عند التقديم مع الزوج أو الزوجة",
        ),
      ),
    ],
  );
}
