import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/note_model.dart';
import '../../../services/subscription_service.dart';
import 'pod_view.dart';

class RssProfileView extends StatefulWidget {
  final Note note;

  const RssProfileView({super.key, required this.note});

  @override
  State<RssProfileView> createState() => _RssProfileViewState();
}

class _RssProfileViewState extends State<RssProfileView> {
  Map<String, dynamic>? _metadata;
  bool _isLoading = true;
  final subService = Get.find<SubscriptionService>();

  @override
  void initState() {
    super.initState();
    _loadMetadata();
  }

  Future<void> _loadMetadata() async {
    try {
      final jsonStr = await rootBundle.loadString(
        'lib/app/data/${widget.note.dataId}/metadata.json',
      );
      setState(() {
        _metadata = jsonDecode(jsonStr)['metadata'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _toggleSubscribe() {
    final isSubscribed = subService.isSubscribed(widget.note.dataId);
    if (!isSubscribed) {
      final title = _metadata?['title'] ?? '';
      final channel = _metadata?['channel'] ?? _metadata?['uploader'] ?? 'Unknown';
      subService.subscribe(
        dataId: widget.note.dataId,
        title: title,
        channel: channel,
        cardColor: widget.note.cardColor,
        pattern: widget.note.pattern,
      );
      HapticFeedback.mediumImpact();
      Get.snackbar('已订阅', '订阅成功',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade400,
          colorText: Colors.white,
          duration: const Duration(seconds: 1));
    } else {
      subService.unsubscribe(widget.note.dataId);
      HapticFeedback.lightImpact();
    }
  }

  void _share() {
    final title = _metadata?['title'] ?? '';
    final channel = _metadata?['channel'] ?? _metadata?['uploader'] ?? '';
    final url = _metadata?['webpage_url'] ?? _metadata?['channel_url'] ?? '';
    
    String shareText = '$title\n\n';
    if (widget.note.text.isNotEmpty) {
      shareText += '📝 ${widget.note.text}\n\n';
    }
    shareText += '🎙️ $channel';
    if (url.isNotEmpty) {
      shareText += '\n🔗 $url';
    }
    
    Share.share(shareText, subject: title);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5CC)))
            : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (_metadata == null) {
      return const Center(
        child: Text('Failed to load', style: TextStyle(color: Colors.white54)),
      );
    }

    final title = _metadata!['title'] ?? '';
    final channel = _metadata!['channel'] ?? _metadata!['uploader'] ?? '';
    final description = _metadata!['description'] ?? '';
    final channelUrl = _metadata!['channel_url'] ?? '';
    final socialLinks = _extractSocialLinks(description);

    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 笔记卡片
                if (widget.note.text.isNotEmpty) _buildNoteCard(),
                const SizedBox(height: 16),
                // 频道信息卡片
                _buildChannelCard(channel, title),
                const SizedBox(height: 12),
                // 操作按钮
                _buildActionButtons(),
                const SizedBox(height: 12),
                // 社交链接
                if (channelUrl.isNotEmpty || socialLinks.isNotEmpty)
                  _buildLinksCard(channelUrl, socialLinks),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.white),
            onPressed: _share,
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            widget.note.cardColor.withOpacity(0.8),
            widget.note.cardColor.withOpacity(0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_quote, color: Colors.white.withOpacity(0.7), size: 20),
              const SizedBox(width: 8),
              Text(
                'Your Note',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.note.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelCard(String channel, String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 频道头像和名称
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: widget.note.cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.podcasts, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Podcast',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 标题
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Obx(() {
      final isSubscribed = subService.isSubscribed(widget.note.dataId);
      return Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _toggleSubscribe,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: isSubscribed ? const Color(0xFF2A2A2A) : const Color(0xFF00E5CC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isSubscribed ? Icons.check : Icons.rss_feed,
                      color: isSubscribed ? Colors.white54 : Colors.black,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isSubscribed ? 'Subscribed' : 'Subscribe',
                      style: TextStyle(
                        color: isSubscribed ? Colors.white54 : Colors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _share,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A2A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.share, color: Colors.white70, size: 20),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildLinksCard(String channelUrl, Map<String, String> socialLinks) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Links',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (channelUrl.isNotEmpty)
                _buildLinkChip(Icons.play_circle_outline, 'YouTube', channelUrl),
              ...socialLinks.entries.map((e) => _buildLinkChip(
                    _getSocialIcon(e.key),
                    e.key,
                    e.value,
                  )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLinkChip(IconData icon, String label, String url) {
    return GestureDetector(
      onTap: () => _launchUrl(url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, String> _extractSocialLinks(String description) {
    final links = <String, String>{};
    final xMatch = RegExp(r'X:\s*(https?://[^\s\n]+)').firstMatch(description);
    if (xMatch != null) links['X'] = xMatch.group(1)!;
    final linkedinMatch = RegExp(r'LinkedIn:\s*(https?://[^\s\n]+)').firstMatch(description);
    if (linkedinMatch != null) links['LinkedIn'] = linkedinMatch.group(1)!;
    final newsletterMatch = RegExp(r'Newsletter:\s*(https?://[^\s\n]+)').firstMatch(description);
    if (newsletterMatch != null) links['Newsletter'] = newsletterMatch.group(1)!;
    return links;
  }

  IconData _getSocialIcon(String platform) {
    switch (platform.toLowerCase()) {
      case 'x':
        return Icons.alternate_email;
      case 'linkedin':
        return Icons.work_outline;
      case 'newsletter':
        return Icons.mail_outline;
      default:
        return Icons.link;
    }
  }
}
