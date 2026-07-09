import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/analytics_service.dart';
import '../cubit/knowledge_cubit.dart';
import '../cubit/knowledge_state.dart';

/// Man hinh doc bai viet day du
class ArticleDetailScreen extends StatefulWidget {
  final String articleId;
  const ArticleDetailScreen({super.key, required this.articleId});

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<KnowledgeCubit>().loadArticleDetail(widget.articleId);
    // Ghi nhận analytics khi người dùng mở bài viết kiến thức
    sl<AnalyticsService>().trackEvent('view_article', {'articleId': widget.articleId});
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<KnowledgeCubit, KnowledgeState>(
        builder: (context, state) {
          if (state is KnowledgeLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state is KnowledgeError) {
            return Scaffold(
              appBar: AppBar(title: const Text('Bài viết')),
              body: Center(child: Text(state.message)),
            );
          }

          if (state is KnowledgeArticleDetailLoaded) {
            final article = state.article;
            final comments = state.comments;
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  expandedHeight: article.thumbnailUrl != null && article.thumbnailUrl!.isNotEmpty ? 200 : 120,
                  pinned: true,
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.textPrimary,
                  elevation: 0,
                  flexibleSpace: FlexibleSpaceBar(
                    background: article.thumbnailUrl != null && article.thumbnailUrl!.isNotEmpty
                        ? Image.network(
                            _getFullImageUrl(article.thumbnailUrl),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: const BoxDecoration(
                                  gradient: AppColors.backgroundGradient,
                                ),
                              );
                            },
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: AppColors.backgroundGradient,
                            ),
                          ),
                    collapseMode: CollapseMode.parallax,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tags
                        if (article.tags.isNotEmpty)
                          Wrap(
                            spacing: 6,
                            children: article.tags
                                .map((tag) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryPastel,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '#$tag',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        if (article.tags.isNotEmpty) const SizedBox(height: 16),

                        // Title
                        Text(
                          article.title,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Meta
                        Row(
                          children: [
                            const Icon(Icons.visibility_outlined,
                                size: 14, color: AppColors.textHint),
                            const SizedBox(width: 4),
                            Text(
                              '${article.viewCount} lượt xem',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textHint),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: article.status == 'Published' || article.status.toLowerCase() == 'published'
                                    ? const Color(0xFFC8E6C9)
                                    : AppColors.primaryPastel,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                article.status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: article.status == 'Published' || article.status.toLowerCase() == 'published'
                                      ? const Color(0xFF2E7D32)
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Divider
                        const Divider(color: AppColors.border),
                        const SizedBox(height: 20),

                        // Content
                        Text(
                          article.content,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textPrimary,
                            height: 1.7,
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Like & Comments Stats Bar
                        const Divider(color: AppColors.border),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                context.read<KnowledgeCubit>().toggleLike(article.id);
                              },
                              icon: Icon(
                                article.isLiked ? Icons.favorite : Icons.favorite_border,
                                color: article.isLiked ? Colors.red : AppColors.textHint,
                              ),
                            ),
                            Text(
                              '${article.likeCount} lượt thích',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 24),
                            const Icon(Icons.comment_outlined, color: AppColors.textHint, size: 20),
                            const SizedBox(width: 6),
                            Text(
                              '${comments.length} bình luận',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: AppColors.border),
                        const SizedBox(height: 16),

                        // Comments List
                        const Text(
                          'Bình luận',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (comments.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Text(
                                'Chưa có bình luận nào. Hãy là người đầu tiên!',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textHint,
                                ),
                              ),
                            ),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: comments.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final comment = comments[index];
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: AppColors.primaryPastel,
                                    backgroundImage: comment.authorAvatarUrl != null && comment.authorAvatarUrl!.isNotEmpty
                                        ? NetworkImage(_getFullImageUrl(comment.authorAvatarUrl))
                                        : null,
                                    child: comment.authorAvatarUrl == null || comment.authorAvatarUrl!.isEmpty
                                        ? Text(
                                            comment.authorName.isNotEmpty ? comment.authorName[0].toUpperCase() : 'U',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[50],
                                        borderRadius: BorderRadius.circular(12),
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
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              Text(
                                                _formatDateTime(comment.createdAt),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: AppColors.textHint,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            comment.content,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textPrimary,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),

                        const SizedBox(height: 24),

                        // Add Comment Box
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentController,
                                decoration: InputDecoration(
                                  hintText: 'Viết bình luận...',
                                  hintStyle: const TextStyle(fontSize: 14, color: AppColors.textHint),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(color: Colors.grey[200]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(color: Colors.grey[200]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: const BorderSide(color: AppColors.primary),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: () {
                                final text = _commentController.text.trim();
                                if (text.isNotEmpty) {
                                  context.read<KnowledgeCubit>().addComment(article.id, text);
                                  _commentController.clear();
                                  FocusScope.of(context).unfocus();
                                }
                              },
                              icon: const Icon(Icons.send, color: AppColors.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 60),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

String _getFullImageUrl(String? path) {
  if (path == null || path.isEmpty) return '';
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return path;
  }
  final cleanBase = ApiConstants.baseUrl.replaceAll(RegExp(r'/api$'), '');
  return '$cleanBase${path.startsWith('/') ? '' : '/'}$path';
}
