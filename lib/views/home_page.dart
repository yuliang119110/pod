import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feed_controller.dart';
import '../controllers/audio_controller.dart';
import 'widgets/feed_input_widget.dart';
import 'widgets/feed_list_widget.dart';
import 'widgets/audio_processing_widget.dart';

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final feedController = Get.put(FeedController());
    final audioController = Get.put(AudioController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('YouTube Audio Processor'),
        elevation: 0,
        actions: [
          Obx(() {
            final stats = audioController.getCacheStats();
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Cache: ${stats['videos']} videos',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            );
          }),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // RSS 输入框
            FeedInputWidget(feedController: feedController),
            
            // 视频列表
            Obx(() {
              if (feedController.feed.value == null) {
                return const SizedBox.shrink();
              }
              return FeedListWidget(
                feed: feedController.feed.value!,
                onSelectEntry: (entry) {
                  feedController.selectEntry(entry);
                  _showAudioProcessingDialog(
                    context,
                    entry,
                    audioController,
                  );
                },
              );
            }),

            // 错误提示
            Obx(() {
              if (feedController.error.value.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    feedController.error.value,
                    style: TextStyle(color: Colors.red.shade900),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showAudioProcessingDialog(
    BuildContext context,
    dynamic entry,
    AudioController audioController,
  ) {
    showDialog(
      context: context,
      builder: (context) => AudioProcessingWidget(
        entry: entry,
        audioController: audioController,
      ),
    );
  }
}
