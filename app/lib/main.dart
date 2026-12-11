import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';

void main() => runApp(const ShrooomApp());

class ShrooomApp extends StatelessWidget {
  const ShrooomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shrooom',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const Scaffold(
        body: Center(child: Text('Shrooom')),
      ),
    );
  }
}
