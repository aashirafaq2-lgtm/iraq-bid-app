import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../services/storage_service.dart';

/// One-time "complete your delivery address" prompt.
///
/// Shown only to signed-in customers whose account has no city or address
/// saved in the database (older accounts / iOS sign-ups that missed it).
/// Values are written through the real PATCH /auth/profile endpoint.
class AddressPrompt {
  static bool _shownThisSession = false;

  static const List<String> _governorates = [
    'Baghdad', 'Basra', 'Erbil', 'Najaf', 'Karbala', 'Sulaymaniyah',
    'Kirkuk', 'Mosul', 'Duhok', 'Anbar', 'Diyala', 'Babylon', 'Wasit',
    'Dhi Qar', 'Maysan', 'Muthanna', 'Qadisiyyah', 'Saladin',
  ];

  static Future<void> maybeShow(BuildContext context) async {
    if (_shownThisSession) return;
    try {
      if (!await StorageService.isLoggedIn()) return;
      final user = await apiService.getProfile();
      final hasCity = (user.city ?? '').trim().isNotEmpty;
      final hasAddress = (user.area ?? '').trim().isNotEmpty;
      if (hasCity && hasAddress) return;
      if (!context.mounted) return;
      _shownThisSession = true;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _AddressDialog(
          initialCity: hasCity ? user.city : null,
          initialAddress: user.area ?? '',
        ),
      );
    } catch (_) {
      // Silent: never block the home screen because of this prompt.
    }
  }
}

class _AddressDialog extends StatefulWidget {
  final String? initialCity;
  final String initialAddress;
  const _AddressDialog({this.initialCity, this.initialAddress = ''});

  @override
  State<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<_AddressDialog> {
  late final TextEditingController _addressCtrl;
  String? _city;
  bool _saving = false;
  String? _error;

  bool get _ar => LanguageService.isArabic;

  @override
  void initState() {
    super.initState();
    _addressCtrl = TextEditingController(text: widget.initialAddress);
    _city = AddressPrompt._governorates.contains(widget.initialCity)
        ? widget.initialCity
        : null;
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final address = _addressCtrl.text.trim();
    if (_city == null || address.length < 3) {
      setState(() => _error = _ar
          ? 'يرجى اختيار المحافظة وكتابة العنوان بالتفصيل'
          : 'Please choose your city and enter your full address');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await apiService.updateProfile(city: _city, address: address);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = _ar
              ? 'تعذر حفظ العنوان. حاول مرة أخرى.'
              : 'Could not save address. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _ar ? TextDirection.rtl : TextDirection.ltr,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.location_on_rounded, color: Color(0xFFEA580C)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _ar ? 'أكمل عنوان التوصيل' : 'Complete your delivery address',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _ar
                    ? 'نحتاج عنوانك الكامل لتوصيل المنتجات التي تفوز بها.'
                    : 'We need your full address to deliver the items you win.',
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _city,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: _ar ? 'المحافظة' : 'City / Governorate',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: AddressPrompt._governorates
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: _saving ? null : (v) => setState(() => _city = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _addressCtrl,
                enabled: !_saving,
                minLines: 2,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _ar ? 'العنوان بالتفصيل' : 'Full address (area, street, landmark)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12.5)),
              ],
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEA580C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_ar ? 'حفظ العنوان' : 'Save Address',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}
