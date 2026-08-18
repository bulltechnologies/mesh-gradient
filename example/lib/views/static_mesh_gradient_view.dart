import 'dart:math';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

class StaticMeshGradientView extends StatefulWidget {
  const StaticMeshGradientView({super.key});

  @override
  State<StaticMeshGradientView> createState() => _StaticMeshGradientViewState();
}

class _StaticMeshGradientViewState extends State<StaticMeshGradientView> {
  MeshGradientPreset _selectedPreset = MeshGradientPreset.sunset;
  MeshGradientLayout _selectedLayout = MeshGradientLayout.organic;
  bool _usePointMesh = false;
  double _seed = 0.0;
  double _grain = 0.0;
  final double _frequency = 5.0;
  final double _amplitude = 30.0;
  final double _blend = 3.5;
  final double _noiseIntensity = 0.2;

  void _randomizeSeed() {
    setState(() {
      _seed = Random().nextDouble() * 100.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The Static Mesh Gradient Background
        Positioned.fill(
          child: _usePointMesh
              ? StaticMeshGradient.auto(
                  colors: _selectedPreset.colors,
                  layout: _selectedLayout,
                  seed: _seed.toInt(),
                  options: MeshGradientOptions(
                    blend: _blend,
                    noiseIntensity: _noiseIntensity,
                  ),
                )
              : StaticMeshGradient(
                  colors: _selectedPreset.colors,
                  seed: _seed,
                  options: StaticMeshGradientOptions(
                    frequency: _frequency,
                    amplitude: _amplitude,
                    grain: _grain,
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Static Mesh Gradient',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Fluid')),
                          ButtonSegment(value: true, label: Text('Points')),
                        ],
                        selected: {_usePointMesh},
                        onSelectionChanged: (set) {
                          setState(() {
                            _usePointMesh = set.first;
                          });
                        },
                      ),
                    ],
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
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (_usePointMesh) ...[
                    // Layout selector
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: MeshGradientLayout.values.map((layout) {
                          final isSelected = layout == _selectedLayout;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(layout.name),
                              selected: isSelected,
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedLayout = layout;
                                  });
                                }
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ] else ...[
                    // Seed Slider
                    Row(
                      children: [
                        const Text('Seed:'),
                        Expanded(
                          child: Slider(
                            value: _seed,
                            min: 0.0,
                            max: 100.0,
                            onChanged: (val) {
                              setState(() {
                                _seed = val;
                              });
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.shuffle),
                          tooltip: 'Randomize Seed',
                          onPressed: _randomizeSeed,
                        ),
                      ],
                    ),
                    // Grain Slider
                    Row(
                      children: [
                        const Text('Grain:'),
                        Expanded(
                          child: Slider(
                            value: _grain,
                            min: 0.0,
                            max: 1.0,
                            onChanged: (val) {
                              setState(() {
                                _grain = val;
                              });
                            },
                          ),
                        ),
                        Text(_grain.toStringAsFixed(2)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
