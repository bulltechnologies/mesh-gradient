import 'package:flutter/material.dart';
import 'package:mesh_gradient_example/views/animated_mesh_gradient_view.dart';
import 'package:mesh_gradient_example/views/mesh_gradient_view.dart';
import 'package:mesh_gradient_example/views/static_mesh_gradient_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'mesh_gradient showcase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C5CE7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: Scaffold(
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.animation),
              label: 'Animated',
            ),
            NavigationDestination(
              icon: Icon(Icons.gradient),
              label: 'Static',
            ),
            NavigationDestination(
              icon: Icon(Icons.blur_on),
              label: 'Points',
            ),
          ],
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: const [
            AnimatedMeshGradientView(),
            StaticMeshGradientView(),
            MeshGradientView(),
          ],
        ),
      ),
    );
  }
}
