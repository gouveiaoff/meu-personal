import 'package:material_ui/material_ui.dart';

import 'ui/theme.dart';

void main() {
  runApp(const MeuPersonalApp());
}

class MeuPersonalApp extends StatelessWidget {
  const MeuPersonalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meu Personal',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Scaffold(body: Center(child: Text('Meu Personal', style: display(28)))),
    );
  }
}
