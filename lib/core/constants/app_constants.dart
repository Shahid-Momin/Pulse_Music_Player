class AppConstants {
  AppConstants._();

  static const appName = 'Pulse';
  static const attribution = 'Previews provided courtesy of iTunes';
  static const previewUnavailable = 'Preview unavailable';
  static const heroTag = 'now-playing-artwork';

  // Search / API
  static const searchDebounce = Duration(milliseconds: 400);
  static const searchLimit = 25;
  static const maxRecentSearches = 5;
  static const requestTimeout = Duration(seconds: 10);
  static const maxCallsPerMinute = 20;
  static const cacheTtl = Duration(minutes: 10);
  static const rateLimitBackoff = Duration(minutes: 1);

  // Playback
  static const previewDuration = Duration(seconds: 30);

  // Discover sections (only two API calls per load).
  static const featuredTerm = 'arijit singh';
  static const popularTerm = 'top hits';
}
