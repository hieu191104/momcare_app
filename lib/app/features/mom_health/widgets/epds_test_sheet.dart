import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/mom_health_cubit.dart';

class EpdsTestSheet extends StatefulWidget {
  const EpdsTestSheet({Key? key}) : super(key: key);

  @override
  State<EpdsTestSheet> createState() => _EpdsTestSheetState();
}

class _EpdsTestSheetState extends State<EpdsTestSheet> {
  int _currentQuestionIndex = 0;
  final List<int> _answers = List.filled(10, -1);
  final _notesController = TextEditingController();
  bool _isFinished = false;

  final List<Map<String, dynamic>> _questions = [
    {
      'question': '1. Tôi đã có thể cười và nhận ra khía cạnh khôi hài của mọi việc:',
      'options': [
        {'text': 'Vẫn luôn như vậy', 'score': 0},
        {'text': 'Không hẳn được nhiều như thế nữa', 'score': 1},
        {'text': 'Chắc chắn ít hơn nhiều', 'score': 2},
        {'text': 'Không được chút nào cả', 'score': 3},
      ]
    },
    {
      'question': '2. Tôi đã có thể mong đợi một cách vui vẻ những điều sắp đến:',
      'options': [
        {'text': 'Vẫn như thường lệ', 'score': 0},
        {'text': 'Có phần ít hơn thường lệ', 'score': 1},
        {'text': 'Chắc chắn ít hơn thường lệ', 'score': 2},
        {'text': 'Hầu như không chút nào cả', 'score': 3},
      ]
    },
    {
      'question': '3. Tôi đã tự trách mình một cách vô lý khi có việc gì xảy ra không như ý:',
      'options': [
        {'text': 'Vâng, hầu như lúc nào cũng vậy', 'score': 3},
        {'text': 'Vâng, đôi khi cũng có', 'score': 2},
        {'text': 'Không thường xuyên lắm', 'score': 1},
        {'text': 'Không bao giờ', 'score': 0},
      ]
    },
    {
      'question': '4. Tôi đã cảm thấy lo lắng hoặc băn khoăn mà không có lý do chính đáng:',
      'options': [
        {'text': 'Không chút nào cả', 'score': 0},
        {'text': 'Rất hiếm khi', 'score': 1},
        {'text': 'Vâng đôi khi', 'score': 2},
        {'text': 'Vâng thường xuyên', 'score': 3},
      ]
    },
    {
      'question': '5. Tôi đã cảm thấy hoảng hốt hoặc hoang mang vô cớ:',
      'options': [
        {'text': 'Vâng, khá nhiều lần', 'score': 3},
        {'text': 'Vâng đôi khi', 'score': 2},
        {'text': 'Không, không nhiều lắm', 'score': 1},
        {'text': 'Không chút nào cả', 'score': 0},
      ]
    },
    {
      'question': '6. Việc chăm sóc gia đình và con cái trở nên quá tải đối với tôi:',
      'options': [
        {'text': 'Vâng, hầu như tôi không thể giải quyết nổi', 'score': 3},
        {'text': 'Vâng, thỉnh thoảng tôi cảm thấy không giải quyết tốt như thường lệ', 'score': 2},
        {'text': 'Không, hầu hết mọi việc tôi vẫn giải quyết tốt', 'score': 1},
        {'text': 'Không, tôi vẫn tự lo liệu tốt như mọi khi', 'score': 0},
      ]
    },
    {
      'question': '7. Tôi đã cảm thấy không vui vẻ tới mức khó ngủ:',
      'options': [
        {'text': 'Vâng, hầu như lúc nào cũng vậy', 'score': 3},
        {'text': 'Vâng thường xuyên', 'score': 2},
        {'text': 'Không nhiều lắm', 'score': 1},
        {'text': 'Không chút nào cả', 'score': 0},
      ]
    },
    {
      'question': '8. Tôi đã cảm thấy buồn bã hoặc kiệt quệ:',
      'options': [
        {'text': 'Vâng, hầu như lúc nào cũng vậy', 'score': 3},
        {'text': 'Vâng thường xuyên', 'score': 2},
        {'text': 'Không thường xuyên lắm', 'score': 1},
        {'text': 'Không chút nào cả', 'score': 0},
      ]
    },
    {
      'question': '9. Tôi đã cảm thấy bất hạnh tới mức phát khóc:',
      'options': [
        {'text': 'Vâng, hầu như lúc nào cũng vậy', 'score': 3},
        {'text': 'Vâng thường xuyên', 'score': 2},
        {'text': 'Chỉ đôi khi thôi', 'score': 1},
        {'text': 'Không bao giờ', 'score': 0},
      ]
    },
    {
      'question': '10. Ý nghĩ muốn tự hại mình đã xuất hiện trong tâm trí tôi:',
      'options': [
        {'text': 'Vâng, khá thường xuyên', 'score': 3},
        {'text': 'Thỉnh thoảng', 'score': 2},
        {'text': 'Hầu như không bao giờ', 'score': 1},
        {'text': 'Không bao giờ', 'score': 0},
      ]
    },
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  int get _totalScore {
    return _answers.where((s) => s != -1).reduce((val, elem) => val + elem);
  }

  void _nextQuestion() {
    if (_answers[_currentQuestionIndex] == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn một câu trả lời')),
      );
      return;
    }

    if (_currentQuestionIndex < 9) {
      setState(() {
        _currentQuestionIndex++;
      });
    } else {
      setState(() {
        _isFinished = true;
      });
    }
  }

