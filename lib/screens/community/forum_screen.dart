import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/forum_model.dart';
import '../../services/forum_service.dart';

class ForumScreen extends StatefulWidget {
  const ForumScreen({super.key});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  final ForumService _forumService = ForumService();
  List<ForumPostModel> _posts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  Future<void> _fetchPosts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _forumService.getForumPosts();
      setState(() {
        _posts = list;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _createPostModal() {
    final titleCtrl = TextEditingController();
    final questionCtrl = TextEditingController();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Nueva Pregunta en el Foro',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Título de la Pregunta',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: questionCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Detalle o Consulta',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (titleCtrl.text.trim().isEmpty || questionCtrl.text.trim().isEmpty) return;
                        setModalState(() => isSaving = true);
                        try {
                          await _forumService.createPost(
                            title: titleCtrl.text.trim(),
                            question: questionCtrl.text.trim(),
                          );
                          if (mounted) {
                            Navigator.pop(ctx);
                            _fetchPosts();
                          }
                        } catch (e) {
                          setModalState(() => isSaving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('PUBLICAR PREGUNTA'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _openPostDetail(ForumPostModel post) {
    final replyCtrl = TextEditingController();
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          builder: (_, scrollController) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(post.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('Por: ${post.authorName} | ${dateFormat.format(post.createdAt)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 8),
                Text(post.question, style: const TextStyle(fontSize: 15)),
                const Divider(height: 24),
                const Text('Respuestas:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Expanded(
                  child: post.answers.isEmpty
                      ? const Center(child: Text('Sé el primero en responder.'))
                      : ListView.builder(
                          controller: scrollController,
                          itemCount: post.answers.length,
                          itemBuilder: (c, idx) {
                            final ans = post.answers[idx];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ans.authorName,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text(ans.answer),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: replyCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Escribe tu respuesta...',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.send, color: Colors.blueAccent),
                      onPressed: () async {
                        if (replyCtrl.text.trim().isEmpty) return;
                        try {
                          await _forumService.replyPost(
                            postId: post.id,
                            answer: replyCtrl.text.trim(),
                          );
                          if (mounted) {
                            Navigator.pop(ctx);
                            _fetchPosts();
                          }
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Error: $_error', textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _fetchPosts,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                )
              : _posts.isEmpty
                  ? const Center(child: Text('No hay preguntas en el foro.'))
                  : RefreshIndicator(
                      onRefresh: _fetchPosts,
                      child: ListView.builder(
                        itemCount: _posts.length,
                        padding: const EdgeInsets.all(12),
                        itemBuilder: (ctx, idx) {
                          final post = _posts[idx];
                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${post.question}\nPor: ${post.authorName} - ${dateFormat.format(post.createdAt)}'),
                              isThreeLine: true,
                              trailing: Chip(
                                avatar: const Icon(Icons.chat_bubble_outline, size: 16),
                                label: Text('${post.answers.length}'),
                              ),
                              onTap: () => _openPostDetail(post),
                            ),
                          );
                        },
                      ),
                    ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createPostModal,
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_comment),
      ),
    );
  }
}
