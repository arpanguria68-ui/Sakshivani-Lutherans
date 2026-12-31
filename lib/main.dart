import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'shared/widgets/error_boundary.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SakshiErrorBoundaryWidget.install();
  runApp(const ProviderScope(child: SakshiVaniApp()));
}
