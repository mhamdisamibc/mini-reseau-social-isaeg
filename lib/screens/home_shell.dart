import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/app_user.dart';
import '../models/friend_request.dart';
import '../models/post.dart';
import '../providers/auth_provider.dart';
import '../providers/friends_provider.dart';
import '../providers/posts_provider.dart';
import '../routes/app_routes.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  String? _lastBoundUid;
  String _lastFeedSignature = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.watch<AuthProvider>().currentUser?.uid;
    final friendIds = context.watch<FriendsProvider>().friendIds;

    if (uid != _lastBoundUid) {
      _lastBoundUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<FriendsProvider>().bindUser(uid);
      });
    }

    final sortedFriends = [...friendIds]..sort();
    final signature = '$uid|${sortedFriends.join(',')}';
    if (uid != null && uid.isNotEmpty && signature != _lastFeedSignature) {
      _lastFeedSignature = signature;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<PostsProvider>().loadFeed(
          currentUserId: uid,
          friendIds: friendIds,
          refresh: true,
        );
      });
    }
  }

  Future<void> _refreshFeed() async {
    final uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    final friendIds = context.read<FriendsProvider>().friendIds;
    await context.read<PostsProvider>().loadFeed(
      currentUserId: uid,
      friendIds: friendIds,
      refresh: true,
    );
  }

  String get _appBarTitle {
    switch (_currentIndex) {
      case 1:
        return 'Explorer & Amis';
      case 2:
        return 'Mon Profil';
      default:
        return 'ISAEG Mini Réseau';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final currentUserId = user?.uid ?? '';
    final currentUserName = (user?.nom.isNotEmpty == true)
        ? user!.nom
        : (user?.email ?? 'Étudiant ISAEG');

    final tabs = <Widget>[
      _FeedTab(
        currentUserId: currentUserId,
        currentUserName: currentUserName,
        onRefresh: _refreshFeed,
      ),
      _FriendsTab(currentUserId: currentUserId),
      _ProfileTab(
        user: user,
        onSignOut: () => auth.signOut(),
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        title: Text(
          _appBarTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (_currentIndex == 1)
            IconButton(
              tooltip: 'Actualiser les membres',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () =>
                  context.read<FriendsProvider>().refreshDiscoverableUsers(),
            ),
          if (_currentIndex == 2)
            IconButton(
              tooltip: 'Déconnexion',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => auth.signOut(),
            ),
        ],
      ),
      body: tabs[_currentIndex],
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
        tooltip: 'Nouveau post',
        onPressed: () => Navigator.pushNamed(context, AppRoutes.createPost),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Publier'),
      )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        elevation: 4,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 1) {
            context.read<FriendsProvider>().refreshDiscoverableUsers();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Fil',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.person_search_rounded),
            label: 'Amis',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

Widget _buildUserAvatar({
  required BuildContext context,
  required String label,
  String? photoUrl,
  double radius = 18,
  double fontSize = 14,
}) {
  final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;
  final initial = label.trim().isNotEmpty ? label.trim()[0].toUpperCase() : '?';

  return CircleAvatar(
    radius: radius,
    backgroundColor:
    Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
    backgroundImage: hasPhoto ? NetworkImage(photoUrl.trim()) : null,
    onBackgroundImageError: hasPhoto ? (_, __) {} : null,
    child: hasPhoto
        ? null
        : Text(
      initial,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class _FeedTab extends StatelessWidget {
  final String currentUserId;
  final String currentUserName;
  final Future<void> Function() onRefresh;

  const _FeedTab({
    required this.currentUserId,
    required this.currentUserName,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.watch<PostsProvider>();
    final posts = postsProvider.feedPosts;

    if (postsProvider.isLoading && posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (postsProvider.errorMessage != null && posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 80),
            Icon(
              Icons.wifi_off_rounded,
              size: 52,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              postsProvider.errorMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Center(
              child: FilledButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Réessayer'),
              ),
            ),
          ],
        ),
      );
    }

    if (posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 90),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Icon(
                Icons.dynamic_feed_rounded,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Votre fil est encore calme',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajoutez des amis depuis l\'onglet Amis ou appuyez sur Publier pour partager votre première photo.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return _PostCard(
            post: post,
            currentUserId: currentUserId,
            currentUserName: currentUserName,
          );
        },
      ),
    );
  }
}

