import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/repositories/knowledge_repository_impl.dart';
import '../../../../domain/entities/knowledge_entities.dart';
import 'knowledge_state.dart';

class KnowledgeCubit extends Cubit<KnowledgeState> {
  final KnowledgeRepositoryImpl _repository;

  KnowledgeCubit(this._repository) : super(const KnowledgeInitial());

  Future<void> loadCategories() async {
    emit(const KnowledgeLoading());
    try {
      final categories = await _repository.getCategories();
      emit(KnowledgeCategoriesLoaded(categories));
    } catch (e) {
      emit(KnowledgeError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> loadSubCategories(
    KnowledgeCategoryEntity category,
  ) async {
    emit(const KnowledgeLoading());
    try {
      final subCategories = await _repository.getSubCategories(category.id);
      emit(KnowledgeSubCategoriesLoaded(subCategories: subCategories, category: category));
    } catch (e) {
      emit(KnowledgeError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> loadArticlesBySubCategory(
    KnowledgeCategoryEntity subCategory,
  ) async {
    emit(const KnowledgeLoading());
    try {
      final articles = await _repository.getArticlesBySubCategory(subCategory.id);
      emit(KnowledgeArticlesLoaded(articles: articles, category: subCategory));
    } catch (e) {
      emit(KnowledgeError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> loadArticleDetail(String id) async {
    emit(const KnowledgeLoading());
    try {
      final article = await _repository.getArticleById(id);
      final comments = await _repository.getComments(id);
      emit(KnowledgeArticleDetailLoaded(article, comments));
    } catch (e) {
      emit(KnowledgeError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> toggleLike(String articleId) async {
    final currentState = state;
    if (currentState is KnowledgeArticleDetailLoaded) {
      try {
        final isLiked = await _repository.toggleLike(articleId);
        final oldArticle = currentState.article;
        final newLikeCount = isLiked 
            ? oldArticle.likeCount + 1 
            : (oldArticle.likeCount > 0 ? oldArticle.likeCount - 1 : 0);
            
        final updatedArticle = KnowledgeArticleEntity(
          id: oldArticle.id,
          title: oldArticle.title,
          content: oldArticle.content,
          status: oldArticle.status,
          tags: oldArticle.tags,
          viewCount: oldArticle.viewCount,
          thumbnailUrl: oldArticle.thumbnailUrl,
          likeCount: newLikeCount,
          isLiked: isLiked,
        );
        emit(KnowledgeArticleDetailLoaded(updatedArticle, currentState.comments));
      } catch (e) {
        // Ignored
      }
    }
  }

  Future<void> addComment(String articleId, String content) async {
    final currentState = state;
    if (currentState is KnowledgeArticleDetailLoaded) {
      try {
        final newComment = await _repository.addComment(articleId, content);
        final updatedComments = List<KnowledgeCommentEntity>.from(currentState.comments)..add(newComment);
        emit(KnowledgeArticleDetailLoaded(currentState.article, updatedComments));
      } catch (e) {
        // Ignored
      }
    }
  }

  Future<void> search(String keyword) async {
    if (keyword.trim().isEmpty) {
      loadCategories();
      return;
    }
    emit(const KnowledgeLoading());
    try {
      final results = await _repository.searchArticles(keyword);
      emit(KnowledgeSearchResult(results: results, keyword: keyword));
    } catch (e) {
      emit(KnowledgeError(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
