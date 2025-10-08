import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

class AnimatedMeshGradientView extends StatelessWidget {
  const AnimatedMeshGradientView({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints.expand(),
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: CupertinoColors.black,
            ),
          ),
          Positioned.fill(
            child: AnimatedMeshGradient(
              colors: const [
                Colors.blue,
                Colors.green,
                Colors.yellow,
              ],
              options: AnimatedMeshGradientOptions(
                speed: 1.0, // More visible speed for testing
                targetFps: 15, // Lower FPS for better performance
              ),
            ),
          ),
        ],
      ),
    );
  }
}
