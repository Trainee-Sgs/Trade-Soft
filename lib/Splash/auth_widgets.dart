import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryMid   = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Colors.white;
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF4A6380);
  static const textLight    = Color(0xFF8BA3BC);
  static const success      = Color(0xFF2E7D32);
  static const green        = Color(0xFF43A047);
  static const border       = Color(0xFFDDE6F0);
  static const inputBg      = Color(0xFFF4F8FF);
}

// ══════════════════════════════════════════════════════════════════════════════
//  SHARED AUTH WIDGETS
// ══════════════════════════════════════════════════════════════════════════════

// ── Gradient header ───────────────────────────────────────────────────────────


// ── Labeled input field ───────────────────────────────────────────────────────
class AuthField extends StatefulWidget {
  final String label, hint;
  final IconData icon;
  final bool obscure;
  final TextInputType kb;
  final TextEditingController? ctrl;
  final String? Function(String?)? validator;           // ✅ Added
  final int? maxLength;                                  // ✅ Added
  final List<TextInputFormatter>? inputFormatters;       // ✅ Added

  const AuthField({super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.kb = TextInputType.text,
    this.ctrl,
    this.validator,                                      // ✅ Added
    this.maxLength,                                      // ✅ Added
    this.inputFormatters,                                // ✅ Added
  });

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _hide = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.label,
          style: TextStyle(fontSize: sw * 0.031, fontWeight: FontWeight.w600,
              color: AppColors.textDark)),
      SizedBox(height: sh * 0.007),
      TextFormField(                                     // ✅ Changed: TextField → TextFormField
        controller: widget.ctrl,
        obscureText: _hide,
        keyboardType: widget.kb,
        validator: widget.validator,                     // ✅ Added
        maxLength: widget.maxLength,                     // ✅ Added
        inputFormatters: widget.inputFormatters,         // ✅ Added
        buildCounter: widget.maxLength != null           // ✅ Hides the counter text (e.g. "7/10")
            ? (_, {required currentLength, required isFocused, maxLength}) => null
            : null,
        style: TextStyle(fontSize: sw * 0.036, color: AppColors.textDark),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: TextStyle(color: AppColors.textLight, fontSize: sw * 0.033),
          filled: true,
          fillColor: AppColors.inputBg,
          prefixIcon: Icon(widget.icon, size: sw * 0.046, color: AppColors.primaryLight),
          suffixIcon: widget.obscure
              ? GestureDetector(
            onTap: () => setState(() => _hide = !_hide),
            child: Icon(
              _hide ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: sw * 0.044, color: AppColors.textLight,
            ),
          )
              : null,
          contentPadding: EdgeInsets.symmetric(
              horizontal: sw * 0.040, vertical: sh * 0.018),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(sw * 0.030),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(sw * 0.030),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(sw * 0.030),
            borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.8),
          ),
          errorBorder: OutlineInputBorder(             // ✅ Added — red border on error
            borderRadius: BorderRadius.circular(sw * 0.030),
            borderSide: const BorderSide(color: Colors.red, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(      // ✅ Added — red border focused on error
            borderRadius: BorderRadius.circular(sw * 0.030),
            borderSide: const BorderSide(color: Colors.red, width: 1.8),
          ),
          errorStyle: TextStyle(                       // ✅ Added — styled error message
            fontSize: sw * 0.028,
            color: Colors.red,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ]);
  }
}

// ── Primary gradient button ───────────────────────────────────────────────────
class PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final double sw, sh;
  const PrimaryBtn({super.key, required this.label, required this.onTap,
    required this.sw, required this.sh});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: sh * 0.019),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(sw * 0.030),
        boxShadow: [
          BoxShadow(color: AppColors.primaryLight.withOpacity(0.35),
              blurRadius: 14, offset: const Offset(0, 5)),
        ],
      ),
      child: Text(label,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white,
              fontSize: sw * 0.040, fontWeight: FontWeight.w700,
              letterSpacing: 0.3)),
    ),
  );
}

// ── OR divider ────────────────────────────────────────────────────────────────
class OrDivider extends StatelessWidget {
  final double sw;
  const OrDivider({super.key, required this.sw});

  @override
  Widget build(BuildContext context) => Row(children: [
    const Expanded(child: Divider(color: AppColors.border, thickness: 1)),
    Padding(
      padding: EdgeInsets.symmetric(horizontal: sw * 0.030),
      child: Text('OR', style: TextStyle(color: AppColors.textLight,
          fontSize: sw * 0.030, fontWeight: FontWeight.w600)),
    ),
    const Expanded(child: Divider(color: AppColors.border, thickness: 1)),
  ]);
}

