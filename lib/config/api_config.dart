class ApiConfig {
  // Store your API key securely - consider using flutter_dotenv or similar
  static const String metrolinkApiKey = String.fromEnvironment(
    'METROLINK_API_KEY',
    defaultValue: '', // Add your API key here or use environment variables
  );
  
  // Metrolink GTFS-RT API endpoints
  static const String baseUrl = 'https://metrolink-gtfsrt.gbsdigital.us';
  static const String tripsEndpoint = '/feed/gtfsrt-trips';
  static const String vehiclesEndpoint = '/feed/gtfsrt-vehicles';
  static const String alertsEndpoint = 'https://cdn.simplifytransit.com/metrolink/alerts/service-alerts.pb';
  
  // Static GTFS data
  static const String staticGtfsUrl = 'https://metrolinktrains.com/globalassets/about/gtfs/gtfs.zip';
  
  static Map<String, String> get headers => {
    'X-Api-Key': metrolinkApiKey,
    'Accept': 'application/x-google-protobuf',
  };
  
  static Map<String, String> get headersWithoutAuth => {
    'Accept': 'application/x-google-protobuf',
  };
}