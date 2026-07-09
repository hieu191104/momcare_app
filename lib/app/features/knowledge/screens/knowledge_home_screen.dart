import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../data/repositories/knowledge_repository_impl.dart';
import '../../../../core/network/api_constants.dart';
import '../cubit/knowledge_cubit.dart';
import '../cubit/knowledge_state.dart';
import '../../../../domain/entities/knowledge_entities.dart';
import 'article_detail_screen.dart';

/// Trang chu Knowledge — danh sach categories + search
class KnowledgeHomeScreen extends StatefulWidget {
  const KnowledgeHomeScreen({super.key});

  @override
  State<KnowledgeHomeScreen> createState() => _KnowledgeHomeScreenState();
}

class _KnowledgeHomeScreenState extends State<KnowledgeHomeScreen> {
  final _searchController = TextEditingController();

  // Danh sach emoji/mau cho categories (theo thu tu)
  static const _categoryStyles = [
    {'emoji': '🤰', 'color': 0xFFFFCDD2},
    {'emoji': '🍼', 'color': 0xFFE1BEE7},
    {'emoji': '💊', 'color': 0xFFC8E6C9},
    {'emoji': '🥗', 'color': 0xFFFFF9C4},
    {'emoji': '😴', 'color': 0xFFB3E5FC},
    {'emoji': '🧠', 'color': 0xFFFFCCBC},
    {'emoji': '💪', 'color': 0xFFDCEDC8},
    {'emoji': '❤️', 'color': 0xFFFFCDD2},
    {'emoji': '🩺', 'color': 0xFFE0F7FA},
    {'emoji': '📚', 'color': 0xFFF3E5F5},
  ];

  @override
  void initState() {
    super.initState();
    context.read<KnowledgeCubit>().loadCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Header ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                ),
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: const [
                    Row(
                      children: [
                        Text('📚 ', style: TextStyle(fontSize: 22)),
                        Text(
                          'Kiến thức Mẹ & Bé',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Thông tin y tế chính xác từ chuyên gia',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              collapseMode: CollapseMode.parallax,
            ),
          ),

          // ── Search Bar ───────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                onSubmitted: (keyword) =>
                    context.read<KnowledgeCubit>().search(keyword),
                onChanged: (v) {
                  if (v.isEmpty) context.read<KnowledgeCubit>().loadCategories();
                },
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Tìm kiếm bài viết...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textHint, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded,
                              color: AppColors.textHint, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            context.read<KnowledgeCubit>().loadCategories();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // ── Content ──────────────────────────────────────────
          BlocBuilder<KnowledgeCubit, KnowledgeState>(
            builder: (context, state) {
              if (state is KnowledgeLoading) {
                return const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                );
              }

              if (state is KnowledgeError) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('😕', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        Text(state.message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () =>
                              context.read<KnowledgeCubit>().loadCategories(),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (state is KnowledgeSearchResult) {
                return _buildSearchResults(context, state);
              }

              if (state is KnowledgeCategoriesLoaded) {
                return _buildCategoriesGrid(context, state.categories);
              }

              return const SliverToBoxAdapter(child: SizedBox.shrink());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesGrid(
    BuildContext context,
    List<KnowledgeCategoryEntity> categories,
  ) {
    if (categories.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Text('📚', style: TextStyle(fontSize: 48)),
              SizedBox(height: 16),
              Text('Chưa có danh mục nào',
                  style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.3,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final category = categories[index];
            final style = _categoryStyles[index % _categoryStyles.length];
            return _CategoryCard(
              category: category,
              emoji: style['emoji'] as String,
              color: Color(style['color'] as int),
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => BlocProvider(
                    create: (_) => KnowledgeCubit(sl<KnowledgeRepositoryImpl>()),
                    child: CategorySubCategoriesScreen(category: category),
                  ),
                ));
              },
            );
          },
          childCount: categories.length,
        ),
      ),
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    KnowledgeSearchResult state,
  ) {
    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Kết quả cho "${state.keyword}" (${state.results.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            }
            final article = state.results[index - 1];
            return _ArticleListTile(
              article: article,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => BlocProvider(
                  create: (_) => KnowledgeCubit(sl<KnowledgeRepositoryImpl>()),
                  child: ArticleDetailScreen(articleId: article.id),
                ),
              )),
            );
          },
          childCount: state.results.length + 1,
        ),
      ),
    );
  }
}

// ── Category SubCategories Screen ───────────────────────────────────────────────

class CategorySubCategoriesScreen extends StatefulWidget {
  final KnowledgeCategoryEntity category;
  const CategorySubCategoriesScreen({super.key, required this.category});

  @override
  State<CategorySubCategoriesScreen> createState() =>
      _CategorySubCategoriesScreenState();
}

