import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/media_controller.dart';
import '../../models/rss_models.dart';

class MediaProcessingWidget extends StatelessWidget {
  final dynamic entry;
  final MediaController mediaController;

  const MediaProcessingWidget({
    Key? key,
    required this.entry,
    required this.mediaController,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final videoUrl = 'https://www.youtube.com/watch?v=${entry.videoId}';

    return Dialog(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      entry.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildProcessingSection(),
              const SizedBox(height: 16),
              _buildChunksSection(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 8),
                  Obx(() => ElevatedButton(
                    onPressed: mediaController.isProcessing.value
                        ? null
                        : () => _startProcessing(videoUrl),
                    child: mediaController.isProcessing.value
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Process'),
                  )),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProcessingSection() {
    return Obx(() {
      if (mediaController.audioPath.value.isEmpty &&
          !mediaController.isProcessing.value) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Processing Status',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (mediaController.isProcessing.value)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mediaController.currentStep.value,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: mediaController.progress.value,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(mediaController.progress.value * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          if (mediaController.error.value.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                mediaController.error.value,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.red.shade900,
                ),
              ),
            ),
          if (mediaController.audioPath.value.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text(
                  'Audio: ${mediaController.audioPath.value.split('/').last}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
        ],
      );
    });
  }

  Widget _buildChunksSection() {
    return Obx(() {
      if (mediaController.chunks.isEmpty) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chunks (${mediaController.chunks.length})',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: ListView.builder(
              itemCount: mediaController.chunks.length,
              itemBuilder: (context, index) {
                final chunk = mediaController.chunks[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chunk ${index + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${chunk.startTime.toStringAsFixed(1)}s - ${chunk.endTime.toStringAsFixed(1)}s',
                          style: const TextStyle(fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          chunk.content,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    });
  }

  void _startProcessing(String videoUrl) {
    mediaController.processPipeline(videoUrl);
  }
}
