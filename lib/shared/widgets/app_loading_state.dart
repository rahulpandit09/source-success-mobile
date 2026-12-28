import 'package:material_ui/material_ui.dart';

import 'app_loader.dart';

class AppLoadingState extends StatelessWidget {
  final String? message;

  const AppLoadingState({super.key, this.message = 'Loading...'});

  @override
  Widget build(BuildContext context) {
    return AppLoader(message: message);
  }
}
