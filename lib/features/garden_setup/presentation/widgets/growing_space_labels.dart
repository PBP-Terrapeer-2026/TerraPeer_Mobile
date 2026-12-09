class GrowingSpaceLabels {
  GrowingSpaceLabels._();

  static const environments = {'outdoor': 'Outdoor', 'indoor': 'Indoor'};

  static const spaceTypes = {
    'balcony': 'Balcony',
    'terrace': 'Terrace',
    'yard': 'Backyard',
    'rooftop': 'Rooftop',
    'windowsill': 'Windowsill',
    'room': 'Indoor Room',
    'other': 'Other',
  };

  static const sunlightRanges = {
    '0-2': '0–2',
    '2-4': '2–4',
    '4-6': '4–6',
    '6-8': '6–8',
    '8+': '8+',
  };

  static const lightExposures = {
    'direct': 'Direct',
    'indirect': 'Indirect',
    'mixed': 'Mixed',
  };

  static const growingMedia = {
    'soil': 'Potting Soil',
    'soil_mix': 'Soil Mix',
    'hydroponic': 'Hydroponic',
    'other': 'Other',
  };

  static const rainAccesses = {'exposed': 'Terbuka', 'sheltered': 'Terlindung'};

  static const supportOptions = {'yes': 'Ya', 'no': 'Tidak'};

  static const careOptions = {
    'daily': 'Daily',
    'several': 'Several times a week',
    'weekly': 'Weekly',
    'rarely': 'Rarely',
  };
}
