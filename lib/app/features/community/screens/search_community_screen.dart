import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../cubit/community_cubit.dart';
import '../cubit/community_state.dart';
import 'community_post_card.dart';

class SearchCommunityScreen extends StatefulWidget {
  const SearchCommunityScreen({super.key});

  @override
  State<SearchCommunityScreen> createState() => _SearchCommunityScreenState();
}

class _SearchCommunityScreenState extends State<SearchCommunityScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _selectedTag = '';

  final List<Map<String, String>> _popularTags = [
    {'label': '🤰 Mẹ bầu', 'value': 'maybau'},
    {'label': '🏥 Sản phụ', 'value': 'sanphu'},
    {'label': '👶 Sinh đẻ', 'value': 'sinhde'},
    {'label': '🍼 Nuôi con', 'value': 'nuoicon'},
    {'label': '🥦 Dinh dưỡng', 'value': 'dinhduong'},
    {'label': '🧴 Chăm sóc bé', 'value': 'chamsoc'},
  ];

  @override
  void initState() {
    super.initState();
    // Khởi chạy search trống ban đầu
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CommunityCubit>().searchPosts(keyword: '', tag: '');
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<CommunityCubit>().searchPosts(
            keyword: query,
            tag: _selectedTag,
          );
    });
  }

  void _selectTag(String tagValue) {
    setState(() {
      if (_selectedTag == tagValue) {
        _selectedTag = '';
      } else {
        _selectedTag = tagValue;
      }
    });
    context.read<CommunityCubit>().searchPosts(
          keyword: _searchController.text,
          tag: _selectedTag,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(30),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Tìm kiếm bài viết...',
              hintStyle: TextStyle(color: AppColors.textHint),
              border: InputBorder.none,
              icon: Icon(Icons.search_rounded, color: AppColors.textSecondary),
            ),
            style: const TextStyle(color: AppColors.textPrimary),
          ),
        ),
      ),
      body: Column(
        children: [
          // Tag chips
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: _popularTags.map((tag) {
                  final isSelected = _selectedTag == tag['value'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(tag['label']!),
                      selected: isSelected,
                      onSelected: (_) => _selectTag(tag['value']!),
                      selectedColor: AppColors.primaryPastel,
                      checkmarkColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : Colors.grey.shade300,
                        ),
                      ),
                      backgroundColor: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Search Results
          Expanded(
            child: BlocBuilder<CommunityCubit, CommunityState>(
              builder: (context, state) {
                if (state is CommunitySearchLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (state is CommunitySearchLoaded) {
                  final posts = state.posts;
                  if (posts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off_rounded, size: 72, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          const Text(
                            'Không tìm thấy bài đăng nào',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Thử đổi từ khóa hoặc bộ lọc tag khác xem nhé',
                            style: TextStyle(color: AppColors.textHint),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: posts.length,
                    padding: const EdgeInsets.only(top: 8, bottom: 24),
                    itemBuilder: (context, index) {
                      return CommunityPostCard(post: posts[index]);
                    },
                  );
                }

                if (state is CommunityError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        'Lỗi: ${state.message}',
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return const SizedBox();
              },
            ),
          ),
        ],
      ),
    );
  }
}
