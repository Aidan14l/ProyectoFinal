import 'package:flutter/material.dart';
import 'news_screen.dart';
import 'videos_screen.dart';
import 'forum_screen.dart';

class CommunityMainScreen extends StatelessWidget {
  const CommunityMainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Comunidad y Contenido'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.newspaper), text: 'Noticias'),
              Tab(icon: Icon(Icons.play_circle_outline), text: 'Videos'),
              Tab(icon: Icon(Icons.forum_outlined), text: 'Foro'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            NewsScreen(),
            VideosScreen(),
            ForumScreen(),
          ],
        ),
      ),
    );
  }
}
