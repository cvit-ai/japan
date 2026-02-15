import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:device_info_plus/device_info_plus.dart';

class AuthScreen extends StatefulWidget {
  @override
  _AuthScreenState createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isSignUp = false; // အရင်ဆုံး Login Screen ကို ပြထားဖို့ false ထားပါမယ်
  bool _obscurePassword = true;

  final supabase = Supabase.instance.client;

  Future<String?> _getDeviceId() async {
    try {
      var deviceInfo = DeviceInfoPlugin();
      if (Platform.isIOS) {
        var iosDeviceInfo = await deviceInfo.iosInfo;
        return iosDeviceInfo.identifierForVendor;
      } else if (Platform.isAndroid) {
        var androidDeviceInfo = await deviceInfo.androidInfo;
        return androidDeviceInfo.id;
      }
    } catch (e) {
      debugPrint("Device Info Error: $e");
    }
    return null;
  }

  Future<void> _authenticate() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showMsg('Email နဲ့ Password ဖြည့်ပေးပါ');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String? deviceId = await _getDeviceId();

      if (_isSignUp) {
        // --- Sign Up Logic ---
        final AuthResponse res = await supabase.auth.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        if (res.user != null) {
          // Profile သိမ်းဆည်းခြင်းနှင့် Trial စတင်ခြင်း
          await supabase.from('profiles').upsert({
            'id': res.user!.id,
            'email': _emailController.text.trim(),
            'device_id': deviceId,
            'trial_started_at': DateTime.now().toUtc().toIso8601String(),
            'is_premium': false,
          });
          _showMsg('အကောင့်ဖွင့်ခြင်းအောင်မြင်သည်။ Login ဝင်နိုင်ပါပြီ။');
          setState(() => _isSignUp = false);
        }
      } else {
        // --- Login Logic ---
        final AuthResponse res = await supabase.auth.signInWithPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        if (res.user != null) {
          final userData = await supabase
              .from('profiles')
              .select()
              .eq('id', res.user!.id)
              .maybeSingle();

          // Device ID Lock စစ်ဆေးခြင်း
          if (userData != null && userData['device_id'] != null && userData['device_id'] != "" && userData['device_id'] != deviceId) {
            await supabase.auth.signOut();
            _showMsg('ဤအကောင့်ကို တခြားဖုန်းတွင် အသုံးပြုထားပြီး ဖြစ်ပါသည်။');
            setState(() => _isLoading = false);
            return;
          }

          // Trial မရှိသေးသူများအတွက် Logic (Option)
          if (userData != null && userData['trial_started_at'] == null) {
            await supabase.from('profiles').update({
              'trial_started_at': DateTime.now().toUtc().toIso8601String(),
              'device_id': deviceId,
            }).eq('id', res.user!.id);
          }

          _showMsg('Login အောင်မြင်ပါသည်။');
          // main.dart ရှိ StreamBuilder မှ RootPage သို့ အလိုအလျောက် ပို့ပေးပါလိမ့်မည်။
        }
      }
    } catch (e) {
      _showMsg('အမှားအယွင်းရှိပါသည်- Email/Password စစ်ဆေးပေးပါ။');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/image/bg.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withOpacity(0.2)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _isSignUp ? 'Create an Account' : 'Welcome Back',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            "၁ နာရီ Premium Trial ကို အခမဲ့ရယူပါ",
                            style: TextStyle(color: Colors.lightGreenAccent, fontSize: 13),
                          ),
                          const SizedBox(height: 30),
                          _buildTextField(
                            controller: _emailController,
                            hint: 'Email',
                            icon: Icons.email_outlined,
                          ),
                          const SizedBox(height: 20),
                          _buildTextField(
                            controller: _passwordController,
                            hint: 'Password (7 လုံး)',
                            icon: Icons.lock_outline,
                            isPassword: true,
                          ),
                          const SizedBox(height: 40),
                          _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : ElevatedButton(
                                  onPressed: _authenticate,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF8BC34A),
                                    foregroundColor: Colors.black,
                                    minimumSize: const Size(double.infinity, 55),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                  ),
                                  child: Text(
                                    _isSignUp ? 'Sign Up' : 'Login',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _isSignUp ? 'Already account? ' : 'Don\'t have an account? ',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _isSignUp = !_isSignUp),
                                child: Text(
                                  _isSignUp ? 'Login' : 'Sign Up',
                                  style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword ? _obscurePassword : false,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white54),
        prefixIcon: Icon(icon, color: Colors.white70),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              )
            : null,
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Colors.white30)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Colors.white)),
      ),
    );
  }
}