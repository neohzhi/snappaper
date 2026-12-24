import 'package:material_ui/material_ui.dart';

import 'package:snappaper/features/legal/legal_content.dart';
import 'package:snappaper/features/legal/legal_document.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const LegalDocumentScreen(document: kPrivacyPolicy);
}
