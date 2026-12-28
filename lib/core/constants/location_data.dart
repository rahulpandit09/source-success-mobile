class LocationData {
  LocationData._();

  static const Map<String, List<String>> stateDistricts = {
    'Bihar': [
      'Araria',
      'Arwal',
      'Aurangabad',
      'Banka',
      'Begusarai',
      'Bhagalpur',
      'Bhojpur',
      'Buxar',
      'Darbhanga',
      'East Champaran',
      'Gaya',
      'Gopalganj',
      'Jamui',
      'Jehanabad',
      'Kaimur',
      'Katihar',
      'Khagaria',
      'Kishanganj',
      'Lakhisarai',
      'Madhepura',
      'Madhubani',
      'Munger',
      'Muzaffarpur',
      'Nalanda',
      'Nawada',
      'Patna',
      'Purnia',
      'Rohtas',
      'Saharsa',
      'Samastipur',
      'Saran',
      'Sheikhpura',
      'Sheohar',
      'Sitamarhi',
      'Siwan',
      'Supaul',
      'Vaishali',
      'West Champaran',
    ],
    'Jharkhand': ['Ranchi', 'Dhanbad', 'Bokaro', 'Deoghar', 'Hazaribagh'],
    'Uttar Pradesh': [
      'Lucknow',
      'Varanasi',
      'Prayagraj',
      'Gorakhpur',
      'Kanpur Nagar',
    ],
    'West Bengal': ['Kolkata', 'Howrah', 'Darjeeling', 'Malda', 'Murshidabad'],
    'Karnataka': [
      'Bengaluru Urban',
      'Bengaluru Rural',
      'Mysuru',
      'Belagavi',
      'Dharwad',
    ],
  };

  static List<String> get states {
    return stateDistricts.keys.toList()..sort();
  }

  static List<String> districtsFor(String? state) {
    return [...?stateDistricts[state]]..sort();
  }
}
