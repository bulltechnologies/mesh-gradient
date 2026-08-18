import 'dart:ui';

/// A singleton cache for compiled [FragmentProgram] instances to avoid
/// redundant asset loading and SPIR-V compilation overhead across widgets.
class MeshGradientShaderCache {
  static final MeshGradientShaderCache _instance =
      MeshGradientShaderCache._internal();

  /// Gets the singleton instance of [MeshGradientShaderCache].
  factory MeshGradientShaderCache() => _instance;

  MeshGradientShaderCache._internal();

  final Map<String, FragmentProgram> _programs = {};
  final Map<String, Future<FragmentProgram>> _pending = {};

  /// Retrieves a compiled [FragmentProgram] for the given [assetPath],
  /// loading and compiling it if not already cached.
  Future<FragmentProgram> getProgram(String assetPath) {
    final cached = _programs[assetPath];
    if (cached != null) {
      return Future.value(cached);
    }

    final pending = _pending[assetPath];
    if (pending != null) {
      return pending;
    }

    final future = FragmentProgram.fromAsset(assetPath).then((program) {
      _programs[assetPath] = program;
      _pending.remove(assetPath);
      return program;
    }).catchError((error, stackTrace) {
      _pending.remove(assetPath);
      throw error;
    });

    _pending[assetPath] = future;
    return future;
  }

  /// Synchronously returns a new [FragmentShader] instance if the program
  /// has already been compiled and cached, or `null` otherwise.
  FragmentShader? createShaderSync(String assetPath) {
    final program = _programs[assetPath];
    return program?.fragmentShader();
  }

  /// Asynchronously creates a new [FragmentShader] instance for the given asset.
  Future<FragmentShader> createShader(String assetPath) async {
    final program = await getProgram(assetPath);
    return program.fragmentShader();
  }

  /// Clears all cached shader programs.
  void clear() {
    _programs.clear();
    _pending.clear();
  }
}
