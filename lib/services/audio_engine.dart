abstract class AudioEngine {
  Stream<bool> get playingStream;
  Stream<Duration> get positionStream;


  Stream<void> get completedStream;


  Future<Duration?> load(String url);


  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> dispose();
}
