class City {
  const City({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.sourceUrl,
  });

  final String name;
  final double latitude;
  final double longitude;
  final String sourceUrl;
}

const cities = <City>[
  City(
    name: 'Nakhon Ratchasima',
    latitude: 14.9806,
    longitude: 102.1,
    sourceUrl: 'https://en.wikipedia.org/wiki/Nakhon_Ratchasima',
  ),
  City(
    name: 'Bangkok',
    latitude: 13.7525,
    longitude: 100.4942,
    sourceUrl: 'https://en.wikipedia.org/wiki/Bangkok',
  ),
  City(
    name: 'Chiang Mai',
    latitude: 18.7953,
    longitude: 98.9986,
    sourceUrl: 'https://en.wikipedia.org/wiki/Chiang_Mai',
  ),
];
