import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/upload_service.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../domain/entities/community_entities.dart';
import '../cubit/community_cubit.dart';

class CreatePostScreen extends StatefulWidget {
  final CommunityPostEntity? postToEdit;

  const CreatePostScreen({super.key, this.postToEdit});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _contentController = TextEditingController();
  final _tagController = TextEditingController();
  final List<String> _tags = [];
  final List<File> _selectedImages = [];
  final List<String> _existingImageUrls = [];
  bool _isPosting = false;

  bool get _isEditMode => widget.postToEdit != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      _contentController.text = widget.postToEdit!.content;
      _tags.addAll(widget.postToEdit!.tags);
      _existingImageUrls.addAll(widget.postToEdit!.imageUrls);
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  void _addTag() {
    final tag = _tagController.text.trim().replaceAll('#', '');
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() => _tags.add(tag));
      _tagController.clear();
    }
  }

  Future<void> _pickImages() async {
    final totalImages = _existingImageUrls.length + _selectedImages.length;
    if (totalImages >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chỉ được chọn tối đa 5 hình ảnh')),
      );
      return;
    }

    try {
      final uploadService = sl<UploadService>();
      final images = await uploadService.pickMultipleImages();
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images);
          final currentTotal = _existingImageUrls.length + _selectedImages.length;
          if (currentTotal > 5) {
            final allowedNew = 5 - _existingImageUrls.length;
            _selectedImages.removeRange(allowedNew, _selectedImages.length);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Chỉ lấy tối đa 5 hình ảnh tổng cộng')),
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập nội dung bài đăng')),
      );
      return;
    }

    final communityCubit = context.read<CommunityCubit>();
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    setState(() => _isPosting = true);

    List<String> uploadedUrls = [];
    try {
      if (_selectedImages.isNotEmpty) {
        final uploadService = sl<UploadService>();
        uploadedUrls = await Future.wait(
          _selectedImages.map((file) => uploadService.uploadImageFile(file, folder: 'posts')),
        );
      }
    } catch (e) {
      setState(() => _isPosting = false);
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Lỗi tải ảnh lên: $e')),
      );
      return;
    }

    final finalImageUrls = [..._existingImageUrls, ...uploadedUrls];

    try {
      if (_isEditMode) {
        await communityCubit.updatePost(
          widget.postToEdit!.id,
          content: content,
          imageUrls: finalImageUrls,
          tags: _tags,
        );
      } else {
        await communityCubit.createPost(
          content: content,
          imageUrls: finalImageUrls.isNotEmpty ? finalImageUrls : null,
          tags: _tags.isNotEmpty ? _tags : null,
        );
        // Ghi nhận analytics khi người dùng đăng bài mới thành công
        sl<AnalyticsService>().trackEvent('create_community_post');
      }
      setState(() => _isPosting = false);
      navigator.pop();
    } catch (e) {
      setState(() => _isPosting = false);
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Lỗi đăng bài: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalImages = _existingImageUrls.length + _selectedImages.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          _isEditMode ? 'Chỉnh sửa bài đăng' : 'Tạo bài đăng',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: _isPosting
                ? const CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2.5,
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextButton(
                      onPressed: _submit,
                      child: Text(
                        _isEditMode ? 'Lưu' : 'Đăng',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Content input
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _contentController,
                maxLines: 8,
                maxLength: 2000,
                decoration: const InputDecoration(
                  hintText: 'Bạn đang nghĩ gì? Chia sẻ với cộng đồng MomCare... 🌸',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(20),
                  hintStyle: TextStyle(
                    color: AppColors.textHint,
                    fontSize: 15,
                    height: 1.5,
                  ),
                  counterStyle: TextStyle(color: AppColors.textHint, fontSize: 12),
                ),
              ),
            ),

            // Images selection and preview
            const SizedBox(height: 16),
            if (totalImages == 0) ...[
              GestureDetector(
                onTap: _isPosting ? null : _pickImages,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      style: BorderStyle.solid,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.photo_library_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Thêm hình ảnh (Tối đa 5 ảnh)',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              SizedBox(
                height: 110,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: totalImages + (totalImages < 5 ? 1 : 0),
                  itemBuilder: (context, index) {
                    // Nút thêm ảnh mới
                    if (index == totalImages) {
                      return GestureDetector(
                        onTap: _isPosting ? null : _pickImages,
                        child: Container(
                          width: 90,
                          height: 90,
                          margin: const EdgeInsets.only(right: 8, top: 10, bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPastel,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_rounded, color: AppColors.primary, size: 24),
                              SizedBox(height: 4),
                              Text(
                                'Thêm ảnh',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Hiển thị ảnh cũ (existing) hoặc ảnh mới chọn
                    final isExisting = index < _existingImageUrls.length;
                    return Stack(
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          margin: const EdgeInsets.only(right: 12, top: 10, bottom: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: isExisting
                                  ? NetworkImage(_existingImageUrls[index]) as ImageProvider
                                  : FileImage(_selectedImages[index - _existingImageUrls.length]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          top: 2,
                          child: GestureDetector(
                            onTap: _isPosting
                                ? null
                                : () {
                                    setState(() {
                                      if (isExisting) {
                                        _existingImageUrls.removeAt(index);
                                      } else {
                                        _selectedImages.removeAt(index - _existingImageUrls.length);
                                      }
                                    });
                                  },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Tags
            const Text(
              'Thẻ tag',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            if (_tags.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _tags
                    .map((tag) => Chip(
                          label: Text('#$tag',
                              style: const TextStyle(
                                  color: AppColors.primary, fontWeight: FontWeight.w600)),
                          backgroundColor: AppColors.primaryPastel,
                          deleteIcon: const Icon(Icons.close, size: 16, color: AppColors.primary),
                          onDeleted: () => setState(() => _tags.remove(tag)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide.none,
                          ),
                        ))
                    .toList(),
              ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagController,
                    onSubmitted: (_) => _addTag(),
                    decoration: InputDecoration(
                      hintText: 'Thêm tag (vd: maybau, sanphu...)',
                      prefixText: '# ',
                      prefixStyle: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _addTag,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Tips
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryPastel,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Text('💡', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Chia sẻ kinh nghiệm, câu hỏi hoặc cảm xúc của bạn. Cộng đồng MomCare luôn ở đây để hỗ trợ!',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
