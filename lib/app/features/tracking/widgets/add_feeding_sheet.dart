import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../cubit/tracking_cubit.dart';

/// Bottom sheet them lan bu sua
class AddFeedingSheet extends StatefulWidget {
  const AddFeedingSheet({super.key});
  @override
  State<AddFeedingSheet> createState() => _AddFeedingSheetState();
}

class _AddFeedingSheetState extends State<AddFeedingSheet> {
  String _feedingType = 'Bottle';
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _startTime = DateTime.now();
  DateTime? _endTime;           // Chỉ dùng cho Breast
  bool _loading = false;

  static const _feedingTypes = [
    {'value': 'Breast', 'label': 'Bú mẹ trực tiếp', 'emoji': '🤱'},
    {'value': 'Bottle', 'label': 'Bú bình', 'emoji': '🍼'},
    {'value': 'Formula', 'label': 'Sữa công thức', 'emoji': '🥛'},
  ];

  bool get _isBreast => _feedingType == 'Breast';

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: '🍼 Thêm cữ bú',
      isLoading: _loading,
      onSave: _onSave,
      children: [
        _buildLabel('Hình thức bú'),
        const SizedBox(height: 10),
        Row(
          children: _feedingTypes.map((type) {
            final selected = _feedingType == type['value'];
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _feedingType = type['value']!;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primaryPastel
                        : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(type['emoji']!,
                          style: const TextStyle(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text(
                        type['label']!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Lượng sữa — ẩn khi bú trực tiếp (không đo ml)
        if (!_isBreast) ...[
          _buildLabel('Lượng sữa (ml)'),
          const SizedBox(height: 8),
          _buildTextField(_amountController, 'Ví dụ: 120',
              keyboardType: TextInputType.number),
          const SizedBox(height: 16),
        ],

        // Thời gian bắt đầu
        _buildLabel('Thời gian bắt đầu'),
        const SizedBox(height: 8),
        _buildTimePicker(
          context,
          _startTime,
          icon: Icons.play_circle_outline_rounded,
          iconColor: AppColors.primary,
          onChanged: (t) => setState(() {
            _startTime = t;
            if (_endTime != null && _endTime!.isBefore(_startTime)) {
              _endTime = _startTime.add(const Duration(minutes: 15));
            }
          }),
        ),
        const SizedBox(height: 16),

        // Thời gian kết thúc
        if (_endTime == null) ...[
          _buildLabel('Thời gian kết thúc (tuỳ chọn)'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final time = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(_startTime.add(const Duration(minutes: 15))),
                );
                if (time != null) {
                  setState(() {
                    _endTime = DateTime(
                      _startTime.year, _startTime.month, _startTime.day,
                      time.hour, time.minute,
                    );
                  });
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: const Text('Chọn thời gian kết thúc', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ),
          ),
          const SizedBox(height: 16),
        ] else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLabel('Thời gian kết thúc'),
              GestureDetector(
                onTap: () => setState(() => _endTime = null),
                child: const Text(
                  'Xoá',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildTimePicker(
            context,
            _endTime!,
            icon: Icons.stop_circle_outlined,
            iconColor: const Color(0xFFE91E63),
            onChanged: (t) => setState(() => _endTime = t),
          ),
          const SizedBox(height: 8),
          _DurationBadge(start: _startTime, end: _endTime!),
          const SizedBox(height: 16),
        ],

        _buildLabel('Ghi chú (tuỳ chọn)'),
        const SizedBox(height: 8),
        _buildTextField(_noteController, 'Ghi chú thêm...', maxLines: 2),
      ],
    );
  }

  Future<void> _onSave() async {
    setState(() => _loading = true);
    await context.read<TrackingCubit>().addFeeding(
          feedingType: _feedingType,
          amountML: _isBreast ? null : int.tryParse(_amountController.text),
          startTime: _startTime,
          endTime: _endTime,
          note: _noteController.text.isEmpty ? null : _noteController.text,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildTimePicker(
    BuildContext context,
    DateTime current, {
    required IconData icon,
    required Color iconColor,
    required void Function(DateTime) onChanged,
    String? placeholder,
  }) {
    return GestureDetector(
      onTap: () async {
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(current),
        );
        if (time != null) {
          onChanged(DateTime(
            _startTime.year, _startTime.month, _startTime.day,
            time.hour, time.minute,
          ));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 10),
            Text(
              placeholder ??
                  '${current.hour.toString().padLeft(2, '0')}:${current.minute.toString().padLeft(2, '0')}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: placeholder != null
                    ? AppColors.textHint
                    : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge hiện thời gian bú tổng cộng
class _DurationBadge extends StatelessWidget {
  final DateTime start;
  final DateTime end;
  const _DurationBadge({required this.start, required this.end});

  @override
  Widget build(BuildContext context) {
    final diff = end.difference(start);
    final mins = diff.inMinutes;
    final label = mins <= 0
        ? '⚠️ Giờ kết thúc phải sau giờ bắt đầu'
        : '⏱ Thời gian bú: ${mins >= 60 ? '${mins ~/ 60}h ' : ''}${mins % 60}p';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: mins <= 0
            ? AppColors.error.withValues(alpha: 0.1)
            : AppColors.primaryPastel,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: mins <= 0 ? AppColors.error : AppColors.primary,
        ),
      ),
    );
  }
}


/// Bottom sheet them giac ngu
class AddSleepSheet extends StatefulWidget {
  const AddSleepSheet({super.key});
  @override
  State<AddSleepSheet> createState() => _AddSleepSheetState();
}

class _AddSleepSheetState extends State<AddSleepSheet> {
  DateTime _sleepStart = DateTime.now();
  DateTime? _sleepEnd;
  String _quality = 'Good';
  final _noteController = TextEditingController();
  bool _loading = false;
  bool _isOngoing = true;

  static const _qualities = [
    {'value': 'Good', 'label': 'Ngủ ngon', 'emoji': '😊'},
    {'value': 'Fair', 'label': 'Bình thường', 'emoji': '😐'},
    {'value': 'Poor', 'label': 'Hay thức', 'emoji': '😫'},
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: '😴 Thêm giấc ngủ',
      isLoading: _loading,
      onSave: _onSave,
      children: [
        _buildLabel('Bắt đầu ngủ'),
        const SizedBox(height: 8),
        _buildTimePicker(context, _sleepStart, (t) => setState(() => _sleepStart = t)),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildLabel('Đang ngủ (chưa dậy)'),
            Switch(
              value: _isOngoing,
              onChanged: (v) => setState(() {
                _isOngoing = v;
                if (v) _sleepEnd = null;
              }),
              activeColor: AppColors.primary,
            ),
          ],
        ),
        if (!_isOngoing) ...[
          const SizedBox(height: 8),
          _buildLabel('Kết thúc ngủ'),
          const SizedBox(height: 8),
          _buildTimePicker(
            context,
            _sleepEnd ?? DateTime.now(),
            (t) => setState(() => _sleepEnd = t),
          ),
        ],
        const SizedBox(height: 16),
        _buildLabel('Chất lượng giấc ngủ'),
        const SizedBox(height: 10),
        Row(
          children: _qualities.map((q) {
            final selected = _quality == q['value'];
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _quality = q['value']!),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFE1BEE7) : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? const Color(0xFF9C27B0) : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(q['emoji']!, style: const TextStyle(fontSize: 20)),
                      const SizedBox(height: 4),
                      Text(q['label']!,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _buildLabel('Ghi chú'),
        const SizedBox(height: 8),
        _buildTextField(_noteController, 'Ghi chú thêm...', maxLines: 2),
      ],
    );
  }

  Future<void> _onSave() async {
    setState(() => _loading = true);
    await context.read<TrackingCubit>().addSleep(
          sleepStart: _sleepStart,
          sleepEnd: _isOngoing ? null : _sleepEnd,
          quality: _quality,
          note: _noteController.text.isEmpty ? null : _noteController.text,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildTimePicker(
    BuildContext context,
    DateTime current,
    void Function(DateTime) onChanged,
  ) {
    return GestureDetector(
      onTap: () async {
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(current),
        );
        if (time != null) {
          onChanged(DateTime(
            current.year, current.month, current.day,
            time.hour, time.minute,
          ));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.bedtime_rounded, color: Color(0xFF9C27B0), size: 20),
            const SizedBox(width: 10),
            Text(
              '${current.hour.toString().padLeft(2, '0')}:${current.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet them an dam
class AddSolidFoodSheet extends StatefulWidget {
  const AddSolidFoodSheet({super.key});
  @override
  State<AddSolidFoodSheet> createState() => _AddSolidFoodSheetState();
}

class _AddSolidFoodSheetState extends State<AddSolidFoodSheet> {
  final _foodNameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _foodType = 'Rau củ';
  String _reaction = 'Thích';
  DateTime _mealTime = DateTime.now();
  bool _loading = false;

  static const _foodTypes = ['Rau củ', 'Thịt', 'Cá', 'Trứng', 'Trái cây', 'Khác'];
  static const _reactions = [
    {'value': 'Thích', 'emoji': '😋'},
    {'value': 'Bình thường', 'emoji': '😐'},
    {'value': 'Không thích', 'emoji': '🙁'},
    {'value': 'Dị ứng', 'emoji': '🤒'},
  ];

  @override
  void dispose() {
    _foodNameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: '🥣 Thêm bữa ăn dặm',
      isLoading: _loading,
      onSave: _onSave,
      children: [
        _buildLabel('Tên thức ăn'),
        const SizedBox(height: 8),
        _buildTextField(_foodNameController, 'Ví dụ: Cháo cà rốt'),
        const SizedBox(height: 16),
        _buildLabel('Loại thức ăn'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _foodTypes.map((type) {
            final selected = _foodType == type;
            return GestureDetector(
              onTap: () => setState(() => _foodType = type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryPastel : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? AppColors.primary : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  type,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Lượng (gram)'),
                  const SizedBox(height: 8),
                  _buildTextField(_amountController, 'Ví dụ: 100',
                      keyboardType: TextInputType.number),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Giờ ăn'),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(_mealTime),
                      );
                      if (time != null) {
                        setState(() {
                          _mealTime = DateTime(
                            _mealTime.year, _mealTime.month, _mealTime.day,
                            time.hour, time.minute,
                          );
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded,
                              color: AppColors.primary, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            '${_mealTime.hour.toString().padLeft(2, '0')}:${_mealTime.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildLabel('Phản ứng của bé'),
        const SizedBox(height: 10),
        Row(
          children: _reactions.map((r) {
            final selected = _reaction == r['value'];
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _reaction = r['value']!),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFFFF9C4)
                        : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? Colors.amber : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(r['emoji']!, style: const TextStyle(fontSize: 20)),
                      const SizedBox(height: 4),
                      Text(r['value']!,
                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _buildLabel('Ghi chú'),
        const SizedBox(height: 8),
        _buildTextField(_noteController, 'Dị ứng, phản ứng đặc biệt...', maxLines: 2),
      ],
    );
  }

  Future<void> _onSave() async {
    setState(() => _loading = true);
    await context.read<TrackingCubit>().addSolidFood(
          mealTime: _mealTime,
          foodName: _foodNameController.text.isEmpty ? null : _foodNameController.text,
          foodType: _foodType,
          amountGram: int.tryParse(_amountController.text),
          reaction: _reaction,
          note: _noteController.text.isEmpty ? null : _noteController.text,
        );
    if (mounted) Navigator.of(context).pop();
  }
}

/// Bottom sheet them can nang
class AddWeightSheet extends StatefulWidget {
  const AddWeightSheet({super.key});
  @override
  State<AddWeightSheet> createState() => _AddWeightSheetState();
}

class _AddWeightSheetState extends State<AddWeightSheet> {
  final _weightController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetWrapper(
      title: '⚖️ Ghi cân nặng',
      isLoading: _loading,
      onSave: _onSave,
      children: [
        _buildLabel('Cân nặng (kg)'),
        const SizedBox(height: 8),
        _buildTextField(
          _weightController,
          'Ví dụ: 6.5',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFC8E6C9).withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Text('ℹ️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Nên cân bé vào buổi sáng trước khi ăn để kết quả chính xác nhất.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _onSave() async {
    final weight = double.tryParse(_weightController.text);
    if (weight == null) return;
    setState(() => _loading = true);
    await context.read<TrackingCubit>().addWeight(
          weightKg: weight,
          measuredAt: DateTime.now(),
        );
    if (mounted) Navigator.of(context).pop();
  }
}

// ── Shared Sheet Wrapper ──────────────────────────────────────────────────────

class _BottomSheetWrapper extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool isLoading;
  final Future<void> Function() onSave;

  const _BottomSheetWrapper({
    required this.title,
    required this.children,
    required this.isLoading,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Title
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            // Content
            ...children,
            const SizedBox(height: 24),
            // Save Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading ? null : onSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Lưu lại',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helper Builders ───────────────────────────────────────────────────────────

Widget _buildLabel(String text) => Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );

Widget _buildTextField(
  TextEditingController controller,
  String hint, {
  TextInputType keyboardType = TextInputType.text,
  int maxLines = 1,
}) =>
    TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
