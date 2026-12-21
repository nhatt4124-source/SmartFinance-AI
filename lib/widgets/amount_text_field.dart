import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';

class AmountTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool autoFocus;
  final ValueChanged<int>? onChanged;

  const AmountTextField({
    super.key,
    required this.controller,
    this.label = 'Số tiền',
    this.hint = '0',
    this.autoFocus = false,
    this.onChanged,
  });

  @override
  State<AmountTextField> createState() => _AmountTextFieldState();
}

class _AmountTextFieldState extends State<AmountTextField> {
  final NumberFormat _formatter = NumberFormat.decimalPattern('vi_VN');

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_formatInput);
  }

  void _formatInput() {
    final text = widget.controller.text;
    final clean = text.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.isEmpty) return;

    final number = int.tryParse(clean);
    if (number != null) {
      widget.onChanged?.call(number);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      autofocus: widget.autoFocus,
      keyboardType: TextInputType.number,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        _CurrencyTextInputFormatter(_formatter),
      ],
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.attach_money_rounded, color: AppColors.primary),
        suffixText: 'VNĐ',
        suffixStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
      validator: (val) {
        if (val == null || val.trim().isEmpty) {
          return 'Vui lòng nhập số tiền.';
        }
        final clean = val.replaceAll(RegExp(r'[^\d]'), '');
        final num = int.tryParse(clean) ?? 0;
        if (num <= 0) {
          return 'Số tiền phải lớn hơn 0.';
        }
        return null;
      },
    );
  }
}

class _CurrencyTextInputFormatter extends TextInputFormatter {
  final NumberFormat formatter;

  _CurrencyTextInputFormatter(this.formatter);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final clean = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    final number = int.tryParse(clean);
    if (number == null) {
      return oldValue;
    }

    final newFormatted = formatter.format(number);

    return TextEditingValue(
      text: newFormatted,
      selection: TextSelection.collapsed(offset: newFormatted.length),
    );
  }
}

