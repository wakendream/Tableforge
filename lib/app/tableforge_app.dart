import 'package:flutter/material.dart';

import '../features/game/game_screen.dart';

class TableforgeApp extends StatelessWidget {
  const TableforgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tableforge',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F5D50)),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}
