import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kenoverse/functionality/playlist_model.dart';
import 'package:kenoverse/functionality/firestore_service.dart';
import 'package:kenoverse/functionality/local_storage_service.dart';
import 'package:kenoverse/functionality/theme/theme_extensions.dart';
import 'package:kenoverse/functionality/theme/app_constants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kenoverse/screens/playlist_detail_screen.dart';
import 'package:kenoverse/screens/liked_songs_screen.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final User? currentUser = FirebaseAuth.instance.currentUser;

  void _showCreatePlaylistDialog() {
    if (currentUser == null) {
      // Create guest playlist locally
      Navigator.push(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (context) => _CreatePlaylistScreen(
            currentUser: null,
            firestoreService: null,
            localStorage: context.read<LocalStorageService>(),
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (context) => _CreatePlaylistScreen(
            currentUser: currentUser,
            firestoreService: _firestoreService,
            localStorage: null,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Playlists'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreatePlaylistDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: context.paddingMD,
            child: Card(
              child: ListTile(
                leading: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: context.radiusSM,
                  ),
                  child: const Icon(Icons.favorite, color: Colors.red),
                ),
                title: const Text('Liked Songs', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Your favorite tracks'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LikedSongsScreen(),
                    ),
                  );
                },
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: _buildPlaylistList(context),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaylistList(BuildContext context) {
    if (currentUser == null) {
      final localStorage = context.read<LocalStorageService>();
      final playlists = localStorage.getPlaylists();
      
      if (playlists.isEmpty) {
        return _buildEmptyState(context);
      }
      return _buildListView(context, playlists);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.getUserPlaylists(currentUser!.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(context);
        }

        var playlists = snapshot.data!.docs.map((doc) => Playlist.fromFirestore(doc)).toList();
        return _buildListView(context, playlists);
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('No playlists yet.'),
          context.gapMD,
          ElevatedButton(
            onPressed: _showCreatePlaylistDialog,
            child: const Text('Create Your First Playlist'),
          ),
        ],
      ),
    );
  }

  Widget _buildListView(BuildContext context, List<Playlist> playlists) {
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: playlists.length,
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return Padding(
          padding: context.paddingHorizontal(AppConstants.spacingMD),
          child: Card(
            child: ListTile(
              leading: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: context.colorScheme.primaryContainer,
                  borderRadius: context.radiusSM,
                ),
                child: const Icon(Icons.playlist_play),
              ),
              title: Text(playlist.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${playlist.songIds.length} songs'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PlaylistDetailScreen(playlist: playlist),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _CreatePlaylistScreen extends StatefulWidget {
  final User? currentUser;
  final FirestoreService? firestoreService;
  final LocalStorageService? localStorage;

  const _CreatePlaylistScreen({
    this.currentUser,
    this.firestoreService,
    this.localStorage,
  });

  @override
  State<_CreatePlaylistScreen> createState() => _CreatePlaylistScreenState();
}

class _CreatePlaylistScreenState extends State<_CreatePlaylistScreen> {
  final nameController = TextEditingController();
  final descController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Playlist'),
        actions: [
          TextButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                if (widget.currentUser != null) {
                  Playlist newPlaylist = Playlist(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    userId: widget.currentUser!.uid,
                    name: nameController.text,
                    description: descController.text,
                  );
                  await widget.firestoreService!.createPlaylist(newPlaylist);
                } else if (widget.localStorage != null) {
                  Playlist newPlaylist = Playlist(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    userId: 'guest',
                    name: nameController.text,
                    description: descController.text,
                  );
                  widget.localStorage!.savePlaylist(newPlaylist);
                }
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: context.paddingLG,
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Playlist Name',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            context.gapMD,
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description (Optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }
}
