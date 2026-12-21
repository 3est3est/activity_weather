class City {
  const City({
    required this.key,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.sourceUrl,
    this.referenceUrl = '',
  });

  /// key คงที่สำหรับอ้างอิงเมืองใน cache
  final String key;

  final String name;
  final double latitude;
  final double longitude;

  /// แหล่งที่มาของพิกัดที่ใช้จริงในแอป
  final String sourceUrl;

  /// แหล่งที่ใช้อีกแหล่งเพื่อเทียบว่าพิกัดใกล้กัน
  final String referenceUrl;
}

const cities = <City>[
  City(
    key: 'bangkok',
    name: 'Bangkok',
    latitude: 13.75398,
    longitude: 100.50144,
    sourceUrl: 'https://www.geonames.org/1609350',
    referenceUrl: 'https://en.wikipedia.org/wiki/Bangkok',
  ),
  City(
    key: 'chiang-mai',
    name: 'Chiang Mai',
    latitude: 18.79038,
    longitude: 98.98468,
    sourceUrl: 'https://www.geonames.org/1153671',
    referenceUrl: 'https://en.wikipedia.org/wiki/Chiang_Mai',
  ),
  City(
    key: 'nakhon-ratchasima',
    name: 'Nakhon Ratchasima (Korat)',
    latitude: 14.97066,
    longitude: 102.10196,
    sourceUrl: 'https://www.geonames.org/1608529',
    referenceUrl: 'https://en.wikipedia.org/wiki/Nakhon_Ratchasima',
  ),
];
