class ShakeEffect {
  double _intensity = 0;
  double _duration = 0;
  double _elapsed = 0;
  double currentOffset = 0;

  bool get isShaking => _elapsed < _duration;

  void trigger(double intensity, double duration) {
    _intensity = intensity;
    _duration = duration;
    _elapsed = 0;
  }

  void update(double dt) {
    if (!isShaking) {
      currentOffset = 0;
      return;
    }
    _elapsed += dt;
    final t = _elapsed / _duration;
    final decay = 1 - t;
    currentOffset = (DateTime.now().millisecondsSinceEpoch % 50 / 25 - 1) *
        _intensity *
        decay;
  }
}
