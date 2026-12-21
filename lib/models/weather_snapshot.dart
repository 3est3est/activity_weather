class WeatherSnapshot {
  const WeatherSnapshot({
    required this.latitude,
    required this.longitude,
    required this.temperature,
    required this.description,
    required this.observedAtUtc,
  });

  final double latitude;
  final double longitude;
  final double temperature;
  final String description;
  final DateTime observedAtUtc;

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) {
    final coord = json['coord'];
    final main = json['main'];
    final weather = json['weather'];
    final dt = json['dt'];
    if (coord is! Map<String, dynamic> ||
        main is! Map<String, dynamic> ||
        weather is! List ||
        weather.isEmpty ||
        weather.first is! Map<String, dynamic> ||
        coord['lat'] is! num ||
        coord['lon'] is! num ||
        main['temp'] is! num ||
        (weather.first as Map<String, dynamic>)['description'] is! String ||
        dt is! int) {
      throw const FormatException('Invalid weather data');
    }
    return WeatherSnapshot(
      latitude: (coord['lat'] as num).toDouble(),
      longitude: (coord['lon'] as num).toDouble(),
      temperature: (main['temp'] as num).toDouble(),
      description:
          (weather.first as Map<String, dynamic>)['description'] as String,
      observedAtUtc: DateTime.fromMillisecondsSinceEpoch(
        dt * 1000,
        isUtc: true,
      ),
    );
  }
}
