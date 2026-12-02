import 'package:flutter/material.dart';
import 'screens/projects_screen.dart';

void main() {
  runApp(const PatternStudioApp());
}

class PatternStudioApp extends StatelessWidget {
  const PatternStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vzorovna',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const ProjectsScreen(),
    );
  }
}