// ── Outline button (Google etc.) ──────────────────────────────────────────────
class OutlineBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final String? image;
  final Color? iconColor;
  final VoidCallback onTap;
  final double sw, sh;

  const OutlineBtn({
    super.key,
    required this.label,
    this.icon,
    this.image,
    this.iconColor,
    required this.onTap,
    required this.sw,
    required this.sh,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: sh * 0.017),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(sw * 0.030),
        border: Border.all(color: AppColors.border, width: 1.4),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [

          image != null
              ? Image.asset(
            image!,
            height: 20,
            width: 20,
            fit: BoxFit.contain,
          )
              : Icon(
            icon,
            size: sw * 0.046,
            color: iconColor,
          ),

          SizedBox(width: sw * 0.022),

          Text(
            label,
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: sw * 0.036,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

// ── Remember me checkbox ──────────────────────────────────────────────────────
class RememberMe extends StatefulWidget {
  final double sw, sh;
  const RememberMe({super.key, required this.sw, required this.sh});
  @override State<RememberMe> createState() => _RememberMeState();
}

class _RememberMeState extends State<RememberMe> {
  bool _checked = false;
  @override
  Widget build(BuildContext context) => Row(children: [
    GestureDetector(
      onTap: () => setState(() => _checked = !_checked),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width:  widget.sw * 0.050,
        height: widget.sw * 0.050,
        decoration: BoxDecoration(
          color: _checked ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(widget.sw * 0.012),
          border: Border.all(
            color: _checked ? AppColors.primaryLight : AppColors.border,
            width: 1.5,
          ),
        ),
        child: _checked
            ? Icon(Icons.check_rounded, size: widget.sw * 0.032, color: Colors.white)
            : null,
      ),
    ),
    SizedBox(width: widget.sw * 0.022),
    Text('Remember me',
        style: TextStyle(fontSize: widget.sw * 0.032, color: AppColors.textMid)),
  ]);
}

// ── Signup step progress indicator ────────────────────────────────────────────
class SignupProgress extends StatelessWidget {
  final double sw, sh;
  const SignupProgress({super.key, required this.sw, required this.sh});

  @override
  Widget build(BuildContext context) {
    final labels = ['Personal', 'Business', 'Security'];
    return Row(
      children: List.generate(labels.length, (i) {
        final active = i == 0;
        final done   = false;
        return Expanded(
          child: Row(children: [
            if (i > 0)
              Expanded(
                child: Container(
                  height: 1.5,
                  color: done || active ? AppColors.primaryLight : AppColors.border,
                ),
              ),
            Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width:  sw * 0.072,
                height: sw * 0.072,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? AppColors.primaryLight
                      : done ? AppColors.green
                      : AppColors.inputBg,
                  border: Border.all(
                    color: active ? AppColors.primaryLight
                        : done ? AppColors.green
                        : AppColors.border,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: done
                      ? Icon(Icons.check_rounded, size: sw * 0.036, color: Colors.white)
                      : Text('${i + 1}',
                      style: TextStyle(
                        fontSize: sw * 0.030,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : AppColors.textLight,
                      )),
                ),
              ),
              SizedBox(height: sh * 0.005),
              Text(labels[i],
                  style: TextStyle(
                    fontSize: sw * 0.024,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                    color: active ? AppColors.primaryLight : AppColors.textLight,
                  )),
            ]),
            if (i < labels.length - 1)
              Expanded(
                child: Container(height: 1.5, color: AppColors.border),
              ),
          ]),
        );
      }),
    );
  }
}

// ── Password strength bar ─────────────────────────────────────────────────────
class PasswordStrength extends StatelessWidget {
  final double sw, sh;
  const PasswordStrength({super.key, required this.sw, required this.sh});

  @override
  Widget build(BuildContext context) {
    const level  = 2; // 0=weak 1=fair 2=medium 3=strong
    const colors = [Color(0xFFE53935), Color(0xFFFFA000),
      Color(0xFF1976D2), AppColors.green];
    const labels = ['Weak', 'Fair', 'Medium', 'Strong'];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Password Strength: ',
            style: TextStyle(fontSize: sw * 0.028, color: AppColors.textMid)),
        Text(labels[level],
            style: TextStyle(fontSize: sw * 0.028,
                fontWeight: FontWeight.w700, color: colors[level])),
      ]),
      SizedBox(height: sh * 0.007),
      Row(children: List.generate(4, (i) => Expanded(
        child: Container(
          margin: EdgeInsets.only(right: i < 3 ? sw * 0.016 : 0),
          height: sh * 0.007,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(sw * 0.020),
            color: i <= level ? colors[level] : AppColors.border,
          ),
        ),
      ))),
    ]);
  }
}

// ── Terms & Privacy checkbox ──────────────────────────────────────────────────
class TermsRow extends StatefulWidget {
  final double sw, sh;
  const TermsRow({super.key, required this.sw, required this.sh});
  @override State<TermsRow> createState() => _TermsRowState();
}

class _TermsRowState extends State<TermsRow> {
  bool _checked = false;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      GestureDetector(
        onTap: () => setState(() => _checked = !_checked),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width:  widget.sw * 0.050,
          height: widget.sw * 0.050,
          decoration: BoxDecoration(
            color: _checked ? AppColors.primaryLight : Colors.transparent,
            borderRadius: BorderRadius.circular(widget.sw * 0.012),
            border: Border.all(
              color: _checked ? AppColors.primaryLight : AppColors.border,
              width: 1.5,
            ),
          ),
          child: _checked
              ? Icon(Icons.check_rounded, size: widget.sw * 0.032, color: Colors.white)
              : null,
        ),
      ),
      SizedBox(width: widget.sw * 0.022),
      Expanded(
        child: RichText(
          text: TextSpan(
            style: TextStyle(fontSize: widget.sw * 0.030, color: AppColors.textMid),
            children: [
              const TextSpan(text: 'I agree to the '),
              TextSpan(text: 'Terms of Service',
                  style: const TextStyle(color: AppColors.primaryLight,
                      fontWeight: FontWeight.w700)),
              const TextSpan(text: ' and '),
              TextSpan(text: 'Privacy Policy',
                  style: const TextStyle(color: AppColors.primaryLight,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    ],
  );
}