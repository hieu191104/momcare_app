import 'package:equatable/equatable.dart';
import '../../../../domain/entities/knowledge_entities.dart';

abstract class KnowledgeState extends Equatable {
  const KnowledgeState();
  @override
  List<Object?> get props => [];
}

class KnowledgeInitial extends KnowledgeState {
  const KnowledgeInitial();
}

class KnowledgeLoading extends KnowledgeState {
  const KnowledgeLoading();
}

class KnowledgeCategoriesLoaded extends KnowledgeState {
  final List<KnowledgeCategoryEntity> categories;
  const KnowledgeCategoriesLoaded(this.categories);
  @override
  List<Object?> get props => [categories];
}

class KnowledgeSubCategoriesLoaded extends KnowledgeState {
  final List<KnowledgeCategoryEntity> subCategories;
  final KnowledgeCategoryEntity category;
  const KnowledgeSubCategoriesLoaded({
    required this.subCategories,
    required this.category,
  });
  @override
  List<Object?> get props => [subCategories, category];
}

class KnowledgeArticlesLoaded extends KnowledgeState {
  final List<KnowledgeArticleEntity> articles;
  final KnowledgeCategoryEntity category;
  const KnowledgeArticlesLoaded({
    required this.articles,
    required this.category,
  });
  @override
  List<Object?> get props => [articles, category];
}

class KnowledgeArticleDetailLoaded extends KnowledgeState {
  final KnowledgeArticleEntity article;
  final List<KnowledgeCommentEntity> comments;
  const KnowledgeArticleDetailLoaded(this.article, [this.comments = const []]);
  @override
  List<Object?> get props => [article, comments];
}

class KnowledgeSearchResult extends KnowledgeState {
  final List<KnowledgeArticleEntity> results;
  final String keyword;
  const KnowledgeSearchResult({required this.results, required this.keyword});
  @override
  List<Object?> get props => [results, keyword];
}

class KnowledgeError extends KnowledgeState {
  final String message;
  const KnowledgeError(this.message);
  @override
  List<Object?> get props => [message];
}