  void _prevQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
      });
    }
  }

  void _submitTest() {
    context.read<MomHealthCubit>().submitEpdsTest(
      answers: _answers,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );
    Navigator.pop(context);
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
        heightFactor: 0.8,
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
                    'Đánh Giá Trầm Cảm EPDS',
                    style: theme.textTheme.titleMedium?.copyWith(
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

            // Content
            Expanded(
              child: _isFinished ? _buildResultScreen(theme) : _buildQuestionScreen(theme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionScreen(ThemeData theme) {
    final question = _questions[_currentQuestionIndex];
    final selectedScore = _answers[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / 10;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Progress bar & Counter
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Câu ${_currentQuestionIndex + 1} trên 10',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.pink.shade700,
                ),
              ),
              Text(
                '${((_currentQuestionIndex + 1) / 10 * 100).toInt()}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.pink.shade50,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.pink.shade400),
            borderRadius: BorderRadius.circular(10),
            minHeight: 6,
          ),
          const SizedBox(height: 24),

          // Question Text
          Text(
            question['question'] as String,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

          // Options List
          Expanded(
            child: ListView(
              children: (question['options'] as List<Map<String, dynamic>>).map((opt) {
                final isSelected = selectedScore == opt['score'];
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _answers[_currentQuestionIndex] = opt['score'] as int;
                      });
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.pink.shade50 : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? Colors.pink.shade300 : Colors.grey.shade200,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                            color: isSelected ? Colors.pink.shade400 : Colors.grey.shade400,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              opt['text'] as String,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? Colors.pink.shade900 : Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Action Navigation
          Row(
            children: [
              if (_currentQuestionIndex > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: _prevQuestion,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.pink.shade700,
                      side: BorderSide(color: Colors.pink.shade300, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Quay lại', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              if (_currentQuestionIndex > 0) const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _nextQuestion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink.shade400,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    _currentQuestionIndex == 9 ? 'Hoàn thành' : 'Tiếp theo',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultScreen(ThemeData theme) {
    final score = _totalScore;
    
    Color riskColor;
    String riskTitle;
    String riskDesc;
    IconData riskIcon;

    if (score >= 13) {
      riskColor = const Color(0xFFEF5350); // Red
      riskTitle = 'Nguy cơ trầm cảm rất cao';
      riskDesc = 'Mức điểm này cho thấy bạn đang chịu áp lực tâm lý cực kỳ lớn. Xin vui lòng chia sẻ với gia đình và tìm kiếm sự hỗ trợ chuyên nghiệp sớm nhất có thể.';
      riskIcon = Icons.warning_amber_rounded;
    } else if (score >= 9) {
      riskColor = const Color(0xFFFFB74D); // Orange
      riskTitle = 'Có dấu hiệu trầm cảm nhẹ';
      riskDesc = 'Điểm số cho thấy mẹ đang gặp căng thẳng hoặc lo âu tích tụ. Nên nghỉ ngơi nhiều hơn, nói chuyện với người thân và theo dõi thêm.';
      riskIcon = Icons.error_outline_rounded;
    } else {
      riskColor = const Color(0xFF4DB6AC); // Teal
      riskTitle = 'Trạng thái tâm lý bình thường';
      riskDesc = 'Chúc mừng mẹ! Điểm số tâm lý của mẹ hiện ở mức an toàn. Hãy cố gắng duy trì tinh thần vui tươi này nhé.';
      riskIcon = Icons.check_circle_outline_rounded;
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      children: [
        // Score Circle
        Center(
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: riskColor.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: riskColor, width: 3),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  score.toString(),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: riskColor,
                  ),
                ),
                Text(
                  '/30 điểm',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Risk Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: riskColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: riskColor.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(riskIcon, color: riskColor),
                  const SizedBox(width: 8),
                  Text(
                    riskTitle,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: riskColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                riskDesc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Colors.black87,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Add Notes
        Text(
          'Mẹ có ghi chú thêm gì về tâm trạng hiện tại?',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Nhập ghi chú hoặc suy nghĩ thầm kín tại đây...',
            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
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
        ),
        const SizedBox(height: 32),

        // Submit Button
        ElevatedButton(
          onPressed: _submitTest,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.pink.shade400,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text(
            'Lưu kết quả & Gửi phân tích',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        
        TextButton(
          onPressed: () {
            setState(() {
              _isFinished = false;
              _currentQuestionIndex = 0;
              _answers.fillRange(0, 10, -1);
            });
          },
          child: Text(
            'Làm lại bài kiểm tra',
            style: TextStyle(color: Colors.pink.shade600, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
