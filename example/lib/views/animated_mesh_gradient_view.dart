import 'package:flutter/material.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

class AnimatedMeshGradientView extends StatefulWidget {
  const AnimatedMeshGradientView({super.key});

  @override
  State<AnimatedMeshGradientView> createState() =>
      _AnimatedMeshGradientViewState();
}

class _AnimatedMeshGradientViewState extends State<AnimatedMeshGradientView> {
  final AnimatedMeshGradientController _controller =
      AnimatedMeshGradientController();

  MeshGradientPreset _selectedPreset = MeshGradientPreset.aurora;
  final double _frequency = 5.0;
  final double _amplitude = 30.0;
  double _speed = 2.0;
  double _grain = 0.0;
  int? _targetFps = 60;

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
          child: AnimatedMeshGradient(
            colors: _selectedPreset.colors,
            controller: _controller,
            options: AnimatedMeshGradientOptions(
              frequency: _frequency,
              amplitude: _amplitude,
              speed: _speed,
              grain: _grain,
              targetFps: _targetFps,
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
                        'Animated Mesh Gradient',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: _controller.isAnimating,
                        builder: (context, isAnimating, child) {
                          return IconButton.filledTonal(
                            icon: Icon(
                              isAnimating ? Icons.pause : Icons.play_arrow,
                            ),
                            onPressed: () => _controller.toggle(),
                          );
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

                  // Speed Slider
                  Row(
                    children: [
                      const SizedBox(width: 70, child: Text('Speed:')),
                      Expanded(
                        child: Slider(
                          value: _speed,
                          min: 0.1,
                          max: 10.0,
                          onChanged: (val) {
                            setState(() {
                              _speed = val;
                            });
                          },
                        ),
                      ),
                      Text('${_speed.toStringAsFixed(1)}x'),
                    ],
                  ),

                  // Grain Slider
                  Row(
                    children: [
                      const SizedBox(width: 70, child: Text('Grain:')),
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

                  // Target FPS Selector
                  Row(
                    children: [
                      const SizedBox(width: 70, child: Text('FPS Limit:')),
                      const SizedBox(width: 8),
                      DropdownButton<int?>(
                        value: _targetFps,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 15, child: Text('15 FPS (Battery Saver)')),
                          DropdownMenuItem(value: 30, child: Text('30 FPS (Efficient)')),
                          DropdownMenuItem(value: 60, child: Text('60 FPS (Smooth)')),
                          DropdownMenuItem(value: null, child: Text('Uncapped / 120Hz Native')),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _targetFps = val;
                          });
                        },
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
