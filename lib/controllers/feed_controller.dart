import 'package:get/get.dart';
import '../models/rss_models.dart';
import '../services/rss_loader.dart';
import '../services/youtube_loader.dart';

class FeedController extends GetxController {
  final feedUrl = RxString('');
  final isLoading = RxBool(false);
  final error = RxString('');
  final feed = Rx<RssFeed?>(null);
  final selectedEntry = Rx<RssEntry?>(null);

  Future<void> loadFeed(String url) async {
    try {
      isLoading.value = true;
      error.value = '';
      
      final rssFeed = await RssLoader.parseFeed(url);
      feed.value = rssFeed;
      feedUrl.value = url;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<Map<String, dynamic>> getVideoMetadata(String videoId) async {
    try {
      return await YoutubeLoader.getVideoMetadata(videoId);
    } catch (e) {
      error.value = e.toString();
      rethrow;
    }
  }

  void selectEntry(RssEntry entry) {
    selectedEntry.value = entry;
  }

  void clearSelection() {
    selectedEntry.value = null;
  }

  void clearFeed() {
    feed.value = null;
    feedUrl.value = '';
    selectedEntry.value = null;
    error.value = '';
  }
}
