import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../theme/am_theme_colors.dart';

/// Campo di testo personalizzato AutoMob.
/// Tutto è controllato dall'esterno: tipo, oscuramento, obbligatorietà.
///
/// Quando [obscureText] è true il campo è trattato come password: mostra da
/// solo un pulsante "occhietto" che alterna testo visibile/nascosto (stato
/// locale, gestito internamente — l'eventuale [suffixIcon] passato dall'esterno
/// viene ignorato in questo caso).
class AmTextField extends StatefulWidget {
  final String label;
  final String placeholder;
  final TextEditingController controller;
  final bool isRequired;
  final bool obscureText;
  final bool enabled;
  final int? maxLength;
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final ValueChanged<dynamic>? onChanged;
  final VoidCallback? onEditingComplete;

  /// Messaggio mostrato SOTTO il campo. Null = niente messaggio.
  /// Puo' essere un errore (rosso acceso) o un semplice avviso (rosso tenue):
  /// il colore lo decide `errorColor`.
  final String? errorText;

  /// Colore del messaggio sotto il campo. Default: rosso acceso (errore).
  final Color errorColor;

  /// Altezza fissa del box (testo centrato verticalmente). Null (default) =
  /// dimensione naturale di sempre (padding verticale 20), per non toccare
  /// l'aspetto dei campi gia' esistenti in app.
  final double? height;

  /// Colore applicato a [suffixIcon] (es. l'icona o l'unita' di misura "km"
  /// passata dall'esterno), se questa non fissa gia' un colore proprio.
  /// Null (default) = nessuna sovrascrittura.
  final Color? suffixIconColor;

  const AmTextField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.controller,
    required this.isRequired,
    required this.obscureText,
    required this.keyboardType,
    this.enabled = true,
    this.maxLength,
    this.suffixIcon,
    this.onChanged,
    this.onEditingComplete,
    this.errorText,
    this.errorColor = const Color(0xFFFF453A),
    this.height,
    this.suffixIconColor,
  });

  @override
  State<AmTextField> createState() => _AmTextFieldState();
}

class _AmTextFieldState extends State<AmTextField> {
  /// Stato locale del mascheramento. Parte dal valore richiesto dall'esterno
  /// e viene alternato dall'occhietto solo per i campi password.
  late final ValueNotifier<bool> _obscured = ValueNotifier(widget.obscureText);

  @override
  void dispose() {
    _obscured.dispose();
    super.dispose();
  }

  /// Suffisso da mostrare nel campo. Per i campi password è l'occhietto
  /// interattivo; altrimenti l'eventuale icona passata dall'esterno, colorata
  /// con [AmTextField.suffixIconColor] se impostato.
  Widget? _suffix(bool obscured) {
    if (!widget.obscureText) {
      final icon = widget.suffixIcon;
      if (icon == null || widget.suffixIconColor == null) return icon;
      return IconTheme.merge(
        data: IconThemeData(color: widget.suffixIconColor),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: widget.suffixIconColor),
          child: icon,
        ),
      );
    }
    return IconButton(
      onPressed: () => _obscured.value = !_obscured.value,
      splashRadius: 20,
      icon: HugeIcon(
        icon: obscured
            ? HugeIcons.strokeRoundedViewOffSlash
            : HugeIcons.strokeRoundedEye,
        color: AmThemeColors.of(context).textSecondary,
        size: 22,
        strokeWidth: 2.2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);

    return ValueListenableBuilder<bool>(
      valueListenable: _obscured,
      builder: (context, obscured, _) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Label superiore con asterisco condizionale
            RichText(
              text: TextSpan(
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
                children: [
                  TextSpan(text: widget.label.toUpperCase()),
                  if (widget.isRequired)
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: colors.info),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Box del TextField
            Container(
              key: const Key('am-text-field-box'),
              height: widget.height,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextFormField(
                controller: widget.controller,
                enabled: widget.enabled,
                maxLength: widget.maxLength,
                obscureText: obscured,
                keyboardType: widget.keyboardType,
                // I campi oscurati devono restare rigorosamente su una riga:
                // Flutter non consente `obscureText` insieme a `expands`.
                expands: widget.height != null && !widget.obscureText,
                maxLines: widget.height != null && !widget.obscureText
                    ? null
                    : 1,
                textAlignVertical: TextAlignVertical.center,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  contentPadding: widget.height != null
                      ? const EdgeInsets.symmetric(horizontal: 16)
                      : const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                  hintText: widget.placeholder,
                  hintStyle: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 16,
                  ),
                  filled: false,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.accent),
                  ),
                  suffixIcon: _suffix(obscured),
                  // Di default Flutter riserva 48x48 al suffixIcon (tap target
                  // minimo): con un box di altezza fissa (compatto) questo
                  // spinge l'icona fuori centro rispetto al testo. Rimuoviamo
                  // il minimo cosi' l'icona resta centrata nel box.
                  suffixIconConstraints: widget.height != null
                      ? const BoxConstraints()
                      : null,
                ),
                onChanged: widget.onChanged,
                onEditingComplete: widget.onEditingComplete,
              ),
            ),
            // Messaggio sotto il campo (errore rosso acceso o avviso rosso tenue).
            if (widget.errorText != null) ...[
              const SizedBox(height: 6),
              Text(
                widget.errorText!,
                style: TextStyle(
                  color: widget.errorColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
