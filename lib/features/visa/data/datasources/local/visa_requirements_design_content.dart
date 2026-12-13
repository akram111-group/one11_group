import '../../../domain/entities/visa_requirements.dart';
import '../../../domain/entities/visa_selection.dart';

/// Exact Figma text for a design preview. Not a live IATA response or travel advice.
abstract final class VisaRequirementsDesignContent {
  static VisaRequirementsOutcome read(VisaCheckRequest request) {
    if (request.passport.id != 'AE' ||
        request.destination.id != 'AO' ||
        request.residencyPermit != null) {
      return const VisaRequirementsUnavailable();
    }
    return VisaRequirements(
      isReference: true,
      title: const VisaText('Visa required', 'التأشيرة مطلوبة'),
      description: const VisaText(
        'You can apply online before you fly.',
        'يمكنك التقديم عبر الإنترنت قبل السفر.',
      ),
      attribution: const VisaText(
        'Sourced from the International Air Transport Association (IATA) and provided by 111 Group. Rules can change without notice.',
        'المصدر: الاتحاد الدولي للنقل الجوي (إياتا)، والمعلومات مقدمة من 111 Group. قد تتغير القواعد دون إشعار.',
      ),
      sections: [
        VisaRequirementSection(
          id: 'visa',
          title: const VisaText('Visa requirements', 'متطلبات التأشيرة'),
          items: [
            const VisaRequirementItem(
              id: 'visa',
              icon: VisaRequirementIcon.visa,
              title: VisaText(
                'Valid visa issued by Angola',
                'تأشيرة سارية صادرة عن أنغولا',
              ),
              description: VisaText(
                'Passengers must hold a visa before travelling.',
                'يجب أن يحمل المسافرون تأشيرة قبل السفر.',
              ),
            ),
            VisaRequirementItem(
              id: 'online',
              icon: VisaRequirementIcon.online,
              title: const VisaText(
                'E-visa available before departure',
                'تتوفر تأشيرة إلكترونية قبل المغادرة',
              ),
              description: const VisaText(
                'Apply online and carry a printed e-visa confirmation.',
                'قدّم عبر الإنترنت واحتفظ بنسخة مطبوعة من تأكيد التأشيرة الإلكترونية.',
              ),
              link: Uri.https('smevisa.gov.ao'),
              linkLabel: const VisaText(
                'Apply at smevisa.gov.ao',
                'قدّم عبر smevisa.gov.ao',
              ),
            ),
            const VisaRequirementItem(
              id: 'exemption',
              icon: VisaRequirementIcon.exemption,
              title: VisaText(
                'Residents of Angola are exempt',
                'المقيمون في أنغولا معفون',
              ),
              description: VisaText(
                'A residence permit issued by the country replaces the visa.',
                'يحل تصريح الإقامة الصادر عن الدولة محل التأشيرة.',
              ),
            ),
          ],
        ),
        VisaRequirementSection(
          id: 'documents',
          title: const VisaText('Travel document', 'وثيقة السفر'),
          items: [
            const VisaRequirementItem(
              id: 'document',
              icon: VisaRequirementIcon.document,
              title: VisaText(
                'Passport or accepted travel document',
                'جواز سفر أو وثيقة سفر مقبولة',
              ),
              description: VisaText(
                'Must be a document accepted for entry.',
                'يجب أن تكون الوثيقة مقبولة للدخول.',
              ),
            ),
            const VisaRequirementItem(
              id: 'arrival',
              icon: VisaRequirementIcon.arrival,
              title: VisaText('Valid on arrival', 'سارية عند الوصول'),
              description: VisaText(
                'No minimum validity beyond the date you arrive.',
                'لا يوجد حد أدنى للصلاحية بعد تاريخ الوصول.',
              ),
            ),
          ],
        ),
        VisaRequirementSection(
          id: 'health',
          title: const VisaText('Health information', 'المعلومات الصحية'),
          items: [
            const VisaRequirementItem(
              id: 'health',
              icon: VisaRequirementIcon.health,
              title: VisaText(
                'Malaria risk: whole country, all year',
                'خطر الملاريا: في جميع أنحاء الدولة طوال العام',
              ),
              description: VisaText(
                'Due to P. falciparum.',
                'بسبب المتصورة المنجلية.',
              ),
            ),
            const VisaRequirementItem(
              id: 'prevention',
              icon: VisaRequirementIcon.prevention,
              title: VisaText('Recommended prevention', 'الوقاية الموصى بها'),
              description: VisaText(
                'Atovaquone-proguanil, doxycycline or mefloquine chemoprophylaxis.',
                'الوقاية الدوائية بأتوفاكون-بروغوانيل أو دوكسيسيكلين أو ميفلوكين.',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
