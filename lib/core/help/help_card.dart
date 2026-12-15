import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Settings: contact ATLAS Software Nepal and read the quick guide.
class HelpCard extends StatelessWidget {
  const HelpCard({super.key});

  static String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9]'), '');

  /// WhatsApp needs the country code; Nepali mobiles are 10 digits.
  static String _waNumber(String phone) {
    final d = _digits(phone);
    return d.length == 10 ? '977$d' : d;
  }

  Future<void> _open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = sl<LicenceService>();
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final l = service.licence;
        final phone = l?.supportPhone;
        final message = Uri.encodeComponent(
          'Hello, I need help with AtlasIMS ${AppConstants.appVersion}'
          '${l == null || l.shop.isEmpty ? '' : ' (${l.shop})'}.',
        );
        return SectionCard(
          title: 'Help & support',
          subtitle: 'ATLAS Software Nepal',
          icon: Icons.support_agent_rounded,
          iconColor: theme.colorScheme.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Stuck or found a problem? Message us. Updates and support '
                'are included with your licence.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (phone != null) ...[
                    FilledButton.icon(
                      onPressed: () => _open(Uri.parse(
                        'https://wa.me/${_waNumber(phone)}?text=$message',
                      )),
                      icon: const Icon(Icons.chat_outlined, size: 18),
                      label: const Text('WhatsApp us'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _open(Uri(scheme: 'tel', path: _digits(phone))),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: Text('Call $phone'),
                    ),
                  ] else if (l != null)
                    FilledButton.icon(
                      onPressed: () => _open(Uri.parse(l.contactUrl)),
                      icon: const Icon(Icons.mail_outline_rounded, size: 18),
                      label: const Text('Contact us'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context, rootNavigator: true)
                        .push(MaterialPageRoute<void>(
                      builder: (_) => const QuickGuidePage(),
                    )),
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: const Text('Quick guide'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

typedef _Topic = ({IconData icon, String en, String enBody, String ne, String neBody});

const List<_Topic> _topics = [
  (
    icon: Icons.sell_outlined,
    en: 'Add your products',
    enBody: 'Products → Add product. Enter the name, selling price, cost and '
        'stock. Scan the barcode on the pack, or let AtlasIMS make one and '
        'print labels from Barcodes.',
    ne: 'सामान थप्नुहोस्',
    neBody: 'Products → Add product थिच्नुहोस्। नाम, बिक्री मूल्य, खरिद मूल्य र '
        'स्टक लेख्नुहोस्। प्याकेटको बारकोड स्क्यान गर्नुहोस्, वा AtlasIMS ले '
        'बनाएको बारकोड Barcodes बाट प्रिन्ट गर्नुहोस्।',
  ),
  (
    icon: Icons.point_of_sale_outlined,
    en: 'Sell',
    enBody: 'Point of Sale: scan or search items, check the total, tap '
        'Charge, choose Cash, Card, QR or Credit, then print the receipt.',
    ne: 'बिक्री गर्नुहोस्',
    neBody: 'Point of Sale मा सामान स्क्यान वा खोज्नुहोस्, जम्मा हेर्नुहोस्, '
        'Charge थिच्नुहोस्, Cash, Card, QR वा Credit छान्नुहोस्, अनि बिल प्रिन्ट '
        'गर्नुहोस्।',
  ),
  (
    icon: Icons.people_outline_rounded,
    en: 'Udharo (credit)',
    enBody: 'At payment choose Credit and the customer (or type a new name). '
        'Customers shows who owes how much. Open a customer and tap Record '
        'payment when they pay. Share their statement on WhatsApp.',
    ne: 'उधारो',
    neBody: 'भुक्तानीमा Credit र ग्राहक छान्नुहोस् (नयाँ नाम पनि लेख्न सकिन्छ)। '
        'Customers मा कसले कति तिर्न बाँकी छ देखिन्छ। ग्राहकले पैसा तिरेपछि '
        'Record payment थिच्नुहोस्। हिसाब WhatsApp मा पठाउन सकिन्छ।',
  ),
  (
    icon: Icons.assignment_return_outlined,
    en: 'Returns and exchanges',
    enBody: 'Sales → open the bill → Return or exchange items. Choose how '
        'many come back. Refund gives money back; Exchange takes the value '
        'off the next bill.',
    ne: 'फिर्ता र साटफेर',
    neBody: 'Sales मा बिल खोल्नुहोस् → Return or exchange items। कति फिर्ता '
        'आयो छान्नुहोस्। Refund ले पैसा फिर्ता दिन्छ; Exchange ले त्यो रकम अर्को '
        'बिलबाट घटाउँछ।',
  ),
  (
    icon: Icons.local_shipping_outlined,
    en: 'Stock from suppliers',
    enBody: 'Purchases → New purchase. Choose the supplier, add the items '
        'with quantity and cost, and how much you paid. Stock goes up and '
        'what you still owe the supplier is tracked.',
    ne: 'होलसेलबाट सामान',
    neBody: 'Purchases → New purchase। सप्लायर, सामान, संख्या र खरिद मूल्य '
        'लेख्नुहोस्, कति तिर्नुभयो पनि। स्टक आफैं बढ्छ र सप्लायरलाई तिर्न बाँकी '
        'रकम देखिन्छ।',
  ),
  (
    icon: Icons.summarize_outlined,
    en: 'Close the day',
    enBody: 'Sales → Day closing. See sales by Cash, Card, QR and Credit. '
        'Enter the cash you started with and the cash you counted to check '
        'the drawer. Print the slip.',
    ne: 'दिनको हिसाब बन्द',
    neBody: 'Sales → Day closing। Cash, Card, QR र Credit को बिक्री हेर्नुहोस्। '
        'बिहानको नगद र गनेको नगद लेखेर गल्ला मिल्यो कि मिलेन हेर्नुहोस्।',
  ),
  (
    icon: Icons.backup_outlined,
    en: 'Back up every week',
    enBody: 'Settings → Save backup. Keep the file on Google Drive or a USB '
        'stick. On a new phone or computer, Restore from backup brings '
        'everything back.',
    ne: 'हरेक हप्ता ब्याकअप',
    neBody: 'Settings → Save backup। फाइल Google Drive वा USB मा राख्नुहोस्। '
        'नयाँ फोन वा कम्प्युटरमा Restore from backup गरेपछि सबै डाटा फर्किन्छ।',
  ),
];

/// Short how-to for each part of the app, in English or Nepali.
class QuickGuidePage extends StatefulWidget {
  const QuickGuidePage({super.key});

  @override
  State<QuickGuidePage> createState() => _QuickGuidePageState();
}

class _QuickGuidePageState extends State<QuickGuidePage> {
  bool _nepali = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_nepali ? 'छोटो निर्देशिका' : 'Quick guide'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('English')),
                ButtonSegment(value: true, label: Text('नेपाली')),
              ],
              selected: {_nepali},
              onSelectionChanged: (s) => setState(() => _nepali = s.first),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: pagePadding(context),
        children: [
          PageBody(
            maxWidth: AppSpace.formMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, t) in _topics.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpace.md),
                  SectionCard(
                    title: '${i + 1}. ${_nepali ? t.ne : t.en}',
                    icon: t.icon,
                    iconColor: theme.colorScheme.primary,
                    child: Text(
                      _nepali ? t.neBody : t.enBody,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
