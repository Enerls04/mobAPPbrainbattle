// Flutter эхлэл — OctoLab
//
// ⌘S дарж хадгалах бүрт Chrome дээрх апп шууд шинэчлэгдэнэ (hot reload).
// Өөрчлөлт харагдахгүй бол VS Code-ийн дээд талын ногоон ⟳ (Hot Restart) товч, эсвэл ⇧⌘F5.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'phone_frame.dart';

void main() {
  runApp(
    // PhoneFrame: апп-ыг iPhone 16 Pro Max-ийн хэмжээтэй (440×956) хүрээнд харуулна.
    // Бүтэн дэлгэцээр харах бол `enabled: false` болгоно.
    const PhoneFrame(enabled: true, child: MyApp()),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Brain Battle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF7A2949),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _accountNameKey = 'brain_battle_account_name';
  static const _accountEmailKey = 'brain_battle_account_email';
  static const _accountPasswordKey = 'brain_battle_account_password';
  static const _signedInKey = 'brain_battle_signed_in';
  static const _todayScoreKey = 'brain_battle_today_score';
  static const _todayScoreDateKey = 'brain_battle_today_score_date';
  static const _friendNamesKey = 'brain_battle_friend_names';

  final _registrationFormKey = GlobalKey<FormState>();
  final _signInFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _registered = false;
  bool _isSignIn = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _name = '';
  String _email = '';
  String _accountPassword = '';
  String? _authError;
  String _gameMode = 'Solo';
  _GameCategory? _activeGame;
  int _questionIndex = 0;
  int _playerOneScore = 0;
  int _playerTwoScore = 0;
  int _activePlayer = 1;
  int _todayScore = 0;
  List<String> _friendNames = [];
  bool _gameScoreRecorded = false;
  bool? _lastAnswerCorrect;
  int? _selectedAnswerIndex;
  int _lastPointsAwarded = 0;
  DateTime? _questionStartedAt;

  @override
  void initState() {
    super.initState();
    _loadSavedAccount();
  }

  Future<void> _loadSavedAccount() async {
    final preferences = await SharedPreferences.getInstance();
    final name = preferences.getString(_accountNameKey);
    final email = preferences.getString(_accountEmailKey);
    final password = preferences.getString(_accountPasswordKey);
    final today = _dateStamp(DateTime.now());
    if (preferences.getString(_todayScoreDateKey) != today) {
      await preferences.setString(_todayScoreDateKey, today);
      await preferences.setInt(_todayScoreKey, 0);
    }
    final todayScore = preferences.getInt(_todayScoreKey) ?? 0;
    final friendNames = preferences.getStringList(_friendNamesKey) ?? [];

    if (!mounted) return;
    setState(() {
      _name = name ?? '';
      _email = email ?? '';
      _accountPassword = password ?? '';
      _registered = name != null && email != null && password != null;
      _isSignIn = false;
      _todayScore = todayScore;
      _friendNames = friendNames;
      if (_registered) {
        _nameController.text = _name;
        _emailController.text = _email;
      }
    });
  }

  Future<void> _saveAccount({required bool signedIn}) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_accountNameKey, _name);
    await preferences.setString(_accountEmailKey, _email);
    await preferences.setString(_accountPasswordKey, _accountPassword);
    await preferences.setBool(_signedInKey, signedIn);
  }

  static String _dateStamp(DateTime date) =>
      '${date.year}-${date.month}-${date.day}';

  int _friendScore(String name) {
    for (final friend in _demoFriends) {
      if (friend.name == name) return friend.todayScore;
    }
    return 0;
  }

  int get _myRank =>
      1 + _friendNames.where((name) => _friendScore(name) > _todayScore).length;

  Future<void> _recordTodayScore(int score) async {
    if (score <= 0) return;
    final preferences = await SharedPreferences.getInstance();
    final today = _dateStamp(DateTime.now());
    final currentScore = preferences.getString(_todayScoreDateKey) == today
        ? preferences.getInt(_todayScoreKey) ?? 0
        : 0;
    final updatedScore = currentScore + score;
    await preferences.setString(_todayScoreDateKey, today);
    await preferences.setInt(_todayScoreKey, updatedScore);
    if (!mounted) return;
    setState(() => _todayScore = updatedScore);
  }

  void _showLeaderboard() {
    final entries = <_ScoreEntry>[
      _ScoreEntry(name: _name, todayScore: _todayScore, isCurrentUser: true),
      for (final name in _friendNames)
        _ScoreEntry(name: name, todayScore: _friendScore(name)),
    ]..sort((a, b) => b.todayScore.compareTo(a.todayScore));

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Өнөөдрийн зэрэглэл'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Энэ төхөөрөмжид хадгалсан demo оноонууд.',
                style: TextStyle(color: Color(0xFF786D72), fontSize: 13),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: entry.isCurrentUser
                            ? const Color(0xFF7A2949)
                            : const Color(0xFFF1E8EC),
                        foregroundColor: entry.isCurrentUser
                            ? Colors.white
                            : const Color(0xFF7A2949),
                        child: Text('${index + 1}'),
                      ),
                      title: Text(
                        entry.isCurrentUser ? '${entry.name} (Та)' : entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        '${entry.todayScore} оноо',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Хаах'),
          ),
        ],
      ),
    );
  }

  void _showAddFriendDialog() {
    final availableFriends = _demoFriends
        .where((friend) => !_friendNames.contains(friend.name))
        .toList();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Найз нэмэх'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Demo найзуудаа нэмээд оноогоор өрсөлдөөрэй.',
                  style: TextStyle(color: Color(0xFF786D72), fontSize: 13),
                ),
                const SizedBox(height: 8),
                if (availableFriends.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Нэмж болох найз үлдсэнгүй.'),
                  ),
                for (final friend in availableFriends)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(friend.name),
                    subtitle: Text('Өнөөдөр ${friend.todayScore} оноо'),
                    trailing: IconButton(
                      tooltip: 'Найз нэмэх',
                      onPressed: () async {
                        await _addDemoFriend(friend);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Хаах'),
          ),
        ],
      ),
    );
  }

  Future<void> _addDemoFriend(_DemoFriend friend) async {
    if (_friendNames.contains(friend.name)) return;
    final updatedNames = [..._friendNames, friend.name];
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_friendNamesKey, updatedNames);
    if (!mounted) return;
    setState(() => _friendNames = updatedNames);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${friend.name}-г найзууддаа нэмлээ.')),
    );
  }

  Future<void> _copyInvite() async {
    var code = 0;
    for (final unit in _email.toLowerCase().codeUnits) {
      code = (code * 31 + unit) & 0x7fffffff;
    }
    final inviteCode = 'BB${code.toRadixString(36).toUpperCase()}';
    await Clipboard.setData(
      ClipboardData(
        text: 'Brain Battle-д хамт тоглоё! Миний урилгын код: $inviteCode',
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Урилгын текст хууллаа. Демо хувилбар тул оноо синк хийхгүй.',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _register() {
    if (!_registrationFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _name = _nameController.text.trim();
      _email = _emailController.text.trim();
      _accountPassword = _passwordController.text;
      _authError = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
      _registered = true;
    });
    _saveAccount(signedIn: true);
  }

  void _signIn() {
    if (!_signInFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    if (email.toLowerCase() != _email.toLowerCase() ||
        _passwordController.text != _accountPassword) {
      setState(() => _authError = 'Имэйл эсвэл нууц үг буруу байна.');
      return;
    }
    setState(() {
      _authError = null;
      _passwordController.clear();
      _registered = true;
    });
    _saveAccount(signedIn: true);
  }

  void _showSignIn() {
    setState(() {
      _isSignIn = true;
      _registered = false;
      _authError = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
    });
  }

  void _showRegistration() {
    setState(() {
      _isSignIn = false;
      _registered = false;
      _authError = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
    });
  }

  void _signOut() {
    setState(() {
      _registered = true;
      _isSignIn = false;
      _authError = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
      _emailController.text = _email;
    });
    _saveAccount(signedIn: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F8),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: !_registered
              ? _isSignIn
                    ? _buildSignIn()
                    : _buildRegistration()
              : _activeGame == null
              ? _buildWelcome()
              : _buildGameScreen(),
        ),
      ),
    );
  }

  Widget _buildRegistration() {
    return SingleChildScrollView(
      key: const ValueKey('registration'),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Form(
        key: _registrationFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CuteBrainLogo(size: 58),
            const SizedBox(height: 30),
            const Text(
              'Бүртгэл үүсгэх',
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2D2025),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Brain Battle-д нэгдэж, мэдлэгээ сонирхолтой асуултуудаар сориорой.',
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Color(0xFF786D72),
              ),
            ),
            const SizedBox(height: 32),
            _buildField(
              controller: _nameController,
              label: 'Бүтэн нэр',
              hint: 'Нэрээ оруулна уу',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Нэрээ оруулна уу'
                  : null,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _emailController,
              label: 'Имэйл хаяг',
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Имэйлээ оруулна уу';
                if (!email.contains('@') || !email.contains('.'))
                  return 'Зөв имэйл оруулна уу';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _passwordController,
              label: 'Нууц үг',
              hint: '6-аас дээш тэмдэгт',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Нууц үгээ оруулна уу';
                }
                if (value.length < 6) {
                  return '6-аас дээш тэмдэгт ашиглана уу';
                }
                return null;
              },
              suffix: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: const Color(0xFF999BA8),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _PasswordStrength(password: _passwordController.text),
            const SizedBox(height: 16),
            _buildField(
              controller: _confirmPasswordController,
              label: 'Нууц үгээ баталгаажуулах',
              hint: 'Нууц үгээ дахин бичнэ үү',
              icon: Icons.lock_reset_rounded,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _register(),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Нууц үгээ дахин батална уу';
                }
                if (value != _passwordController.text) {
                  return 'Нууц үг таарахгүй байна';
                }
                return null;
              },
              suffix: IconButton(
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: const Color(0xFF999BA8),
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: _register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7A2949),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Бүртгэл үүсгэх',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  const Text(
                    'Бүртгэлтэй юу? ',
                    style: TextStyle(color: Color(0xFF786D72), fontSize: 14),
                  ),
                  TextButton(
                    onPressed: _showSignIn,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Нэвтрэх',
                      style: TextStyle(
                        color: Color(0xFF7A2949),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignIn() {
    return SingleChildScrollView(
      key: const ValueKey('sign-in'),
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Form(
        key: _signInFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CuteBrainLogo(size: 58),
            const SizedBox(height: 30),
            const Text(
              'Дахин тавтай морил',
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2D2025),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Brain Battle-г үргэлжлүүлж нэвтэрнэ үү.',
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Color(0xFF786D72),
              ),
            ),
            const SizedBox(height: 32),
            _buildField(
              controller: _emailController,
              label: 'Имэйл хаяг',
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Имэйлээ оруулна уу';
                if (!email.contains('@') || !email.contains('.')) {
                  return 'Зөв имэйл оруулна уу';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _passwordController,
              label: 'Нууц үг',
              hint: 'Нууц үгээ оруулна уу',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _signIn(),
              validator: (value) => value == null || value.isEmpty
                  ? 'Нууц үгээ оруулна уу'
                  : null,
              suffix: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: const Color(0xFF999BA8),
                ),
              ),
            ),
            if (_authError != null) ...[
              const SizedBox(height: 12),
              Text(
                _authError!,
                style: const TextStyle(
                  color: Color(0xFFD95765),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: _signIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7A2949),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Нэвтрэх',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  const Text(
                    'Шинэ хэрэглэгч үү? ',
                    style: TextStyle(color: Color(0xFF786D72), fontSize: 14),
                  ),
                  TextButton(
                    onPressed: _showRegistration,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Бүртгэл үүсгэх',
                      style: TextStyle(
                        color: Color(0xFF7A2949),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Энэ аппыг бүртгэлийн дараа шууд ашиглана.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF999BA8)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    bool obscureText = false,
    String? Function(String?)? validator,
    void Function(String)? onFieldSubmitted,
    void Function(String)? onChanged,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF44343A),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          obscureText: obscureText,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          style: const TextStyle(fontSize: 16, color: Color(0xFF2D2025)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFADB0BC)),
            prefixIcon: Icon(icon, color: const Color(0xFF8E91A1), size: 21),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE8E9F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE8E9F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFF7A2949),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE05A67)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWelcome() {
    return Container(
      key: const ValueKey('welcome'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFDF9FA), Color(0xFFF6EFF3)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _CuteBrainLogo(size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BRAIN BATTLE',
                      style: TextStyle(
                        fontSize: 15,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF7A2949),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Сайн уу, $_name 👋',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2D2025),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF786D72),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Гарах',
                onPressed: _signOut,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF63213F),
                  side: const BorderSide(color: Color(0xFFE9DFE4)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  fixedSize: const Size(46, 46),
                ),
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 10, 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF5D1F42),
                  Color(0xFF842E58),
                  Color(0xFFB05A7D),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x287A2949),
                  blurRadius: 22,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ӨНӨӨДРИЙН ОНОО',
                            style: TextStyle(
                              color: Color(0xFFF7EAF0),
                              fontSize: 11,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '$_todayScore оноо',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Найзуудын дундах байр: #$_myRank',
                            style: const TextStyle(
                              color: Color(0xFFF7EAF0),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0x32FFFFFF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xFFFFD267),
                        size: 38,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _showLeaderboard,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        icon: const Icon(Icons.leaderboard_rounded, size: 18),
                        label: const Text('Зэрэглэл'),
                      ),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _showAddFriendDialog,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        icon: const Icon(
                          Icons.person_add_alt_1_rounded,
                          size: 18,
                        ),
                        label: const Text('Найз нэмэх'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Урилга хуулах',
                      onPressed: _copyInvite,
                      color: Colors.white,
                      icon: const Icon(Icons.ios_share_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _ModeButton(
                  label: 'Өрсөлдөх',
                  subtitle: 'Найзтайгаа, оноогоор',
                  icon: Icons.people_alt_rounded,
                  selected: _gameMode == 'Friends',
                  onTap: () => setState(
                    () =>
                        _gameMode = _gameMode == 'Friends' ? 'Solo' : 'Friends',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ModeButton(
                  label: 'Ганцаараа тоглох',
                  subtitle: 'Өөрийн оноогоо ахиулах',
                  icon: Icons.sports_martial_arts_rounded,
                  selected: _gameMode != 'Friends',
                  onTap: () => setState(() => _gameMode = 'Solo'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Өнөөдрийн тоглоомууд',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2D2025),
                ),
              ),
              Text(
                'Бүгд',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7A2949),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.12,
              children: [
                _GameCard(
                  title: 'Үгийн сорил',
                  subtitle: 'Хэлний мэдлэг',
                  icon: Icons.menu_book_rounded,
                  color: Color(0xFFFFA66A),
                  onTap: () => _startGame(_gameCategories[0]),
                ),
                _GameCard(
                  title: 'Газарзүй',
                  subtitle: 'Газрын зураг',
                  icon: Icons.public_rounded,
                  color: Color(0xFF66C4C1),
                  onTap: () => _startGame(_gameCategories[1]),
                ),
                _GameCard(
                  title: 'Байгаль',
                  subtitle: 'Амьтан ба ургамал',
                  icon: Icons.eco_rounded,
                  color: Color(0xFF58B89F),
                  onTap: () => _startGame(_gameCategories[2]),
                ),
                _GameCard(
                  title: 'Түүх',
                  subtitle: 'Түүхэн хүмүүс',
                  icon: Icons.account_balance_rounded,
                  color: Color(0xFFEFA0B6),
                  onTap: () => _startGame(_gameCategories[3]),
                ),
                _GameCard(
                  title: 'Математик',
                  subtitle: 'Тооны чадвар',
                  icon: Icons.calculate_rounded,
                  color: Color(0xFF9B7ED7),
                  onTap: () => _startGame(_gameCategories[4]),
                ),
                _GameCard(
                  title: 'Монгол соёл',
                  subtitle: 'Монголын мэдлэг',
                  icon: Icons.temple_buddhist_rounded,
                  color: Color(0xFFD68A8A),
                  onTap: () => _startGame(_gameCategories[5]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _startGame(_GameCategory category) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Түвшин сонгох'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Түвшин бүр нь 500 гаруй асуулттай.',
              style: TextStyle(color: Color(0xFF786D72)),
            ),
            const SizedBox(height: 14),
            for (final level in [1, 2, 3])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _startGameWithLevel(category, level);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: level == 1
                          ? const Color(0xFF58B89F)
                          : level == 2
                          ? const Color(0xFFE0A52B)
                          : const Color(0xFF7A2949),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text(
                      '${_levelName(level)} түвшин',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _startGameWithLevel(_GameCategory category, int level) {
    final questions = _questionsForLevel(category, level);
    setState(() {
      _activeGame = _GameCategory(
        title: category.title,
        emoji: '${category.emoji} ${_levelName(level)}',
        questions: questions,
      );
      _questionIndex = 0;
      _playerOneScore = 0;
      _playerTwoScore = 0;
      _activePlayer = 1;
      _gameScoreRecorded = false;
      _lastAnswerCorrect = null;
      _selectedAnswerIndex = null;
      _lastPointsAwarded = 0;
      _questionStartedAt = DateTime.now();
    });
  }

  String _levelName(int level) =>
      level == 1 ? 'Хялбар' : level == 2 ? 'Дунд' : 'Хэцүү';

  List<_Question> _questionsForLevel(_GameCategory category, int level) {
    final baseCount = category.questions.length;
    final start = level == 1
        ? 0
        : level == 2
        ? (baseCount * 1 ~/ 3)
        : (baseCount * 2 ~/ 3);
    final end = level == 1
        ? (baseCount * 1 ~/ 3)
        : level == 2
        ? (baseCount * 2 ~/ 3)
        : baseCount;
    final result = <_Question>[...category.questions.sublist(start, end)];

    for (var i = 0; i < 84; i++) {
      result.add(_generatedQuestion(category.title, level, i));
    }
    return result;
  }

  _Question _generatedQuestion(String title, int level, int index) {
    switch (title) {
      case 'Үгийн сорил':
        final words = [
          ('Урамтай', ['Сайхан', 'Эрч хүчтэй', 'Уйтгартай', 'Аймхай'], 1),
          ('Тэвчээртэй', ['Тууштай', 'Зөрүүд', 'Аймхай', 'Гэмгүй'], 0),
          ('Гайхамшигтай', ['Энгийн', 'Гайхалтай', 'Хүнд', 'Хар'], 1),
          ('Хүндэтгэл', ['Хөрмөг', 'Дурсгал', 'Хүндлэхээ', 'Айдас'], 2),
        ];
        final item = words[(index + level) % words.length];
        return _Question('$level-р түвшин: “${item.$1}” үгийн утга аль вэ?', [
          ...item.$2,
        ], item.$3);

      case 'Газарзүй':
        const capitals = [
          ('Япон', 'Токио'),
          ('Хятад', 'Бээжин'),
          ('Франц', 'Парис'),
          ('Турк', 'Анкара'),
          ('Австрали', 'Канберра'),
          ('Бразил', 'Бразилиа'),
        ];
        final item = capitals[(index + level) % capitals.length];
        final wrong = capitals[(index + level + 1) % capitals.length].$2;
        return _Question(
          '$level-р түвшин: ${item.$1}-ийн нийслэл хот аль вэ?',
          [wrong, item.$2, capitals[(index + level + 2) % capitals.length].$2, 'Москва'],
          1,
        );

      case 'Байгаль':
        const facts = [
          ('Зөгий юу ашиглан бал хийхэд хэрэглэдэг?', 'Цэцгийн шүүс'),
          ('Ургамал ямар хийг агаарлаж нэгтгэдэг?', 'Нүүрстөрөгчийн давхар исэл'),
          ('Бидний үүрэн дотор агуулагдах энергийн төв юу вэ?', 'Митохондри'),
          ('Амьтныг ангилан судлах ухааныг юу гэдэг вэ?', 'Тақсономи'),
        ];
        final item = facts[(index + level) % facts.length];
        return _Question(
          '$level-р түвшин: ${item.$1}',
          [item.$2, 'Шороо', 'Мөсөн ус', 'Карбонат'],
          0,
        );

      case 'Түүх':
        const facts = [
          ('Монголын анхны хаан хэн бэ?', 'Чингис хаан'),
          ('Дэлхийд анх хэвлэсэн номын хэмжээний бүтээл хэн бэ?', 'Гутенберг'),
          ('Улаан сүмийн нийтийн гудамжийн босго хэн барьсан бэ?', 'Ромчууд'),
          ('Ромын хамгийн хүчирхэг империйн үеийн удирдагч хэн бэ?', 'Юлий Цезарь'),
        ];
        final item = facts[(index + level) % facts.length];
        return _Question(
          '$level-р түвшин: ${item.$1}',
          [item.$2, 'Өгөдэй хаан', 'Базз Олдрин', 'Леонардо да Винчи'],
          0,
        );

      case 'Математик':
        if (level == 1) {
          final a = 3 + index % 25;
          final b = 2 + (index * 3) % 20;
          final answer = a + b;
          return _Question('$level-р түвшин: $a + $b = ?', [
            '${answer - 2}',
            '$answer',
            '${answer + 3}',
            '${answer + 7}',
          ], 1);
        }
        if (level == 2) {
          final a = 3 + index % 12;
          final b = 2 + (index * 2) % 10;
          final answer = a * b;
          return _Question('$level-р түвшин: $a × $b = ?', [
            '${answer - a}',
            '$answer',
            '${answer + b}',
            '${answer + 10}',
          ], 1);
        }
        final a = 12 + index % 40;
        final b = 3 + (index * 7) % 12;
        final answer = a ~/ b;
        return _Question('$level-р түvшин: $a-г $b-д бүхлээр хуваавал хариу хэд вэ?', [
          '${answer - 1}',
          '$answer',
          '${answer + 1}',
          '${answer + 3}',
        ], 1);

      default:
        const cultureFacts = [
          ('Монголд ямар тоглолт үндэсний наадмын төрөлд ордог вэ?', 'Бөх'),
          ('Монгол гэрийн хаалттай хана юу гэж нэрлэгддэг вэ?', 'Хана'),
          ('Морин хуурын хоёр гол дууны бүтэц юу вэ?', 'Хөөмий'),
          ('Соёмбо төрийн сүлдэнд хэдэн үндсэн тэмдэг орсон бэ?', 'Тодорхой'),
        ];
        final item = cultureFacts[(index + level) % cultureFacts.length];
        return _Question(
          '$level-р түвшин: ${item.$1}',
          [item.$2, 'Хөлбөмбөг', 'Поп', 'Теннис'],
          0,
        );
    }
  }

  void _answerQuestion(int optionIndex) {
    final question = _activeGame!.questions[_questionIndex];
    final correct = optionIndex == question.answerIndex;
    final elapsed = DateTime.now().difference(_questionStartedAt!);
    final points = !correct
        ? 0
        : elapsed <= const Duration(seconds: 5)
        ? 30
        : elapsed <= const Duration(seconds: 10)
        ? 20
        : 10;
    setState(() {
      if (_activePlayer == 1) _playerOneScore += points;
      if (_activePlayer == 2) _playerTwoScore += points;
      _lastAnswerCorrect = correct;
      _selectedAnswerIndex = optionIndex;
      _lastPointsAwarded = points;
    });
  }

  void _nextQuestion() {
    final isFinalTurn =
        _questionIndex == _activeGame!.questions.length - 1 &&
        (_gameMode != 'Friends' || _activePlayer == 2);
    setState(() {
      _lastAnswerCorrect = null;
      _selectedAnswerIndex = null;
      _lastPointsAwarded = 0;
      if (_gameMode == 'Friends' && _activePlayer == 1) {
        _activePlayer = 2;
      } else {
        if (_gameMode == 'Friends') _activePlayer = 1;
        _questionIndex++;
      }
      if (_questionIndex < _activeGame!.questions.length) {
        _questionStartedAt = DateTime.now();
      }
    });
    if (isFinalTurn && !_gameScoreRecorded) {
      _gameScoreRecorded = true;
      _recordTodayScore(_playerOneScore);
    }
  }

  Widget _buildGameScreen() {
    final game = _activeGame!;
    final finished = _questionIndex >= game.questions.length;
    final question = finished ? null : game.questions[_questionIndex];
    return Container(
      key: const ValueKey('game'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFDF9FA), Color(0xFFF6EFF3)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => _activeGame = null),
                icon: const Icon(Icons.arrow_back_rounded),
                style: IconButton.styleFrom(backgroundColor: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF2D2025),
                      ),
                    ),
                    const Text(
                      'БОДЛОГО',
                      style: TextStyle(
                        color: Color(0xFF9A7D88),
                        fontSize: 9,
                        letterSpacing: 1.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8A3556), Color(0xFF5E1838)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A7A2949),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, color: Colors.amber, size: 17),
                    const SizedBox(width: 5),
                    Text(
                      '${_gameMode == 'Friends' ? _playerOneScore : _playerOneScore}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!finished)
            Stack(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE2E7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor:
                      ((_questionIndex + 1) / game.questions.length).clamp(0.06, 1.0),
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFB75C7C), Color(0xFF7A2949)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x407A2949),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFECE3E7)),
                ),
                child: Text(
                  finished
                      ? 'Дууслаа'
                      : 'Асуулт ${_questionIndex + 1}/${game.questions.length}',
                  style: const TextStyle(
                    color: Color(0xFF786D72),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1E8EC),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _gameMode == 'Friends'
                      ? '1-р $_playerOneScore · 2-р $_playerTwoScore'
                      : '+ Оноо $_playerOneScore',
                  style: const TextStyle(
                    color: Color(0xFF7A2949),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 8),
              child: finished
                  ? Center(child: _buildResultCard())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_gameMode == 'Friends') ...[
                          _ModeTag(label: '$_activePlayer-р тоглогчийн ээлж'),
                          const SizedBox(height: 12),
                        ],
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFFFFF), Color(0xFFFFF9FB)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: const Color(0xFFF0E3E8),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x163E2230),
                                blurRadius: 20,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFF5DEE7),
                                          Color(0xFFFCEFF3),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      game.emoji.split(' ').first,
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3E6EB),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      game.emoji.contains('Хялбар')
                                          ? 'ХЯЛБАР'
                                          : game.emoji.contains('Дунд')
                                          ? 'ДУНД'
                                          : 'ХЭЦҮҮ',
                                      style: const TextStyle(
                                        color: Color(0xFF7A2949),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                question!.prompt,
                                style: const TextStyle(
                                  fontSize: 20,
                                  height: 1.28,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF2D2025),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        ...List.generate(question.options.length, (index) {
                          final correctAnswer = index == question.answerIndex;
                          final wrongAnswer =
                              _lastAnswerCorrect == false &&
                              index == _selectedAnswerIndex;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _AnswerButton(
                              index: index,
                              label: question.options[index],
                              enabled: _lastAnswerCorrect == null,
                              isCorrect:
                                  _lastAnswerCorrect != null && correctAnswer,
                              isWrong: wrongAnswer,
                              onTap: () => _answerQuestion(index),
                            ),
                          );
                        }),
                        if (_lastAnswerCorrect != null) ...[
                          const SizedBox(height: 2),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: _lastAnswerCorrect!
                                  ? const Color(0xFFEAF7F3)
                                  : const Color(0xFFFFEEF0),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _lastAnswerCorrect!
                                    ? const Color(0xFFB7DDD2)
                                    : const Color(0xFFF2C0C5),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _lastAnswerCorrect!
                                      ? Icons.verified_rounded
                                      : Icons.info_rounded,
                                  color: _lastAnswerCorrect!
                                      ? const Color(0xFF328C72)
                                      : const Color(0xFFD95765),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _lastAnswerCorrect!
                                        ? 'Чадлаа! +$_lastPointsAwarded оноо'
                                        : 'Буруу. Зөв хариулт: ${question.options[question.answerIndex]}',
                                    style: TextStyle(
                                      color: _lastAnswerCorrect!
                                          ? const Color(0xFF328C72)
                                          : const Color(0xFFD95765),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              onPressed: _nextQuestion,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF7A2949),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Text(
                                _gameMode == 'Friends' && _activePlayer == 1
                                    ? '2-р тоглогчид ээлж өгөх'
                                    : _questionIndex ==
                                          game.questions.length - 1
                                    ? 'Үр дүн харах'
                                    : 'Дараагийн асуулт',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final result = _gameMode == 'Friends'
        ? _playerOneScore == _playerTwoScore
              ? 'Тэнцлээ!'
              : _playerOneScore > _playerTwoScore
              ? '1-р тоглогч яллаа!'
              : '2-р тоглогч яллаа!'
        : 'Та $_playerOneScore оноо авлаа!';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            size: 64,
            color: Color(0xFFFFC857),
          ),
          const SizedBox(height: 12),
          Text(
            result,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2D2025),
            ),
          ),
          if (_gameMode == 'Friends') ...[
            const SizedBox(height: 12),
            Text(
              '1-р тоглогч: $_playerOneScore оноо   •   2-р тоглогч: $_playerTwoScore оноо',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF786D72)),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => setState(() => _activeGame = null),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7A2949),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: const Text('Тоглоомууд руу буцах'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CuteBrainLogo extends StatelessWidget {
  const _CuteBrainLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB05A7D), Color(0xFF842E58), Color(0xFF5D1F42)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
        boxShadow: [
          BoxShadow(
            color: const Color(0x407A2949),
            blurRadius: size * 0.3,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.face_3_rounded,
            color: const Color(0xFFFFF8FF),
            size: size * 0.68,
          ),
          Positioned(
            top: size * 0.12,
            right: size * 0.15,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xFFFFD267),
              size: size * 0.22,
            ),
          ),
          Positioned(
            left: size * 0.12,
            bottom: size * 0.18,
            child: Container(
              width: size * 0.1,
              height: size * 0.1,
              decoration: const BoxDecoration(
                color: Color(0xFFFFB8CC),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final strength = password.length >= 10
        ? 3
        : password.length >= 6
        ? 2
        : password.isEmpty
        ? 0
        : 1;
    const labels = ['Нууц үггүй', 'Сул', 'Сайн', 'Хүчтэй'];
    const colors = [
      Color(0xFFE8E9F0),
      Color(0xFFE05A67),
      Color(0xFFF2A65A),
      Color(0xFF58B89F),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(3, (index) {
            final active = index < strength;
            return Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: index == 2 ? 0 : 6),
                decoration: BoxDecoration(
                  color: active ? colors[strength] : const Color(0xFFE8E9F0),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }),
        ),
        if (password.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            labels[strength],
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colors[strength],
            ),
          ),
        ],
      ],
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F20202A),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2D2025),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF786D72),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF7A2949) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : const Color(0xFF7A2949),
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : const Color(0xFF292735),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected
                            ? Colors.white70
                            : const Color(0xFF786D72),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeTag extends StatelessWidget {
  const _ModeTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFF1E8EC),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Color(0xFF7A2949),
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.index,
    required this.label,
    required this.enabled,
    required this.isCorrect,
    required this.isWrong,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool enabled;
  final bool isCorrect;
  final bool isWrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const letters = ['A', 'B', 'C', 'D'];
    final background = isCorrect
        ? const Color(0xFFE6F7F1)
        : isWrong
        ? const Color(0xFFFFECEE)
        : Colors.white;
    final accent = isCorrect
        ? const Color(0xFF58B89F)
        : isWrong
        ? const Color(0xFFE05A67)
        : const Color(0xFF8A3556);
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCorrect || isWrong
                    ? accent
                    : const Color(0xFFE8E5E9),
                width: isCorrect || isWrong ? 1.5 : 1,
              ),
              boxShadow: enabled
                  ? const [
                      BoxShadow(
                        color: Color(0x0D20202A),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isCorrect || isWrong
                        ? accent
                        : const Color(0xFFF4EEF0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    letters[index],
                    style: TextStyle(
                      color: isCorrect || isWrong
                          ? Colors.white
                          : const Color(0xFF7A2949),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF292735),
                    ),
                  ),
                ),
                if (isCorrect)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF58B89F),
                  )
                else if (isWrong)
                  const Icon(
                    Icons.cancel_rounded,
                    color: Color(0xFFE05A67),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoFriend {
  const _DemoFriend({required this.name, required this.todayScore});

  final String name;
  final int todayScore;
}

class _ScoreEntry {
  const _ScoreEntry({
    required this.name,
    required this.todayScore,
    this.isCurrentUser = false,
  });

  final String name;
  final int todayScore;
  final bool isCurrentUser;
}

const _demoFriends = [
  _DemoFriend(name: 'Болд', todayScore: 240),
  _DemoFriend(name: 'Саруул', todayScore: 180),
  _DemoFriend(name: 'Номин', todayScore: 120),
  _DemoFriend(name: 'Тэмүүлэн', todayScore: 60),
];

class _Question {
  const _Question(this.prompt, this.options, this.answerIndex);

  final String prompt;
  final List<String> options;
  final int answerIndex;
}

class _GameCategory {
  const _GameCategory({
    required this.title,
    required this.emoji,
    required this.questions,
  });

  final String title;
  final String emoji;
  final List<_Question> questions;
}

const _gameCategories = [
  _GameCategory(
    title: 'Үгийн сорил',
    emoji: '📚',
    questions: [
      _Question('“Зоригтой” гэдэг үг ямар утгатай вэ?', [
        'Аймхай',
        'Зүрхтэй, эрэлхэг',
        'Идэвхгүй',
        'Ууртай',
      ], 1),
      _Question('“Хуучин” гэдэг үгийн эсрэг утга аль вэ?', [
        'Эртний',
        'Шинэ',
        'Уламжлалт',
        'Ховор',
      ], 1),
      _Question('“Хурдан” гэдэг үгийн ойролцоо утга аль вэ?', [
        'Удаан',
        'Чимээгүй',
        'Түргэн',
        'Зөөлөн',
      ], 2),
      _Question('Дараахын аль нь жимс вэ?', [
        'Лууван',
        'Төмс',
        'Алим',
        'Сонгино',
      ], 2),
      _Question('“Сониуч” гэдэг үг ямар утгатай вэ?', [
        'Шинэ зүйл мэдэхийг хүсдэг',
        'Нойрмог',
        'Хөдөлгөөнгүй',
        'Даарсан',
      ], 0),
      _Question('“Өчигдөр” гэдэг үг хэний өдрийг илэрхийлэх вэ?', [
        'Маргааш',
        'Өнөөдөр',
        'Нэг өдрийн өмнөх',
        'Нэг долоо хоногийн өмнөх',
      ], 2),
      _Question('“Нууц” гэдэг үгийн ойролцоо утгатай үг аль вэ?', [
        'Ил',
        'Хувийн',
        'Алдартай',
        'Өндөр',
      ], 1),
      _Question('Дараахын аль нь түгэмэл тохол үг вэ?', [
        'Орой',
        'Маш',
        'Тэнгэр',
        'Угаасаа',
      ], 1),
      _Question('“Эх орон” хэн нэгний ямар газрыг илэрхийлдэг вэ?', [
        'Одоогийн байршил',
        'Төрсөн, өссөн улс',
        'Заяа очих газар',
        'Чөлөөт цагийн газар',
      ], 1),
      _Question('“Бүрэн дүүрэн” хэллэгт ямар утга байдаг вэ?', [
        'Хэсэгхэн',
        'Олон',
        'Асуулттай',
        'Ховсондоо',
      ], 3),
    ],
  ),
  _GameCategory(
    title: 'Газарзүй',
    emoji: '🌍',
    questions: [
      _Question('Дэлхийн хамгийн том далай аль вэ?', [
        'Атлантын далай',
        'Номхон далай',
        'Хойд мөсөн далай',
        'Энэтхэгийн далай',
      ], 1),
      _Question('Монгол Улсын нийслэл аль хот вэ?', [
        'Дархан',
        'Улаанбаатар',
        'Эрдэнэт',
        'Ховд',
      ], 1),
      _Question('Египет аль тивд оршдог вэ?', [
        'Африк',
        'Европ',
        'Ази',
        'Өмнөд Америк',
      ], 0),
      _Question('Дэлхийн хамгийн өндөр уул аль вэ?', [
        'К2',
        'Килиманжаро',
        'Эверест',
        'Денали',
      ], 2),
      _Question('Монголын хамгийн урт гол аль вэ?', [
        'Орхон',
        'Сэлэнгэ',
        'Туул',
        'Ховд',
      ], 1),
      _Question('Улаан тэнгис гэж нэрлэгддэг усан сан аль вэ?', [
        'Япон тэнгис',
        'Карибын тэнгис',
        'Улаан тэнгис',
        'Балтийн тэнгис',
      ], 2),
      _Question('Дэлхийн хамгийн том арлын нэг бол аль вэ?', [
        'Ямайка',
        'Гренланд',
        'Сицили',
        'Шри Ланка',
      ], 1),
      _Question('Канадын нийслэл хот аль вэ?', [
        'Торонто',
        'Монреаль',
        'Оттава',
        'Ванкувер',
      ], 2),
      _Question('Амазоны нутаг дэвсгэр аль салбар нутагт оршдог вэ?', [
        'Өмнөд Америка',
        'Өмнөд Африк',
        'Өмнөд Европ',
        'Австрали',
      ], 0),
      _Question('Монгол Улс хэдэн тивийн хойд хэсэгт оршдог вэ?', [
        'Европ',
        'Ази',
        'Африк',
        'Өмнөд Америка',
      ], 1),
    ],
  ),
  _GameCategory(
    title: 'Байгаль',
    emoji: '🌿',
    questions: [
      _Question('Ургамал фотосинтезийн үед ямар хий шингээдэг вэ?', [
        'Хүчилтөрөгч',
        'Нүүрстөрөгчийн давхар исэл',
        'Гели',
        'Устөрөгч',
      ], 1),
      _Question('Дэлхийн хамгийн том амьтан аль вэ?', [
        'Африкийн заан',
        'Хөх халим',
        'Анааш',
        'Цагаан баавгай',
      ], 1),
      _Question('Зөгий цэцгээс юу цуглуулдаг вэ?', [
        'Балны шүүс',
        'Элс',
        'Шүүдэр',
        'Үр',
      ], 0),
      _Question('Ургамлын аль хэсэг хөрснөөс ус шингээдэг вэ?', [
        'Цэцэг',
        'Навч',
        'Үндэс',
        'Жимс',
      ], 2),
      _Question('Мэлхийн авгалдайг юу гэж нэрлэдэг вэ?', [
        'Бамбарууш',
        'Авгалдай',
        'Тугал',
        'Дэгдээхий',
      ], 1),
      _Question('Шөнийн цагаар идэвхтэй болох амьтдыг юу гэж нэрлэдэг вэ?', [
        'Өвөрмөц',
        'Шөнийн',
        'Үүрэн',
        'Усан',
      ], 1),
      _Question('Гүрвэлүүдийн онцлог аль вэ?', [
        'Хөлгүй',
        'Сүүлээ хаяж зайлсхийдэг',
        'Усны дотор амьдардаг',
        'Өндөглөдөггүй',
      ], 1),
      _Question('Монголын ууланд амьдардаг цагаан сүүлт амьтан аль вэ?', [
        'Цагаан зээр',
        'Цагаан баавгай',
        'Чоно',
        'Аргал',
      ], 1),
      _Question('Шувуудын хамгийн урт миграц хийдэг нэг нь аль вэ?', [
        'Арктиктэй дэлмэнэ',
        'Шувууны жирэг',
        'Тахиа',
        'Туулай',
      ], 0),
      _Question('Фотосинтезийн гол үр дүнгүүдийн нэг аль вэ?', [
        'Хүчилтөрөгч',
        'Азот',
        'Гелий',
        'Нүүрс',
      ], 0),
    ],
  ),
  _GameCategory(
    title: 'Түүх',
    emoji: '🏛️',
    questions: [
      _Question('Гизагийн пирамидуудыг хэн барьсан бэ?', [
        'Ромчууд',
        'Эртний египетчүүд',
        'Майячууд',
        'Викингүүд',
      ], 1),
      _Question('Саран дээр хөл тавьсан анхны хүн хэн бэ?', [
        'Юрий Гагарин',
        'Нил Армстронг',
        'Базз Олдрин',
        'Жон Гленн',
      ], 1),
      _Question('Их Монгол Улсыг хэн байгуулсан бэ?', [
        'Хубилай хаан',
        'Чингис хаан',
        'Аттила',
        'Өгэдэй хаан',
      ], 1),
      _Question('Олимпын наадам анх хаана зохиогдсон бэ?', [
        'Эртний Грек',
        'Эртний Ром',
        'Хятад',
        'Перс',
      ], 0),
      _Question('Иоханн Гутенберг юуг зохион бүтээсэн бэ?', [
        'Уурын хөдөлгүүр',
        'Хэвлэх машин',
        'Утас',
        'Луужин',
      ], 1),
      _Question('Хятадын хамгийн урт ханын хамгийн гол ажил юу байсан бэ?', [
        'Тэнгэрийг дагах зам',
        'Хилийн хамгаалалт',
        'Хотын тоглоом',
        'Газар тариалан',
      ], 1),
      _Question('“Ренессанс” эрин хэрхэн нэртэй байсан бэ?', [
        'Шинэ бүтээлч сэргэлт',
        'Хүн төрөлхтний анхны өдөр',
        'Өндөр хоолойт газар',
        'Сэрүүлэг газрын зураг',
      ], 0),
      _Question('Перу улсын эртний Инка хотын нэр юу вэ?', [
        'Мачу Пикчу',
        'Рио',
        'Атлантис',
        'Петра',
      ], 0),
      _Question('Тэмдэгтэн цаасан мөнгө анх хэн хэрэглэж эхэлсэн бэ?', [
        'Мөнгөний барьц',
        'Хятадууд',
        'Викингүүд',
        'Монголчууд',
      ], 1),
      _Question('Хамгийн эртний тооны систем аль байгууллагаас гарав?', [
        'Эртний Ром',
        'Эртний Египет',
        'Эртний Месопотам',
        'Эртний Грек',
      ], 2),
    ],
  ),
  _GameCategory(
    title: 'Математик',
    emoji: '🔢',
    questions: [
      _Question('12 + 8 = ?', ['18', '20', '22', '24'], 1),
      _Question('7 × 6 = ?', ['42', '36', '48', '40'], 0),
      _Question('81-ийн язгуур хэд вэ?', ['8', '9', '10', '11'], 1),
      _Question('100-аас 37 = ?', ['63', '73', '67', '53'], 0),
      _Question('3/4-ийг ямар тоо гэж нэрлэдэг вэ?', [
        'Энгийн бутархай',
        'Бүхэл тоо',
        'Аравтын бутархай',
        'Сөрөг тоо',
      ], 0),
      _Question('15-ийг 3-аар хуваавал хариу хэд вэ?', [
        '3',
        '4',
        '5',
        '6',
      ], 2),
      _Question('Гурван талт дөрвөлжин хот гэж юу вэ?', [
        'Гурвалжин',
        'Тэгш өнцөгт',
        'Бөмбөрцөг',
        'Шоо',
      ], 0),
      _Question('5 × 5 хэд вэ?', [
        '20',
        '25',
        '30',
        '35',
      ], 1),
      _Question('Хэрэв 6 ширхэг ябланаас 2 ширхэг авч бол хэд үлдэнэ?', [
        '2',
        '3',
        '4',
        '5',
      ], 2),
      _Question('1 метр нь хэдэн сантиметр вэ?', [
        '10',
        '100',
        '1000',
        '10000',
      ], 1),
    ],
  ),
  _GameCategory(
    title: 'Монгол соёл',
    emoji: '🇲🇳',
    questions: [
      _Question('Монгол Улсын төрийн сүлдний төвд ямар дүрс байдаг вэ?', [
        'Соёмбо',
        'Арслан',
        'Бүргэд',
        'Хэрэм',
      ], 0),
      _Question('Монголчуудын уламжлалт сууцыг юу гэдэг вэ?', [
        'Гэр',
        'Ордон',
        'Байшин',
        'Сүм',
      ], 0),
      _Question('Үндэсний их баяр наадмын гурван төрөл юу вэ?', [
        'Бөх, хурдан морь, сурын харваа',
        'Хөлбөмбөг, сагс, теннис',
        'Дуу, бүжиг, зураг',
        'Уралдаан, аялал, тулаан',
      ], 0),
      _Question('Монгол бичгийг аль чиглэлд бичдэг вэ?', [
        'Дээрээс доош, мөрийг зүүнээс баруун',
        'Зүүнээс баруун, мөрийг дээрээс доош',
        'Баруунаас зүүн, мөрийг доороос дээш',
        'Доороос дээш, мөрийг баруунаас зүүн',
      ], 0),
      _Question('Монголын уламжлалт хоолойн урлагийг юу гэдэг вэ?', [
        'Хөөмий',
        'Рэп',
        'Поп',
        'Рок',
      ], 0),
      _Question('Монгол гэрийг өөрөөр ямар нэрээр нэрлэдэг вэ?', [
        'Гэр',
        'Ордон',
        'Сүм',
        'Палата',
      ], 0),
      _Question('Морин хуурын ихэвчлэн хэдэн утас байдаг вэ?', [
        'Нэг',
        'Хоёр',
        'Гурав',
        'Дөрөв',
      ], 1),
      _Question('Монголын үндэсний тоглоомд багтдагт юу вэ?', [
        'Шатар',
        'Хөл бөмбөг',
        'Баскетбол',
        'Теннис',
      ], 0),
      _Question('Уламжлалт монгол ахуйд өмсдөг малгайг юу гэж нэрлэдэг вэ?', [
        'Тоормос',
        'Нэмэр',
        'Малгай',
        'Бөө',
      ], 2),
      _Question('Улирлын дагуу малын нүүдэл хэрхэн явагддаг вэ?', [
        'Гэрээ дагаад улиралд нүүдэллэдэг',
        'Нэг газар үлддэг',
        'Зөвхөн намар явдаг',
        'Зам безддэг',
      ], 0),
    ],
  ),
];
