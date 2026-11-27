import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/theme/app_theme.dart';
import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/providers/category/category_provider.dart';

class AddCategoryDialog extends StatefulWidget {
  const AddCategoryDialog({super.key});

  static Future<Category?> show(BuildContext context) {
    return showDialog<Category>(
      context: context,
      builder: (_) => const AddCategoryDialog(),
    );
  }

  @override
  State<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<AddCategoryDialog> {
  final TextEditingController _nameController = TextEditingController();
  int _selectedColor = AppTheme.categoryColorPalette.first;
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Vui lòng nhập tên nhãn');
      return;
    }

    final categoryProvider = context.read<CategoryProvider>();
    final exists = categoryProvider.categories.any(
      (c) => c.name.toLowerCase() == name.toLowerCase(),
    );
    if (exists) {
      setState(() => _errorText = 'Nhãn này đã tồn tại');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final created = await categoryProvider.addCategory(
      name: name,
      colorValue: _selectedColor,
    );

    if (!mounted) return;
    if (created == null) {
      setState(() {
        _isSaving = false;
        _errorText = categoryProvider.error ?? 'Không thể tạo nhãn';
      });
      return;
    }

    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AlertDialog(
      title: const Text(
        'Tạo nhãn mới',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              maxLength: 24,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _isSaving ? null : _submit(),
              decoration: InputDecoration(
                labelText: 'Tên nhãn',
                hintText: 'Ví dụ: Hóa đơn, Môn Toán...',
                errorText: _errorText,
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'MÀU VIỀN NHÃN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: AppTheme.categoryColorPalette.map((colorHex) {
                final isSelected = _selectedColor == colorHex;
                final color = Color(colorHex);
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = colorHex),
                  child: AnimatedScale(
                    scale: isSelected ? 1.12 : 1.0,
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected
                              ? (isDark ? Colors.white : Colors.black)
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(
                  'Lưu nhãn',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
        ),
      ],
    );
  }
}
