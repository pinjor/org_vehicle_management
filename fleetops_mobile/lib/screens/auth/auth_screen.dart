import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../state/auth_state.dart';
import '../../theme/fleet_theme.dart';
import '../../utils/mobile.dart';
import '../../utils/phone.dart';

class _DemoUser {
  const _DemoUser({
    required this.id,
    required this.role,
    required this.name,
    required this.detail,
    required this.phone,
    required this.password,
    required this.badge,
  });

  final String id;
  final String role;
  final String name;
  final String detail;
  final String phone;
  final String password;
  final Color badge;
}

/// Same demos as web `auth.tsx`.
const _demoUsers = [
  _DemoUser(
    id: 'admin',
    role: 'Transport Admin',
    name: 'Transport Admin',
    detail: 'Trips, fleet & maintenance',
    phone: '1711000001',
    password: 'admin123',
    badge: Color(0xFF1D4ED8),
  ),
  _DemoUser(
    id: 'employee',
    role: 'Employee',
    name: 'Nusrat Jahan',
    detail: 'Request & track rides',
    phone: '1712000003',
    password: 'emp123',
    badge: Color(0xFF0F766E),
  ),
  _DemoUser(
    id: 'driver',
    role: 'Driver',
    name: 'Karim Hassan',
    detail: 'Assigned trips & navigation',
    phone: '1712000002',
    password: 'driver123',
    badge: Color(0xFFC2410C),
  ),
];

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _demoBusyId;
  bool _needSignup = false;
  bool _showPassword = false;
  String? _hint;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _locked => _busy || _demoBusyId != null;

  Future<void> _continue() async {
    final auth = context.read<AuthState>();
    final local = maskBdPhoneInput(_phone.text);
    if (!isValidBdPhone(local)) {
      setState(() => _hint = 'Enter a valid Bangladesh mobile');
      return;
    }
    setState(() {
      _busy = true;
      _hint = null;
    });
    try {
      if (_password.text.isNotEmpty) {
        await auth.login(local, _password.text);
        return;
      }
      final lookup = await auth.lookupRoster(local);
      final allowed = lookup['allowed'] == true;
      final reason = lookup['reason'] as String?;
      if (allowed) {
        setState(() {
          _needSignup = true;
          _hint = 'Your phone is on the roster. Choose a password (6+ chars).';
        });
      } else if (reason == 'already_registered') {
        setState(() {
          _needSignup = false;
          _hint = 'Enter your password';
        });
      } else {
        setState(() => _hint = 'This phone is not on the admin roster.');
      }
    } catch (e) {
      setState(() => _hint = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitSignup() async {
    final auth = context.read<AuthState>();
    final local = maskBdPhoneInput(_phone.text);
    if (_password.text.length < 6) {
      setState(() => _hint = 'Password needs at least 6 characters');
      return;
    }
    setState(() {
      _busy = true;
      _hint = null;
    });
    try {
      await auth.signup(local, _password.text);
    } catch (e) {
      setState(() => _hint = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _demoSignIn(_DemoUser user) async {
    if (_locked) return;
    setState(() {
      _demoBusyId = user.id;
      _busy = true;
      _hint = null;
      _needSignup = false;
      _phone.text = user.phone;
      _password.text = user.password;
    });
    try {
      await context.read<AuthState>().login(user.phone, user.password);
    } catch (e) {
      if (mounted) setState(() => _hint = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _demoBusyId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _needSignup ? 'Set password' : 'Sign in';
    final desc = _needSignup
        ? 'Your phone is on the admin roster. Choose a password with at least 6 characters.'
        : "Use your roster mobile number. First time? Leave password blank and continue — we'll take you to set one.";

    return Scaffold(
      backgroundColor: FleetTheme.background,
      resizeToAvoidBottomInset: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -1.05),
            radius: 1.15,
            colors: [Color(0x1A1A1A1A), Color(0x00F6F6F6)],
          ),
          color: FleetTheme.background,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final illusH = MobileLayout.authIllusHeight(context);
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: FleetTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: FleetTheme.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              color: FleetTheme.hero,
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: illusH,
                                    child: SvgPicture.asset(
                                      _needSignup
                                          ? 'assets/svgs/undraw_enter-password_1kl4.svg'
                                          : 'assets/svgs/7533750_3676661.svg',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _needSignup
                                        ? 'Set a password to finish signup.'
                                        : 'Plan trips & manage your fleet in one place.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.78),
                                      fontSize: 13,
                                      height: 1.4,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 22,
                                      letterSpacing: -0.3,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    desc,
                                    style: const TextStyle(
                                      color: FleetTheme.mutedFg,
                                      fontSize: 13.5,
                                      height: 1.45,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text('Mobile number', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  const SizedBox(height: 6),
                                  _PhoneField(controller: _phone, enabled: !_locked),
                                  const SizedBox(height: 12),
                                  const Text('Password', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  if (!_needSignup)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2, bottom: 6),
                                      child: Text(
                                        "Leave blank if you haven't created an account yet",
                                        style: TextStyle(fontSize: 12, color: FleetTheme.mutedFg),
                                      ),
                                    )
                                  else
                                    const SizedBox(height: 6),
                                  _PasswordField(
                                    controller: _password,
                                    enabled: !_locked,
                                    show: _showPassword,
                                    onToggle: () => setState(() => _showPassword = !_showPassword),
                                  ),
                                  if (_hint != null) ...[
                                    const SizedBox(height: 10),
                                    Text(_hint!, style: const TextStyle(color: FleetTheme.mutedFg, fontSize: 13)),
                                  ],
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    height: 48,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: FleetTheme.primary,
                                        foregroundColor: FleetTheme.primaryFg,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                      ),
                                      onPressed: _locked
                                          ? null
                                          : () {
                                              if (_needSignup) {
                                                _submitSignup();
                                              } else {
                                                _continue();
                                              }
                                            },
                                      child: Text(
                                        _busy && _demoBusyId == null
                                            ? 'Please wait…'
                                            : (_needSignup ? 'Create account' : 'Continue'),
                                      ),
                                    ),
                                  ),
                                  if (!_needSignup) ...[
                                    const SizedBox(height: 16),
                                    const Divider(height: 1, color: Color(0x33999999)),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'DEMO QUICK SIGN-IN',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                        color: FleetTheme.mutedFg,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ..._demoUsers.map((u) => _DemoCard(
                                          user: u,
                                          busy: _demoBusyId == u.id,
                                          disabled: _locked,
                                          onTap: () => _demoSignIn(u),
                                        )),
                                    const SizedBox(height: 8),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller, required this.enabled});
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: FleetTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FleetTheme.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: FleetTheme.muted,
              borderRadius: BorderRadius.horizontal(left: Radius.circular(11)),
            ),
            child: const Text('+880', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              onChanged: (v) {
                final m = maskBdPhoneInput(v);
                if (m != v) {
                  controller.value = TextEditingValue(
                    text: m,
                    selection: TextSelection.collapsed(offset: m.length),
                  );
                }
              },
              decoration: const InputDecoration(
                hintText: '1XXXXXXXXX',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.enabled,
    required this.show,
    required this.onToggle,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool show;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: FleetTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FleetTheme.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              obscureText: !show,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Password',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
          ),
          IconButton(
            onPressed: enabled ? onToggle : null,
            icon: Icon(show ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
          ),
        ],
      ),
    );
  }
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({
    required this.user,
    required this.busy,
    required this.disabled,
    required this.onTap,
  });

  final _DemoUser user;
  final bool busy;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final initial = user.name.isNotEmpty ? user.name.substring(0, 1).toUpperCase() : '?';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: FleetTheme.searchFill,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: busy ? FleetTheme.primary : FleetTheme.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: user.badge.withValues(alpha: 0.18),
                  foregroundColor: user.badge,
                  child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(user.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: user.badge.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              user.role,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: user.badge),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(user.detail, style: const TextStyle(fontSize: 11.5, color: FleetTheme.mutedFg, height: 1.25)),
                      const SizedBox(height: 3),
                      Text(
                        busy ? 'Signing in…' : '0${user.phone} · ${user.password}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FleetTheme.mutedFg),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
