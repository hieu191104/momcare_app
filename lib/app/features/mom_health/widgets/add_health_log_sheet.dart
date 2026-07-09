import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/models/mom_health_models.dart';
import '../cubit/mom_health_cubit.dart';

class AddHealthLogSheet extends StatefulWidget {
  const AddHealthLogSheet({Key? key}) : super(key: key);

  @override
  State<AddHealthLogSheet> createState() => _AddHealthLogSheetState();
}

class _AddHealthLogSheetState extends State<AddHealthLogSheet> {
  final _formKey = GlobalKey<FormState>();

  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();
  final _heartRateController = TextEditingController();
  final _tempController = TextEditingController();
  final _weightController = TextEditingController();
  final _fluidController = TextEditingController();
  final _sleepController = TextEditingController();
  final _noteController = TextEditingController();

  String? _selectedLochiaAmount;
  String? _selectedLochiaColor;
  int _woundPainLevel = 0;
  String _selectedMood = 'Bình thường';

  final List<String> _lochiaAmounts = ['Không có', 'Ít', 'Vừa', 'Nhiều'];
  final List<String> _lochiaColors = ['Không có', 'Đỏ tươi', 'Hồng/Nâu', 'Vàng/Trắng'];
  final List<String> _moods = ['Vui vẻ', 'Bình thường', 'Mệt mỏi', 'Lo lắng', 'Buồn bã'];

  final Map<String, bool> _symptomsMap = {
    'Sốt (>38°C)': false,
    'Co thắt tử cung mạnh': false,
    'Vết mổ sưng đỏ/rỉ dịch': false,
    'Chảy máu âm đạo bất thường': false,
    'Đau đầu/Chóng mặt dữ dội': false,
    'Sưng vú/Tắc tia sữa': false,
  };

  @override
  void dispose() {
    _systolicController.dispose();
    _diastolicController.dispose();
    _heartRateController.dispose();
    _tempController.dispose();
    _weightController.dispose();
    _fluidController.dispose();
    _sleepController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submitLog() {
    if (_formKey.currentState!.validate()) {
      final systolic = int.tryParse(_systolicController.text);
      final diastolic = int.tryParse(_diastolicController.text);
      final heartRate = int.tryParse(_heartRateController.text);
      final temp = double.tryParse(_tempController.text);
      final weight = double.tryParse(_weightController.text);
      final fluid = int.tryParse(_fluidController.text);
      final sleep = double.tryParse(_sleepController.text);

      final symptomsList = _symptomsMap.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList();
      final symptomsString = symptomsList.isEmpty ? null : symptomsList.join(', ');

      final newLog = MomHealthLogModel(
        id: '',
        motherId: '',
        bloodPressureSystolic: systolic,
        bloodPressureDiastolic: diastolic,
        heartRate: heartRate,
        temperature: temp,
        weight: weight,
        lochiaAmount: _selectedLochiaAmount,
        lochiaColor: _selectedLochiaColor,
        woundPainLevel: _woundPainLevel,
        mood: _selectedMood,
        fluidIntakeMl: fluid,
        sleepHours: sleep,
        symptoms: symptomsString,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        loggedAt: DateTime.now(),
        createdAt: DateTime.now(),
      );

      context.read<MomHealthCubit>().addMomHealthLog(newLog);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: Column(
          children: [
            // Handle bar
            const SizedBox(height: 12),
            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 16),
            
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Nhật Ký Sức Khỏe Mẹ',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.pink.shade700,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            
            // Scrollable Form
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  children: [
                    // Section 1: Vital Signs
                    _buildSectionHeader('1. Thông số sinh tồn & Thể chất'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _systolicController,
                            label: 'HA Tâm thu (mmHg)',
                            hint: 'Ví dụ: 120',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _diastolicController,
                            label: 'HA Tâm trương (mmHg)',
                            hint: 'Ví dụ: 80',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _tempController,
                            label: 'Nhiệt độ (°C)',
                            hint: 'Ví dụ: 36.5',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _weightController,
                            label: 'Cân nặng (kg)',
                            hint: 'Ví dụ: 55.4',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _heartRateController,
                            label: 'Nhịp tim (lần/phút)',
                            hint: 'Ví dụ: 75',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Container()), // Empty placeholder
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Section 2: Wound & Lochia
                    _buildSectionHeader('2. Trạng thái hồi phục'),
                    const SizedBox(height: 12),
                    Text(
                      'Mức độ đau vết mổ/vết khâu tầng sinh môn: $_woundPainLevel/10',
                      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                    ),
                    Slider(
                      value: _woundPainLevel.toDouble(),
                      min: 0,
                      max: 10,
                      divisions: 10,
                      activeColor: Colors.pink.shade300,
                      inactiveColor: Colors.pink.shade50,
                      label: _woundPainLevel.toString(),
                      onChanged: (val) {
                        setState(() {
                          _woundPainLevel = val.toInt();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildChipSelect(
                      title: 'Lượng sản dịch (Lochia)',
                      options: _lochiaAmounts,
                      selectedValue: _selectedLochiaAmount,
                      onSelected: (val) => setState(() => _selectedLochiaAmount = val),
                    ),
                    const SizedBox(height: 12),
                    _buildChipSelect(
                      title: 'Màu sắc sản dịch',
                      options: _lochiaColors,
                      selectedValue: _selectedLochiaColor,
                      onSelected: (val) => setState(() => _selectedLochiaColor = val),
                    ),
                    const SizedBox(height: 20),

                    // Section 3: Daily habits
                    _buildSectionHeader('3. Sinh hoạt & Ăn uống'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _fluidController,
                            label: 'Lượng nước uống (ml)',
                            hint: 'Ví dụ: 2000',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _sleepController,
                            label: 'Thời gian ngủ (giờ)',
                            hint: 'Ví dụ: 7.5',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Section 4: Symptoms
                    _buildSectionHeader('4. Triệu chứng bất thường'),
                    const SizedBox(height: 8),
                    ..._symptomsMap.keys.map((symptom) {
                      return CheckboxListTile(
                        title: Text(symptom, style: const TextStyle(fontSize: 14)),
                        value: _symptomsMap[symptom],
                        activeColor: Colors.pink.shade400,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) {
                          setState(() {
                            _symptomsMap[symptom] = val ?? false;
                          });
                        },
                      );
                    }).toList(),
                    const SizedBox(height: 16),

                    // Section 5: Note
                    _buildSectionHeader('5. Ghi chú thêm'),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _noteController,
                      label: 'Ghi chú triệu chứng hoặc lo lắng...',
                      hint: 'Nhập tại đây...',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 32),
                    
                    // Action Buttons
                    ElevatedButton(
                      onPressed: _submitLog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pink.shade400,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        'Lưu Nhật Ký Sức Khỏe',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Colors.pink.shade800,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: Colors.pink.shade400, fontSize: 13),
        hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.pink.shade400, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _buildChipSelect({
    required String title,
    required List<String> options,
    required String? selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.black87),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: options.map((option) {
            final isSelected = option == selectedValue;
            return ChoiceChip(
              label: Text(option),
              selected: isSelected,
              selectedColor: Colors.pink.shade50,
              checkmarkColor: Colors.pink.shade700,
              labelStyle: TextStyle(
                color: isSelected ? Colors.pink.shade900 : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
              onSelected: (selected) {
                if (selected) {
                  onSelected(option);
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