class _CategorySubCategoriesScreenState extends State<CategorySubCategoriesScreen> {
  @override
  void initState() {
    super.initState();
    context
        .read<KnowledgeCubit>()
        .loadSubCategories(widget.category);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.category.name),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: BlocBuilder<KnowledgeCubit, KnowledgeState>(
        builder: (context, state) {
          if (state is KnowledgeLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state is KnowledgeError) {
            return Center(child: Text(state.message));
          }

          if (state is KnowledgeSubCategoriesLoaded) {
            if (state.subCategories.isEmpty) {
              return const Center(
                child: Text('Chưa có danh mục con nào.',
                    style: TextStyle(color: AppColors.textSecondary)),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: state.subCategories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final subCategory = state.subCategories[index];
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                      ),
                      child: subCategory.iconUrl != null && subCategory.iconUrl!.isNotEmpty
                          ? Image.network(
                              _getFullImageUrl(subCategory.iconUrl),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return const Center(
                                  child: Text('📁', style: TextStyle(fontSize: 22)),
                                );
                              },
                            )
                          : const Center(
                              child: Text('📁', style: TextStyle(fontSize: 22)),
                            ),
                    ),
                  ),
                  title: Text(
                    subCategory.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => BlocProvider(
                      create: (_) => KnowledgeCubit(sl<KnowledgeRepositoryImpl>()),
                      child: SubCategoryArticlesScreen(subCategory: subCategory),
                    ),
                  )),
                );
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// ── SubCategory Articles Screen ───────────────────────────────────────────────

class SubCategoryArticlesScreen extends StatefulWidget {
  final KnowledgeCategoryEntity subCategory;
  const SubCategoryArticlesScreen({super.key, required this.subCategory});

  @override
  State<SubCategoryArticlesScreen> createState() =>
      _SubCategoryArticlesScreenState();
}

class _SubCategoryArticlesScreenState extends State<SubCategoryArticlesScreen> {
  @override
  void initState() {
    super.initState();
    context
        .read<KnowledgeCubit>()
        .loadArticlesBySubCategory(widget.subCategory);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.subCategory.name),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: BlocBuilder<KnowledgeCubit, KnowledgeState>(
        builder: (context, state) {
          if (state is KnowledgeLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state is KnowledgeError) {
            return Center(child: Text(state.message));
          }

          if (state is KnowledgeArticlesLoaded) {
            if (state.articles.isEmpty) {
              return const Center(
                child: Text('Chưa có bài viết nào trong danh mục này.',
                    style: TextStyle(color: AppColors.textSecondary)),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: state.articles.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final article = state.articles[index];
                return _ArticleListTile(
                  article: article,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => BlocProvider(
                      create: (_) => KnowledgeCubit(sl<KnowledgeRepositoryImpl>()),
                      child: ArticleDetailScreen(articleId: article.id),
                    ),
                  )),
                );
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// ── Sub Widgets ───────────────────────────────────────────────────────────────

class _CategoryCard extends StatelessWidget {
  final KnowledgeCategoryEntity category;
  final String emoji;
  final Color color;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.category,
    required this.emoji,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = category.iconUrl != null && category.iconUrl!.isNotEmpty;
    final imageUrl = hasImage ? _getFullImageUrl(category.iconUrl) : '';

    Widget cardContent(bool isImageTheme) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isImageTheme)
            Text(emoji, style: const TextStyle(fontSize: 28))
          else
            const SizedBox(height: 28),
          const Spacer(),
          Text(
            category.name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isImageTheme ? Colors.white : AppColors.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (category.description != null) ...[
            const SizedBox(height: 4),
            Text(
              category.description!,
              style: TextStyle(
                fontSize: 10,
                color: isImageTheme ? Colors.white70 : AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: hasImage
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: cardContent(false),
                        );
                      },
                    ),
                    Container(
                      color: Colors.black.withValues(alpha: 0.4),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: cardContent(true),
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: cardContent(false),
                ),
        ),
      ),
    );
  }
}

class _ArticleListTile extends StatelessWidget {
  final KnowledgeArticleEntity article;
  final VoidCallback onTap;

  const _ArticleListTile({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: article.thumbnailUrl != null && article.thumbnailUrl!.isNotEmpty
                    ? Image.network(
                        _getFullImageUrl(article.thumbnailUrl),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Text('📄', style: TextStyle(fontSize: 22)),
                          );
                        },
                      )
                    : const Center(
                        child: Text('📄', style: TextStyle(fontSize: 22)),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.visibility_outlined,
                          size: 12, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        '${article.viewCount} lượt xem',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textHint),
                      ),
                      if (article.tags.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPastel,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            article.tags.first,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textHint, size: 20),
          ],
        ),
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
