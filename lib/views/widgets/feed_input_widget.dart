import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/feed_controller.dart';
import '../../services/youtube_channel_parser.dart';

class FeedInputWidget extends StatefulWidget {
  final FeedController feedController;

  const FeedInputWidget({
    Key? key,
    required this.feedController,
  }) : super(key: key);

  @override
  State<FeedInputWidget> createState() => _FeedInputWidgetState();
}

class _FeedInputWidgetState extends State<FeedInputWidget> {
  late TextEditingController _urlController;
  var _inputType = 'auto'.obs; // auto, rss, channel

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey.shade100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YouTube Channel or RSS Feed',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    hintText: 'Enter YouTube channel URL or RSS feed URL',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Obx(() => ElevatedButton(
                onPressed: widget.feedController.isLoading.value
                    ? null
                    : () => _loadFeed(),
                child: widget.feedController.isLoading.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Load'),
              )),
            ],
          ),
          const SizedBox(height: 12),
          Obx(() => Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Auto Detect'),
                      selected: _inputType.value == 'auto',
                      onSelected: (selected) {
                        _inputType.value = 'auto';
                      },
                    ),
                    FilterChip(
                      label: const Text('Channel Link'),
                      selected: _inputType.value == 'channel',
                      onSelected: (selected) {
                        _inputType.value = 'channel';
                      },
                    ),
                    FilterChip(
                      label: const Text('RSS Feed'),
                      selected: _inputType.value == 'rss',
                      onSelected: (selected) {
                        _inputType.value = 'rss';
                      },
                    ),
                  ],
                ),
              ),
            ],
          )),
          const SizedBox(height: 12),
          _buildExampleUrls(),
        ],
      ),
    );
  }

  void _loadFeed() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      Get.snackbar(
        'Error',
        'Please enter a valid URL',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      String feedUrl = url;

      // 自动检测或根据选择的类型处理
      if (_inputType.value == 'auto' || _inputType.value == 'channel') {
        if (YoutubeChannelParser.isChannelUrl(url)) {
          // 是频道链接，需要转换为 RSS URL
          final channelId = YoutubeChannelParser.extractChannelId(url);
          feedUrl = YoutubeChannelParser.generateRssFeedUrl(channelId);
        }
      }

      // 验证 URL
      if (!YoutubeChannelParser.isValidYoutubeUrl(feedUrl)) {
        Get.snackbar(
          'Error',
          'Invalid YouTube URL',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      widget.feedController.loadFeed(feedUrl);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to process URL: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Widget _buildExampleUrls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Example URLs:',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            _buildExampleChip(
              'TED Talks (Channel)',
              'https://www.youtube.com/c/TED',
            ),
            _buildExampleChip(
              'Kurzgesagt (Channel)',
              'https://www.youtube.com/c/Kurzgesagt',
            ),
            _buildExampleChip(
              'TED Talks (RSS)',
              'https://www.youtube.com/feeds/videos.xml?channel_id=UCAuUUnT045iQcfqNcggglxQ',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExampleChip(String label, String url) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: () {
        _urlController.text = url;
        _loadFeed();
      },
    );
  }
}
