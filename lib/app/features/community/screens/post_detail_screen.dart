import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../domain/entities/community_entities.dart';
import '../cubit/community_cubit.dart';
import '../cubit/community_state.dart';
import 'create_post_screen.dart';
import '../../chat/screens/chat_room_screen.dart';
import '../../chat/cubit/conversation_cubit.dart';
import '../../chat/cubit/chat_cubit.dart';

class PostDetailScreen extends StatefulWidget {
  final CommunityPostEntity post;
  final bool autoFocusComment;

  const PostDetailScreen({
    super.key,
    required this.post,
    this.autoFocusComment = false,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _commentController = TextEditingController();
  final _focusNode = FocusNode();
  List<CommunityCommentEntity> _comments = [];
  bool _loadingComments = true;

  @override
  void initState() {
    super.initState();
    _loadComments();
    // Ghi nhận analytics khi người dùng xem chi tiết bài đăng cộng đồng
    sl<AnalyticsService>().trackEvent('view_community_post', {'postId': widget.post.id});
    if (widget.autoFocusComment) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusNode.requestFocus();
      });
    }
  }

  Future<void> _loadComments() async {
    setState(() => _loadingComments = true);
    final comments = await context.read<CommunityCubit>().getComments(widget.post.id);
    if (mounted) {
      setState(() {
        _comments = comments;
        _loadingComments = false;
      });
    }
  }

  Future<void> _submitComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;

    _commentController.clear();
    final comment = await context
        .read<CommunityCubit>()
        .addComment(widget.post.id, content);

    if (comment != null && mounted) {
      setState(() => _comments = [..._comments, comment]);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text(
          'Bài đăng',
          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (widget.post.userId == sl<TokenStorage>().userId)
            IconButton(
              icon: const Icon(Icons.edit_rounded, color: AppColors.primary),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BlocProvider.value(
                      value: context.read<CommunityCubit>(),
                      child: CreatePostScreen(postToEdit: widget.post),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                // Post content
                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Author row
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.primaryPastel,
                              backgroundImage: widget.post.authorAvatarUrl != null
                                  ? NetworkImage(widget.post.authorAvatarUrl!)
                                  : null,
                              child: widget.post.authorAvatarUrl == null
                                  ? Text(
                                      widget.post.authorName.isNotEmpty
                                          ? widget.post.authorName[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 18,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.post.authorName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    timeago.format(widget.post.createdAt, locale: 'vi'),
                                    style: const TextStyle(
                                      color: AppColors.textHint,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.post.userId != sl<TokenStorage>().userId)
                              IconButton(
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  final convCubit = sl<ConversationCubit>();
                                  final conversationId = await convCubit.getOrCreateConversation(widget.post.userId);
                                  if (conversationId != null && context.mounted) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => BlocProvider<ChatCubit>(
                                          create: (_) => sl<ChatCubit>(),
                                          child: ChatRoomScreen(
                                            conversationId: conversationId,
                                            recipientName: widget.post.authorName,
                                            recipientAvatar: widget.post.authorAvatarUrl,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Full content
                        Text(
                          widget.post.content,
                          style: const TextStyle(
                            fontSize: 16,
                            color: AppColors.textPrimary,
                            height: 1.6,
                          ),
                        ),

                        // Images
                        if (widget.post.imageUrls.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildImages(widget.post.imageUrls),
                        ],

                        // Tags
                        if (widget.post.tags.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            children: widget.post.tags
                                .map((tag) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryPastel,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '#$tag',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ],

                        const SizedBox(height: 16),
                        const Divider(),

                        // Action counts
                        Row(
                          children: [
                            BlocBuilder<CommunityCubit, dynamic>(
                              builder: (context, state) {
                                // Find updated post from state if available
                                return _LikeButton(postId: widget.post.id);
                              },
                            ),
                            const SizedBox(width: 16),
                            Row(
                              children: [
                                const Icon(Icons.chat_bubble_outline_rounded,
                                    size: 18, color: AppColors.textSecondary),
                                const SizedBox(width: 4),
                                Text(
                                  '${_comments.length} bình luận',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Comments header
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Text(
                      'Bình luận',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),

                // Comments list
                _loadingComments
                    ? const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: CircularProgressIndicator(color: AppColors.primary),
                          ),
                        ),
                      )
                    : _comments.isEmpty
                        ? const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Center(
                                child: Text(
                                  'Chưa có bình luận. Hãy là người đầu tiên! 💬',
                                  style: TextStyle(color: AppColors.textSecondary),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => _CommentTile(
                                comment: _comments[index],
                                onDelete: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Xác nhận xóa'),
                                      content: const Text('Bạn có chắc chắn muốn xóa bình luận này không?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.of(ctx).pop(false),
                                          child: const Text('Hủy'),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.of(ctx).pop(true),
                                          style: TextButton.styleFrom(foregroundColor: Colors.red),
                                          child: const Text('Xóa'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    final success = await context.read<CommunityCubit>().deleteComment(_comments[index].id, widget.post.id);
                                    if (success) {
                                      setState(() {
                                        _comments.removeAt(index);
                                      });
                                    }
                                  }
                                },
                                onEdit: (newContent) async {
                                  final updated = await context.read<CommunityCubit>().editComment(_comments[index].id, newContent);
                                  if (updated != null) {
                                    setState(() {
                                      _comments[index] = updated;
                                    });
                                  }
                                },
                              ),
                              childCount: _comments.length,
                            ),
                          ),

                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ),
          ),

          // Comment input bar
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: MediaQuery.of(context).viewInsets.bottom + 12,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    focusNode: _focusNode,
                    decoration: InputDecoration(
                      hintText: 'Viết bình luận...',
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _submitComment(),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _submitComment,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImages(List<String> urls) {
    if (urls.length == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.network(
          urls[0],
          width: double.infinity,
          height: 240,
          fit: BoxFit.cover,
        ),
      );
    }

    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              urls[i],
              width: 160,
              height: 180,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}

class _LikeButton extends StatelessWidget {
  final String postId;
  const _LikeButton({required this.postId});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CommunityCubit, CommunityState>(
      builder: (context, state) {
        // Try to get updated post from feed state
        if (state is CommunityFeedLoaded) {
          final post = state.posts.where((p) => p.id == postId).firstOrNull;
          if (post != null) {
            return InkWell(
              onTap: () => context.read<CommunityCubit>().toggleLike(postId),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      post.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: post.isLiked ? Colors.red : AppColors.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${post.likeCount} thích',
                      style: TextStyle(
                        color: post.isLiked ? Colors.red : AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        }
        return const SizedBox();
      },
    );
  }
}

class _CommentTile extends StatelessWidget {
  final CommunityCommentEntity comment;
  final VoidCallback onDelete;
  final Function(String) onEdit;

  const _CommentTile({
    required this.comment,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryPastel,
            backgroundImage: comment.authorAvatarUrl != null
                ? NetworkImage(comment.authorAvatarUrl!)
                : null,
            child: comment.authorAvatarUrl == null
                ? Text(
                    comment.authorName.isNotEmpty
                        ? comment.authorName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        comment.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          if (comment.userId == sl<TokenStorage>().userId)
                            PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  final newContent = await showDialog<String>(
                                    context: context,
                                    builder: (ctx) {
                                      final controller = TextEditingController(text: comment.content);
                                      return AlertDialog(
                                        title: const Text('Sửa bình luận'),
                                        content: TextField(
                                          controller: controller,
                                          autofocus: true,
                                          decoration: const InputDecoration(hintText: 'Nhập nội dung mới...'),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(ctx).pop(),
                                            child: const Text('Hủy'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
                                            child: const Text('Lưu'),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                  if (newContent != null && newContent.isNotEmpty) {
                                    onEdit(newContent);
                                  }
                                } else if (value == 'delete') {
                                  onDelete();
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined, color: AppColors.primary, size: 18),
                                      SizedBox(width: 8),
                                      Text('Sửa'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                      SizedBox(width: 8),
                                      Text('Xóa', style: TextStyle(color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],
                              icon: const Icon(Icons.more_vert, color: AppColors.textHint, size: 16),
                            ),
                          if (comment.userId != sl<TokenStorage>().userId)
                            GestureDetector(
                              onTap: () async {
                                final convCubit = sl<ConversationCubit>();
                                final conversationId = await convCubit.getOrCreateConversation(comment.userId);
                                if (conversationId != null && context.mounted) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider<ChatCubit>(
                                        create: (_) => sl<ChatCubit>(),
                                        child: ChatRoomScreen(
                                          conversationId: conversationId,
                                          recipientName: comment.authorName,
                                          recipientAvatar: comment.authorAvatarUrl,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: AppColors.primary,
                                size: 16,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    comment.content,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
