import 'package:url_launcher/url_launcher.dart';

class HelperRepoServices {
  // Privacy Policy
  static Future<void> openPrivacyPolicy() async {
    final Uri url = Uri.parse(
      "https://privacy.creatorsmind.co.in/super-sns-app-privacy-policy/",
    );
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  // Terms & Conditions
  static Future<void> openTermsAndConditions() async {
    final Uri url = Uri.parse(
      "https://privacy.creatorsmind.co.in/terms-and-conditions-for-super-sns/",
    );
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }
}