class _PostCard extends StatefulWidget {
  final Post post;
  final String currentUserId;
  final String currentUserName;

  const _PostCard({
    required this.post,
    required this.currentUserId,
    required this.currentUserName,
  });

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  bool? _optimisticLiked;
  int _optimisticDelta = 0;
  bool _isTogglingLike = false;
  int _currentImageIndex = 0;

  Future<void> _handleToggleLike() async {
    if (widget.currentUserId.isEmpty || _isTogglingLike) return;
    final postsProvider = context.read<PostsProvider>();

    final currentlyLiked = _optimisticLiked ?? false;
    setState(() {
      _isTogglingLike = true;
      _optimisticLiked = !currentlyLiked;
      _optimisticDelta += !currentlyLiked ? 1 : -1;
    });

    try {
      await postsProvider.toggleLike(
        postId: widget.post.id,
        userId: widget.currentUserId,
      );
      if (mounted && postsProvider.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(postsProvider.errorMessage!),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTogglingLike = false);
      }
    }
  }

  void _openCommentsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _CommentsBottomSheet(
        postId: widget.post.id,
        currentUserId: widget.currentUserId,
        currentUserName: widget.currentUserName,
      ),
    );
  }

  AppUser? _resolveAuthorUser(BuildContext context) {
    final uid = widget.post.auteurId;
    final authUser = context.read<AuthProvider>().currentUser;
    if (authUser != null && authUser.uid == uid) {
      return authUser;
    }
    final friends = context.read<FriendsProvider>();
    for (final u in [...friends.friends, ...friends.discoverableUsers]) {
      if (u.uid == uid) return u;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.read<PostsProvider>();
    final authorUser = _resolveAuthorUser(context);
    final authorName = (authorUser != null && authorUser.nom.isNotEmpty)
        ? authorUser.nom
        : (widget.post.auteurId.length > 10
        ? 'Membre • ${widget.post.auteurId.substring(0, 6)}'
        : widget.post.auteurId);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                _buildUserAvatar(
                  context: context,
                  label: authorName,
                  photoUrl: authorUser?.photoUrl,
                  radius: 18,
                  fontSize: 14,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      if (widget.post.createdAt != null)
                        Text(
                          '${widget.post.createdAt!.day.toString().padLeft(2, '0')}/${widget.post.createdAt!.month.toString().padLeft(2, '0')} • ${widget.post.createdAt!.hour.toString().padLeft(2, '0')}:${widget.post.createdAt!.minute.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.post.texte.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Text(
                widget.post.texte,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.4,
                  fontSize: 14.5,
                ),
              ),
            ),
          if (widget.post.photosUrls.isNotEmpty) ...[
            SizedBox(
              height: 300,
              child: PageView.builder(
                itemCount: widget.post.photosUrls.length,
                onPageChanged: (idx) =>
                    setState(() => _currentImageIndex = idx),
                itemBuilder: (_, idx) {
                  final url = widget.post.photosUrls[idx];
                  return Image.network(
                    url,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: Colors.grey.shade100,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_outlined, size: 32),
                          SizedBox(height: 4),
                          Text('Image indisponible'),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (widget.post.photosUrls.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    widget.post.photosUrls.length,
                        (idx) => Container(
                      width: _currentImageIndex == idx ? 14 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: _currentImageIndex == idx
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
              ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 12, 8),
            child: StreamBuilder<bool>(
              stream: widget.currentUserId.isEmpty
                  ? Stream.value(false)
                  : postsProvider.watchIsPostLiked(
                postId: widget.post.id,
                userId: widget.currentUserId,
              ),
              builder: (context, snapshot) {
                final streamLiked = snapshot.data ?? false;
                final isLiked = _optimisticLiked ?? streamLiked;
                final displayCount =
                (widget.post.nbJaime + _optimisticDelta).clamp(0, 999999);

                return Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isLiked ? Colors.redAccent : Colors.grey.shade800,
                      ),
                      onPressed:
                      widget.currentUserId.isEmpty ? null : _handleToggleLike,
                    ),
                    Text(
                      '$displayCount',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: Colors.grey.shade800,
                      ),
                      onPressed: _openCommentsSheet,
                    ),
                    Text(
                      '${widget.post.nbCommentaires}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentsBottomSheet extends StatefulWidget {
  final String postId;
  final String currentUserId;
  final String currentUserName;

  const _CommentsBottomSheet({
    required this.postId,
    required this.currentUserId,
    required this.currentUserName,
  });

  @override
  State<_CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<_CommentsBottomSheet> {
  final _commentController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || widget.currentUserId.isEmpty || _isSending) return;

    if (text.length > AppConstants.maxCommentLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Maximum ${AppConstants.maxCommentLength} caractères.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSending = true);
    final ok = await context.read<PostsProvider>().addComment(
      postId: widget.postId,
      auteurId: widget.currentUserId,
      auteurNom: widget.currentUserName,
      texte: text,
    );
    if (!mounted) return;
    setState(() => _isSending = false);

    if (ok) {
      _commentController.clear();
    } else {
      final err = context.read<PostsProvider>().errorMessage ??
          'Impossible d\'ajouter le commentaire.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppTheme.errorRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.read<PostsProvider>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.58,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                children: [
                  Text(
                    'Commentaires',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(height: 1),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: postsProvider.watchComments(widget.postId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Erreur de chargement des commentaires.',
                          style: TextStyle(color: AppTheme.errorRed),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data?.docs ?? const [];
                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          'Aucun commentaire pour le moment.',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      );
                    }
                    return ListView.separated(
                      itemCount: docs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final data =
                            docs[index].data() as Map<String, dynamic>? ?? {};
                        final author =
                        (data['auteurNom'] as String?)?.trim().isNotEmpty ==
                            true
                            ? data['auteurNom'] as String
                            : (data['auteurId'] as String? ?? 'Membre');
                        final commentText =
                        (data['texte'] as String? ?? '').trim();

                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          leading: _buildUserAvatar(
                            context: context,
                            label: author,
                            radius: 16,
                            fontSize: 12,
                          ),
                          title: Text(
                            author,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(commentText),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendComment(),
                      decoration: InputDecoration(
                        hintText: 'Ajouter un commentaire...',
                        filled: true,
                        fillColor: const Color(0xFFF4F6FA),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSending ? null : _sendComment,
                    icon: _isSending
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendsTab extends StatefulWidget {
  final String currentUserId;

  const _FriendsTab({required this.currentUserId});

  @override
  State<_FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends State<_FriendsTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _resolveUserLabel(
      String uid,
      Map<String, AppUser> usersById,
      ) {
    final user = usersById[uid];
    if (user != null) {
      if (user.nom.trim().isNotEmpty) return user.nom.trim();
      if (user.email.trim().isNotEmpty) return user.email.trim();
    }
    return uid.length > 10 ? '${uid.substring(0, 8)}...' : uid;
  }

  @override
  Widget build(BuildContext context) {
    final friendsProvider = context.watch<FriendsProvider>();
    final currentUser = context.watch<AuthProvider>().currentUser;

    final usersById = <String, AppUser>{
      if (currentUser != null) currentUser.uid: currentUser,
      for (final u in friendsProvider.discoverableUsers) u.uid: u,
      for (final f in friendsProvider.friends) f.uid: f,
    };

    final friendIdsSet = friendsProvider.friendIds.toSet();
    final pendingOutSet = friendsProvider.outgoingRequests
        .map((r) => r.receveurId)
        .toSet();
    final incomingBySender = <String, FriendRequest>{
      for (final req in friendsProvider.incomingRequests) req.demandeurId: req,
    };

    final discoverable = friendsProvider.filteredDiscoverableUsers;

    return RefreshIndicator(
      onRefresh: () => friendsProvider.refreshDiscoverableUsers(),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          TextField(
            controller: _searchController,
            onChanged: friendsProvider.setSearchQuery,
            decoration: InputDecoration(
              hintText: 'Rechercher un étudiant (nom, email, bio)...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                icon: const Icon(Icons.clear_rounded),
                onPressed: () {
                  _searchController.clear();
                  friendsProvider.setSearchQuery('');
                },
              ),
            ),
          ),
          if (friendsProvider.errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              friendsProvider.errorMessage!,
              style: TextStyle(color: AppTheme.errorRed),
            ),
          ],
          if (friendsProvider.incomingRequests.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Demandes reçues (${friendsProvider.incomingRequests.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...friendsProvider.incomingRequests.map((req) {
              final senderUser = usersById[req.demandeurId];
              final senderLabel = _resolveUserLabel(req.demandeurId, usersById);
              final senderEmail = senderUser?.email;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      _buildUserAvatar(
                        context: context,
                        label: senderLabel,
                        photoUrl: senderUser?.photoUrl,
                        radius: 20,
                        fontSize: 15,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              senderLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (senderEmail != null &&
                                senderEmail.isNotEmpty &&
                                senderEmail != senderLabel)
                              Text(
                                senderEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: friendsProvider.isLoading
                            ? null
                            : () => friendsProvider.acceptRequest(req),
                        child: const Text('Accepter'),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: friendsProvider.isLoading
                            ? null
                            : () => friendsProvider.declineRequest(req.id),
                        child: const Text('Refuser'),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                'Découvrir des membres',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (friendsProvider.isLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (discoverable.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                friendsProvider.searchQuery.trim().isNotEmpty
                    ? 'Aucun membre trouvé pour "${friendsProvider.searchQuery.trim()}".'
                    : 'Aucun autre membre inscrit pour le moment. Créez un second compte pour tester les invitations.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            )
          else
            ...discoverable.map((AppUser member) {
              final isFriend = friendIdsSet.contains(member.uid);
              final isPendingOut = pendingOutSet.contains(member.uid);
              final incomingReq = incomingBySender[member.uid];
              final memberLabel =
              member.nom.isNotEmpty ? member.nom : member.email;

              Widget actionWidget;
              if (isFriend) {
                actionWidget = const Chip(
                  label: Text('Ami'),
                  avatar: Icon(Icons.check_rounded, size: 16),
                );
              } else if (incomingReq != null) {
                actionWidget = FilledButton(
                  onPressed: friendsProvider.isLoading
                      ? null
                      : () => friendsProvider.acceptRequest(incomingReq),
                  child: const Text('Accepter'),
                );
              } else if (isPendingOut) {
                actionWidget = const OutlinedButton(
                  onPressed: null,
                  child: Text('En attente'),
                );
              } else {
                actionWidget = FilledButton.icon(
                  onPressed: friendsProvider.isLoading
                      ? null
                      : () => friendsProvider.sendRequest(member.uid),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Ajouter'),
                );
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  leading: _buildUserAvatar(
                    context: context,
                    label: memberLabel,
                    photoUrl: member.photoUrl,
                    radius: 20,
                    fontSize: 15,
                  ),
                  title: Text(
                    memberLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    member.bio.isNotEmpty ? member.bio : member.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: actionWidget,
                ),
              );
            }),
          const SizedBox(height: 18),
          Text(
            'Mes amis (${friendsProvider.friends.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (friendsProvider.friends.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Vous n\'avez pas encore d\'amis ajoutés.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            )
          else
            ...friendsProvider.friends.map((friend) {
              final friendLabel =
              friend.nom.isNotEmpty ? friend.nom : friend.email;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  leading: _buildUserAvatar(
                    context: context,
                    label: friendLabel,
                    photoUrl: friend.photoUrl,
                    radius: 20,
                    fontSize: 15,
                  ),
                  title: Text(
                    friendLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    friend.bio.isNotEmpty ? friend.bio : friend.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    Icons.verified_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatefulWidget {
  final AppUser? user;
  final VoidCallback onSignOut;

  const _ProfileTab({
    required this.user,
    required this.onSignOut,
  });

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  final _picker = ImagePicker();
  bool _isUpdatingPhoto = false;

  Future<void> _pickAndUploadAvatar(AppUser currentUser) async {
    if (_isUpdatingPhoto) return;

    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _isUpdatingPhoto = true);
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    final ok = await authProvider.updateProfile(
      nom: currentUser.nom,
      bio: currentUser.bio,
      newAvatarFile: File(picked.path),
    );

    if (!mounted) return;
    setState(() => _isUpdatingPhoto = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Photo de profil mise à jour.'
              : (authProvider.errorMessage ??
              'Impossible de mettre à jour la photo.'),
        ),
        backgroundColor: ok ? AppTheme.successGreen : AppTheme.errorRed,
      ),
    );
  }

  Future<void> _removeAvatar(AppUser currentUser) async {
    if (_isUpdatingPhoto) return;

    setState(() => _isUpdatingPhoto = true);
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    final ok = await authProvider.updateProfile(
      nom: currentUser.nom,
      bio: currentUser.bio,
      clearPhoto: true,
    );

    if (!mounted) return;
    setState(() => _isUpdatingPhoto = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Photo de profil supprimée.'
              : (authProvider.errorMessage ??
              'Impossible de supprimer la photo.'),
        ),
        backgroundColor: ok ? AppTheme.successGreen : AppTheme.errorRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = widget.user;
    if (currentUser == null) {
      return const Center(child: Text('Aucun utilisateur connecté.'));
    }

    final postsProvider = context.read<PostsProvider>();
    final displayName =
    currentUser.nom.isNotEmpty ? currentUser.nom : 'Étudiant ISAEG';
    final hasPhoto =
        currentUser.photoUrl != null && currentUser.photoUrl!.trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
              ),
            ],
          ),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  _buildUserAvatar(
                    context: context,
                    label: displayName,
                    photoUrl: currentUser.photoUrl,
                    radius: 42,
                    fontSize: 28,
                  ),
                  Material(
                    color: Theme.of(context).colorScheme.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isUpdatingPhoto
                          ? null
                          : () => _pickAndUploadAvatar(currentUser),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: _isUpdatingPhoto
                            ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Icon(
                          Icons.camera_alt_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                displayName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                currentUser.email,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              if (currentUser.bio.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  currentUser.bio,
                  textAlign: TextAlign.center,
                  style: const TextStyle(height: 1.35),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _isUpdatingPhoto
                        ? null
                        : () => _pickAndUploadAvatar(currentUser),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(
                      hasPhoto ? 'Changer la photo' : 'Ajouter une photo',
                    ),
                  ),
                  if (hasPhoto)
                    OutlinedButton.icon(
                      onPressed: _isUpdatingPhoto
                          ? null
                          : () => _removeAvatar(currentUser),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Supprimer'),
                    ),
                  OutlinedButton.icon(
                    onPressed: widget.onSignOut,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Se déconnecter'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Mes publications',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<Post>>(
          stream: postsProvider.watchUserPosts(currentUser.uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final myPosts = snapshot.data ?? const [];
            if (myPosts.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'Aucune publication pour le moment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              );
            }
            return Column(
              children: myPosts
                  .map(
                    (p) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ListTile(
                    leading: p.photosUrls.isNotEmpty
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        p.photosUrls.first,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const Icon(Icons.image_outlined),
                      ),
                    )
                        : const CircleAvatar(
                      child: Icon(Icons.article_outlined),
                    ),
                    title: Text(
                      p.texte.isNotEmpty ? p.texte : 'Publication photo',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${p.nbJaime} j\'aime • ${p.nbCommentaires} commentaires',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => postsProvider.deletePost(p.id),
                    ),
                  ),
                ),
              )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}