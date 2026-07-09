import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../data/repositories/auth_repository_impl.dart';
import '../../../shell/main_shell.dart';

/// Màn hình Onboarding — sau đăng ký, nhập thông tin thai kỳ hoặc bé
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  // Stage selection
  String? _selectedStage;

  // Baby info
  final _babyNameController = TextEditingController();
  DateTime? _babyBirthDate;
  String _babyGender = 'Female';

  // Pregnancy info
  DateTime? _expectedDueDate;
  String _pregnancyInputMode = 'dueDate'; // 'dueDate' or 'week'
  int _currentPregnancyWeek = 12;

  bool _loading = false;

  static const _stages = [
    {
      'value': 'PRE_PREGNANCY',
      'label': 'Đang chuẩn bị mang thai',
      'emoji': '🌸',
      'desc': 'Chuẩn bị cho hành trình làm mẹ',
    },
    {
      'value': 'PREGNANCY',
      'label': 'Đang mang thai',
      'emoji': '🤰',
      'desc': 'Theo dõi thai kỳ và sức khỏe',
    },
    {
      'value': 'POSTPARTUM',
      'label': 'Đã có con',
      'emoji': '👶',
      'desc': 'Theo dõi sức khỏe và phát triển của bé',
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _babyNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Progress
          Container(
            height: 4,
            margin: const EdgeInsets.only(top: 60),
            child: Row(
              children: List.generate(
                _getTotalPages(),
                (i) => Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i <= _currentPage
                          ? AppColors.primary
                          : AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Pages
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (p) => setState(() => _currentPage = p),
              children: _buildPages(),
            ),
          ),

          // Buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
            child: Row(
              children: [
                if (_currentPage > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _previousPage,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Quay lại',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  ),
                if (_currentPage > 0) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _nextOrSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _currentPage < _getTotalPages() - 1
                                ? 'Tiếp tục'
                                : 'Bắt đầu!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _getTotalPages() {
    if (_selectedStage == 'POSTPARTUM') return 3;
    if (_selectedStage == 'PREGNANCY') return 2;
    return 2; // PRE_PREGNANCY or null
  }

  List<Widget> _buildPages() {
    final pages = <Widget>[_buildStagePage()];
    if (_selectedStage == 'PREGNANCY') {
      pages.add(_buildPregnancyPage());
    } else if (_selectedStage == 'POSTPARTUM') {
      pages.add(_buildBabyNamePage());
      pages.add(_buildBabyDetailsPage());
    } else {
      pages.add(_buildReadyPage());
    }
    return pages;
  }

  Widget _buildStagePage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🌟', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'Chào mừng bạn!',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Bạn đang ở giai đoạn nào?',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 32),
          ..._stages.map((s) {
            final selected = _selectedStage == s['value'];
            return GestureDetector(
              onTap: () => setState(() {
                _selectedStage = s['value'] as String;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryPastel
                      : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            blurRadius: 12,
                          ),
                        ]
                      : [],
                ),
                child: Row(
                  children: [
                    Text(s['emoji'] as String,
                        style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s['label'] as String,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            s['desc'] as String,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.primary, size: 22),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBabyNamePage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('👶', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'Thông tin về bé',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Chúng tôi sẽ cá nhân hóa trải nghiệm cho bé nhà bạn.',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 32),
          const Text(
            'Tên bé',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _babyNameController,
            style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Ví dụ: Bé An',
              prefixIcon: const Icon(Icons.child_care_rounded,
                  color: AppColors.primary, size: 20),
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
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBabyDetailsPage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🎂', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'Chi tiết về bé',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 32),
          // Gender
          const Text('Giới tính',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Row(
            children: [
              _GenderButton(
                label: 'Bé gái',
                emoji: '👧',
                selected: _babyGender == 'Female',
                onTap: () => setState(() => _babyGender = 'Female'),
              ),
              const SizedBox(width: 12),
              _GenderButton(
                label: 'Bé trai',
                emoji: '👦',
                selected: _babyGender == 'Male',
                onTap: () => setState(() => _babyGender = 'Male'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Birth date
          const Text('Ngày sinh',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickBabyBirthDate,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cake_rounded,
                      color: AppColors.primary, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    _babyBirthDate != null
                        ? '${_babyBirthDate!.day.toString().padLeft(2, '0')}/${_babyBirthDate!.month.toString().padLeft(2, '0')}/${_babyBirthDate!.year}'
                        : 'Chọn ngày sinh',
                    style: TextStyle(
                      fontSize: 15,
                      color: _babyBirthDate != null
                          ? AppColors.textPrimary
                          : AppColors.textHint,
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

  Widget _buildPregnancyPage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🤰', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            const Text(
              'Thông tin thai kỳ',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Chọn cách thiết lập thông tin thai kỳ của bạn.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Ngày dự sinh')),
                    selected: _pregnancyInputMode == 'dueDate',
                    onSelected: (val) {
                      if (val) setState(() => _pregnancyInputMode = 'dueDate');
                    },
                    selectedColor: AppColors.primaryPastel,
                    labelStyle: TextStyle(
                      color: _pregnancyInputMode == 'dueDate'
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Số tuần thai')),
                    selected: _pregnancyInputMode == 'week',
                    onSelected: (val) {
                      if (val) setState(() => _pregnancyInputMode = 'week');
                    },
                    selectedColor: AppColors.primaryPastel,
                    labelStyle: TextStyle(
                      color: _pregnancyInputMode == 'week'
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            if (_pregnancyInputMode == 'dueDate') ...[
              const Text('Ngày dự sinh (ước tính)',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickDueDate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        _expectedDueDate != null
                            ? '${_expectedDueDate!.day.toString().padLeft(2, '0')}/${_expectedDueDate!.month.toString().padLeft(2, '0')}/${_expectedDueDate!.year}'
                            : 'Chọn ngày dự sinh',
                        style: TextStyle(
                          fontSize: 15,
                          color: _expectedDueDate != null
                              ? AppColors.textPrimary
                              : AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Text(
                'Tuần thai hiện tại: $_currentPregnancyWeek tuần',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Slider(
                value: _currentPregnancyWeek.toDouble(),
                min: 1,
                max: 40,
                divisions: 39,
                activeColor: AppColors.primary,
                inactiveColor: AppColors.border,
                label: '$_currentPregnancyWeek tuần',
                onChanged: (double value) {
                  setState(() {
                    _currentPregnancyWeek = value.round();
                  });
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Hệ thống sẽ tự động tính toán ngày dự sinh và tạo lịch khám thai tiêu chuẩn tương ứng.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReadyPage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🌸', style: TextStyle(fontSize: 80)),
          const SizedBox(height: 24),
          const Text(
            'Sẵn sàng rồi!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Chúng tôi sẽ hỗ trợ bạn trên hành trình\nlàm mẹ tuyệt vời này 💕',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickBabyBirthDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date != null) setState(() => _babyBirthDate = date);
  }

  Future<void> _pickDueDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 300)),
    );
    if (date != null) setState(() => _expectedDueDate = date);
  }

  void _previousPage() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _nextOrSubmit() async {
    if (_currentPage < _getTotalPages() - 1) {
      // Validate trang hiện tại
      if (_currentPage == 0 && _selectedStage == null) {
        _showError('Vui lòng chọn giai đoạn của bạn');
        return;
      }
      if (_currentPage == 1 &&
          _selectedStage == 'POSTPARTUM' &&
          _babyNameController.text.trim().isEmpty) {
        _showError('Vui lòng nhập tên bé');
        return;
      }
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      await _submit();
    }
  }

  Future<void> _submit() async {
    // Validate cuối cùng
    if (_selectedStage == 'PREGNANCY' &&
        _pregnancyInputMode == 'dueDate' &&
        _expectedDueDate == null) {
      _showError('Vui lòng chọn ngày dự sinh');
      return;
    }
    if (_selectedStage == 'POSTPARTUM' && _babyBirthDate == null) {
      _showError('Vui lòng chọn ngày sinh của bé');
      return;
    }

    setState(() => _loading = true);
    try {
      final authRepo = sl<AuthRepositoryImpl>();
      await authRepo.completeOnboarding(
        stage: _selectedStage ?? 'PRE_PREGNANCY',
        babyName: _babyNameController.text.trim().isEmpty
            ? null
            : _babyNameController.text.trim(),
        babyBirthDate: _babyBirthDate,
        babyGender: _selectedStage == 'POSTPARTUM' ? _babyGender : null,
        expectedDueDate: _selectedStage == 'PREGNANCY' && _pregnancyInputMode == 'dueDate' ? _expectedDueDate : null,
        currentPregnancyWeek: _selectedStage == 'PREGNANCY' && _pregnancyInputMode == 'week' ? _currentPregnancyWeek : null,
      );

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainShell()),
          (route) => false,
        );
      }
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}

class _GenderButton extends StatelessWidget {
  final String label;
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  const _GenderButton({
    required this.label,
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryPastel : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
