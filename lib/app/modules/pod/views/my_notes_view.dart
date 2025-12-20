import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../services/note_service.dart';
import '../../../services/subscription_service.dart';
import '../../../models/note_model.dart';
import 'pod_view.dart';
import 'rss_profile_view.dart';

class MyNotesView extends StatefulWidget {
  const MyNotesView({super.key});

  @override
  State<MyNotesView> createState() => _MyNotesViewState();
}

class _MyNotesViewState extends State<MyNotesView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final noteService = Get.find<NoteService>();
  final subService = Get.find<SubscriptionService>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabs(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildNotesTab(),
                  _buildSubscriptionsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Get.back(),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: ClipOval(
              child: Image.asset(
                'ava.jpg',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.purple.shade400, Colors.blue.shade400],
                      ),
                    ),
                    child: const Icon(Icons.person, color: Colors.white, size: 40),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Yulian9',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(25),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
        ),
        labelColor: Colors.black,
        unselectedLabelColor: Colors.white70,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        tabs: [
          Tab(
            child: Obx(() => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.bookmark, size: 18),
                const SizedBox(width: 6),
                Text('Notes (${noteService.notes.length})'),
              ],
            )),
          ),
          Tab(
            child: Obx(() => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.rss_feed, size: 18),
                const SizedBox(width: 6),
                Text('Subscriptions (${subService.subscriptions.length})'),
              ],
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesTab() {
    return Obx(() {
      if (noteService.notes.isEmpty) {
        return _buildEmptyState(
          icon: Icons.bookmark_border,
          title: 'No notes yet',
          subtitle: 'Long press any text while playing to save it as a note',
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: noteService.notes.length,
        itemBuilder: (context, index) {
          final note = noteService.notes[index];
          return _NoteCard(
            note: note,
            onTap: () => Get.to(() => RssProfileView(note: note)),
            onDelete: () => _confirmDelete(context, () => noteService.removeNote(note.id)),
          );
        },
      );
    });
  }

  Widget _buildSubscriptionsTab() {
    return Obx(() {
      if (subService.subscriptions.isEmpty) {
        return _buildEmptyState(
          icon: Icons.rss_feed,
          title: 'No subscriptions yet',
          subtitle: 'Subscribe to RSS feeds from the player page',
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: subService.subscriptions.length,
        itemBuilder: (context, index) {
          final sub = subService.subscriptions[index];
          return _SubscriptionCard(
            subscription: sub,
            onTap: () => _openSubscription(sub),
            onUnsubscribe: () => _confirmUnsubscribe(context, sub),
          );
        },
      );
    });
  }

  void _openSubscription(Subscription sub) {
    // 创建一个临时 Note 用于导航到 RssProfileView
    final tempNote = Note(
      id: 'temp',
      text: '',
      chapterTitle: sub.title,
      cardColor: sub.cardColor,
      pattern: sub.pattern,
      createdAt: DateTime.now(),
      dataId: sub.dataId,
    );
    Get.to(() => RssProfileView(note: tempNote));
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Colors.white24),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(color: Colors.white70, fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white38, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () { Navigator.pop(ctx); onConfirm(); },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _confirmUnsubscribe(BuildContext context, Subscription sub) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unsubscribe'),
        content: Text('Unsubscribe from "${sub.channel}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () { Navigator.pop(ctx); subService.unsubscribe(sub.dataId); },
            child: const Text('Unsubscribe', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _NoteCard({required this.note, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  color: note.cardColor,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: PatternPainter(note.cardColor, note.pattern),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          note.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onDelete,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black38,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.close, color: Colors.white70, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  final Subscription subscription;
  final VoidCallback onTap;
  final VoidCallback onUnsubscribe;

  const _SubscriptionCard({
    required this.subscription,
    required this.onTap,
    required this.onUnsubscribe,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  color: subscription.cardColor,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: PatternPainter(subscription.cardColor, subscription.pattern),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.podcasts, color: Colors.white70, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    subscription.channel,
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              subscription.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onUnsubscribe,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black38,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.close, color: Colors.white70, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
