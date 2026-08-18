import 'dart:math';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

class MeshGradientView extends StatefulWidget {
  const MeshGradientView({super.key});

  @override
  State<MeshGradientView> createState() => _MeshGradientViewState();
}

class _MeshGradientViewState extends State<MeshGradientView>
    with TickerProviderStateMixin {
  late final MeshGradientController _controller;
  MeshGradientPreset _selectedPreset = MeshGradientPreset.sunset;
  final double _blend = 3.5;
  final double _noiseIntensity = 0.2;

  @override
  void initState() {
    super.initState();
    _controller = MeshGradientController(
      points: _selectedPreset.toPoints(layout: MeshGradientLayout.organic),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: MeshGradient(
            controller: _controller,
            options: MeshGradientOptions(
              blend: _blend,
              noiseIntensity: _noiseIntensity,
            ),
          ),
        ),

        // Controls Sheet
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface.withAlpha(220),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(50),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Point Mesh Gradient',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),

                  // Preset Picker
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: MeshGradientPreset.all.map((preset) {
                        final isSelected = preset.name == _selectedPreset.name;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(preset.name),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedPreset = preset;
                                });
                                _controller.animateToPreset(preset);
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          icon: const Icon(Icons.shuffle),
                          label: const Text('Randomize'),
                          onPressed: () => _controller.randomizePositions(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          icon: const Icon(Icons.palette),
                          label: const Text('Animate Sequence'),
                          onPressed: () async {
                            final rng = Random();
                            await _controller.animateSequence(
                              duration: const Duration(seconds: 2),
                              sequences: List.generate(
                                _controller.points.value.length,
                                (index) => AnimationSequence(
                                  pointIndex: index,
                                  newPoint: MeshGradientPoint(
                                    position: Offset(
                                      rng.nextDouble() * 1.4 - 0.2,
                                      rng.nextDouble() * 1.4 - 0.2,
                                    ),
                                    color: _controller.points.value[index].color,
                                  ),
                                  interval: Interval(
                                    index * 0.15,
                                    min(1.0, 0.6 + index * 0.15),
                                    curve: Curves.easeInOutCubic,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
