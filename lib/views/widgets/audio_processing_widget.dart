import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/audio_controller.dart';
import '../../models/rss_models.dart';

class AudioProcessingWidget extends StatefulWidget {
  final RssEntry entry;
  final AudioController audioController;

  const AudioProcessingWidget({
    Key? key,
    required this.entry,
    required this.audioController,
  }) : super(key: key);

  @override
  State<AudioProcessingWidget> createState() => _AudioProcessingWidgetState();
}

class _AudioProcessingWidgetState extends State<AudioProcessingWidget> {
  late String _selectedLanguage;
  var _downloadAudio = true.obs;
  var _chunkSeconds = 30.obs;
  var _overlapSeconds = 5.obs;

  @override
  void initState() {
    super.initState();
    _selectedLanguage = 'en';
  }

  @override
  Widget build(BuildContext context) {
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
                      widget.entry.title,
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
              _buildOptionsSection(),
              const SizedBox(height: 16),
              _buildProcessingSection(),
              const SizedBox(height: 16),
              _buildResultsSection(),
              const SizedBox(height: 16),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Options',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Obx(() => CheckboxListTile(
          title: const Text('Download Audio'),
          value: _downloadAudio.value,
          onChanged: (value) {
            _downloadAudio.value = value ?? true;
          },
        )),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Chunk Duration (seconds)'),
                  Obx(() => Slider(
                    value: _chunkSeconds.value.toDouble(),
                    min: 10,
                    max: 120,
                    divisions: 11,
                    label: '${_chunkSeconds.value}s',
                    onChanged: (value) {
                      _chunkSeconds.value = value.toInt();
                    },
                  )),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Overlap (seconds)'),
                  Obx(() => Slider(
                    value: _overlapSeconds.value.toDouble(),
                    min: 0,
                    max: 30,
                    divisions: 6,
                    label: '${_overlapSeconds.value}s',
                    onChanged: (value) {
                      _overlapSeconds.value = value.toInt();
                    },
                  )),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProcessingSection() {
    return Obx(() {
      if (!widget.audioController.isProcessing.value &&
          widget.audioController.metadata.value == null) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Processing Status',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (widget.audioController.isProcessing.value)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.audioController.currentStep.value,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: widget.audioController.progress.value,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(widget.audioController.progress.value * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          if (widget.audioController.error.value.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                widget.audioController.error.value,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.red.shade900,
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildResultsSection() {
    return Obx(() {
      if (widget.audioController.metadata.value == null) {
        return const SizedBox.shrink();
      }

      final metadata = widget.audioController.metadata.value!;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Results',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildMetadataCard(metadata),
          const SizedBox(height: 12),
          _buildSubtitlesCard(),
          const SizedBox(height: 12),
          _buildChunksCard(),
        ],
      );
    });
  }

  Widget _buildMetadataCard(Map<String, dynamic> metadata) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Metadata',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildMetadataRow('Duration', metadata['duration'] ?? 'N/A'),
            _buildMetadataRow('Views', metadata['viewCount'] ?? 'N/A'),
            _buildMetadataRow('Likes', metadata['likeCount'] ?? 'N/A'),
            _buildMetadataRow('Comments', metadata['commentCount'] ?? 'N/A'),
            _buildMetadataRow('Language', metadata['defaultLanguage'] ?? 'N/A'),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(
            value.toString(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitlesCard() {
    return Obx(() {
      if (widget.audioController.subtitles.isEmpty) {
        return const SizedBox.shrink();
      }

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Subtitles (${widget.audioController.subtitles.length})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: const Text('Export as SRT'),
                        onTap: () {
                          _exportSubtitles('srt');
                        },
                      ),
                      PopupMenuItem(
                        child: const Text('Export as VTT'),
                        onTap: () {
                          _exportSubtitles('vtt');
                        },
                      ),
                      PopupMenuItem(
                        child: const Text('Export as JSON'),
                        onTap: () {
                          _exportSubtitles('json');
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.builder(
                  itemCount: widget.audioController.subtitles.length,
                  itemBuilder: (context, index) {
                    final subtitle = widget.audioController.subtitles[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${subtitle['text']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildChunksCard() {
    return Obx(() {
      if (widget.audioController.chunks.isEmpty) {
        return const SizedBox.shrink();
      }

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chunks (${widget.audioController.chunks.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: ListView.builder(
                  itemCount: widget.audioController.chunks.length,
                  itemBuilder: (context, index) {
                    final chunk = widget.audioController.chunks[index];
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
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${chunk.startTime.toStringAsFixed(1)}s - ${chunk.endTime.toStringAsFixed(1)}s',
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              chunk.content,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        const SizedBox(width: 8),
        Obx(() => ElevatedButton(
          onPressed: widget.audioController.isProcessing.value
              ? null
              : () => _startProcessing(),
          child: widget.audioController.isProcessing.value
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Process'),
        )),
      ],
    );
  }

  void _startProcessing() {
    widget.audioController.processVideo(
      widget.entry.videoId,
      subtitleLanguage: _selectedLanguage,
      downloadAudio: _downloadAudio.value,
      chunkSeconds: _chunkSeconds.value,
      overlapSeconds: _overlapSeconds.value,
    );
  }

  void _exportSubtitles(String format) {
    String content;
    String filename;

    switch (format) {
      case 'srt':
        content = widget.audioController.exportSubtitlesAsSrt();
        filename = '${widget.entry.videoId}.srt';
        break;
      case 'vtt':
        content = widget.audioController.exportSubtitlesAsVtt();
        filename = '${widget.entry.videoId}.vtt';
        break;
      case 'json':
        content = widget.audioController.exportSubtitlesAsJson();
        filename = '${widget.entry.videoId}.json';
        break;
      default:
        return;
    }

    Get.snackbar(
      'Export',
      'Subtitles exported as $format\nFilename: $filename',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
