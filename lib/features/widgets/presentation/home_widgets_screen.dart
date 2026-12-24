import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/widgets/presentation/home_widgets_card.dart';

/// Every home screen widget in one place. New widgets and their options belong
/// here, not in Settings.
class HomeWidgetsScreen extends StatelessWidget {
  const HomeWidgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home screen widgets')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [HomeWidgetsCard()],
      ),
    );
  }
}
