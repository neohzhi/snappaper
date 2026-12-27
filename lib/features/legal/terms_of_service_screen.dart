import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/legal/legal_document.dart';
import 'package:snappaper/features/legal/localized_legal_content.dart';
import 'package:snappaper/l10n/app_localizations.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) => LegalDocumentScreen(
    document: localizedTermsOfService(AppLocalizations.of(context)),
  );
}
