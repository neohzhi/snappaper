import 'package:material_ui/material_ui.dart';

import 'package:snappaper/features/legal/legal_content.dart';
import 'package:snappaper/features/legal/legal_document.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const LegalDocumentScreen(document: kTermsOfService);
}
