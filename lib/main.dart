// Flutter эхлэл — OctoLab
//
// ⌘S дарж хадгалах бүрт Chrome дээрх апп шууд шинэчлэгдэнэ (hot reload).
// Өөрчлөлт харагдахгүй бол VS Code-ийн дээд талын ногоон ⟳ (Hot Restart) товч, эсвэл ⇧⌘F5.

import 'package:flutter/material.dart';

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
        colorSchemeSeed: const Color(0xFF7454E9),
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
  bool? _lastAnswerCorrect;
  int? _selectedAnswerIndex;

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
  }

  void _signIn() {
    if (!_signInFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    if (email.toLowerCase() != _email.toLowerCase() ||
        _passwordController.text != _accountPassword) {
      setState(() => _authError = 'Email or password is incorrect.');
      return;
    }
    setState(() {
      _authError = null;
      _passwordController.clear();
      _registered = true;
    });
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
      _registered = false;
      _isSignIn = true;
      _authError = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
      _emailController.text = _email;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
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
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7454E9), Color(0xFF9B72F2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2A7454E9),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.psychology_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'Create account',
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: Color(0xFF20202A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Join Brain Battle and start improving your mind.',
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Color(0xFF777887),
              ),
            ),
            const SizedBox(height: 32),
            _buildField(
              controller: _nameController,
              label: 'Full name',
              hint: 'Enter your name',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Please enter your name'
                  : null,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _emailController,
              label: 'Email address',
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Please enter your email';
                if (!email.contains('@') || !email.contains('.'))
                  return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _passwordController,
              label: 'Password',
              hint: 'At least 6 characters',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a password';
                }
                if (value.length < 6) {
                  return 'Use at least 6 characters';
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
              label: 'Confirm password',
              hint: 'Re-enter your password',
              icon: Icons.lock_reset_rounded,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _register(),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please confirm your password';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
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
                  backgroundColor: const Color(0xFF7454E9),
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
                      'Create account',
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
                    'Already have an account? ',
                    style: TextStyle(color: Color(0xFF777887), fontSize: 14),
                  ),
                  TextButton(
                    onPressed: _showSignIn,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Sign in',
                      style: TextStyle(
                        color: Color(0xFF7454E9),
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
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7454E9), Color(0xFF9B72F2)],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2A7454E9),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.psychology_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: Color(0xFF20202A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sign in to continue your Brain Battle.',
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Color(0xFF777887),
              ),
            ),
            const SizedBox(height: 32),
            _buildField(
              controller: _emailController,
              label: 'Email address',
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Please enter your email';
                if (!email.contains('@') || !email.contains('.')) {
                  return 'Enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _passwordController,
              label: 'Password',
              hint: 'Enter your password',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _signIn(),
              validator: (value) => value == null || value.isEmpty
                  ? 'Please enter your password'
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
                  backgroundColor: const Color(0xFF7454E9),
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
                      'Sign in',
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
                    'New to Brain Battle? ',
                    style: TextStyle(color: Color(0xFF777887), fontSize: 14),
                  ),
                  TextButton(
                    onPressed: _showRegistration,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Create account',
                      style: TextStyle(
                        color: Color(0xFF7454E9),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Demo account sign-in is available after creating an account in this session.',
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
            color: Color(0xFF34343F),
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
          style: const TextStyle(fontSize: 16, color: Color(0xFF20202A)),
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
                color: Color(0xFF7454E9),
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
          colors: [Color(0xFFF8F7FF), Color(0xFFF1F3FF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7454E9), Color(0xFF9B72F2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x257454E9),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.psychology_alt_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                    Positioned(
                      right: 8,
                      bottom: 7,
                      child: CircleAvatar(
                        radius: 3,
                        backgroundColor: Color(0xFFFFCA67),
                      ),
                    ),
                  ],
                ),
              ),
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
                        color: Color(0xFF7454E9),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hey, $_name 👋',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF20202A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF777887),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: _signOut,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF6F5CD7),
                  side: const BorderSide(color: Color(0xFFE9E8F3)),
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
                  Color(0xFF7454E9),
                  Color(0xFF9B72F2),
                  Color(0xFFB296FF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x287454E9),
                  blurRadius: 22,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAILY CHALLENGE',
                        style: TextStyle(
                          color: Color(0xFFE9E3FF),
                          fontSize: 11,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Brain Boost',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 13),
                      Row(
                        children: [
                          Expanded(
                            child: LinearProgressIndicator(
                              value: 0.65,
                              minHeight: 7,
                              borderRadius: BorderRadius.all(
                                Radius.circular(10),
                              ),
                              color: Colors.white,
                              backgroundColor: Color(0x55FFFFFF),
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            '65%',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: Color(0x32FFFFFF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFFFD267),
                    size: 42,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _ModeButton(
                  label: 'Play with friends',
                  subtitle: 'Pass & play',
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
                  label: 'Battle',
                  subtitle: 'Quiz challenge',
                  icon: Icons.sports_martial_arts_rounded,
                  selected: _gameMode == 'Battle',
                  onTap: () => setState(
                    () => _gameMode = _gameMode == 'Battle' ? 'Solo' : 'Battle',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Today\'s games',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF20202A),
                ),
              ),
              Text(
                'View all',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7454E9),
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
                  title: 'Word Rush',
                  subtitle: 'Vocabulary',
                  icon: Icons.menu_book_rounded,
                  color: Color(0xFFFFA66A),
                  onTap: () => _startGame(_gameCategories[0]),
                ),
                _GameCard(
                  title: 'Geography',
                  subtitle: 'Places & maps',
                  icon: Icons.public_rounded,
                  color: Color(0xFF66C4C1),
                  onTap: () => _startGame(_gameCategories[1]),
                ),
                _GameCard(
                  title: 'Nature',
                  subtitle: 'Wild world',
                  icon: Icons.eco_rounded,
                  color: Color(0xFF58B89F),
                  onTap: () => _startGame(_gameCategories[2]),
                ),
                _GameCard(
                  title: 'History',
                  subtitle: 'Past & people',
                  icon: Icons.account_balance_rounded,
                  color: Color(0xFFEFA0B6),
                  onTap: () => _startGame(_gameCategories[3]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _startGame(_GameCategory category) {
    setState(() {
      _activeGame = category;
      _questionIndex = 0;
      _playerOneScore = 0;
      _playerTwoScore = 0;
      _activePlayer = 1;
      _lastAnswerCorrect = null;
      _selectedAnswerIndex = null;
    });
  }

  void _answerQuestion(int optionIndex) {
    final question = _activeGame!.questions[_questionIndex];
    final correct = optionIndex == question.answerIndex;
    setState(() {
      if (correct && _activePlayer == 1) _playerOneScore++;
      if (correct && _activePlayer == 2) _playerTwoScore++;
      _lastAnswerCorrect = correct;
      _selectedAnswerIndex = optionIndex;
    });
  }

  void _nextQuestion() {
    setState(() {
      _lastAnswerCorrect = null;
      _selectedAnswerIndex = null;
      _questionIndex++;
      if (_gameMode == 'Friends' &&
          _questionIndex < _activeGame!.questions.length) {
        _activePlayer = _activePlayer == 1 ? 2 : 1;
      }
    });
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
          colors: [Color(0xFFF8F7FF), Color(0xFFF1F3FF)],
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
                child: Text(
                  game.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF20202A),
                  ),
                ),
              ),
              _ModeTag(label: _gameMode),
            ],
          ),
          const SizedBox(height: 16),
          if (!finished)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (_questionIndex + 1) / game.questions.length,
                minHeight: 7,
                color: const Color(0xFF7454E9),
                backgroundColor: const Color(0xFFE5E1F7),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                finished
                    ? 'Challenge complete'
                    : 'Question ${_questionIndex + 1} of ${game.questions.length}',
                style: const TextStyle(
                  color: Color(0xFF777887),
                  fontWeight: FontWeight.w600,
                ),
              ),
              _ModeTag(
                label: _gameMode == 'Friends'
                    ? "Player $_activePlayer's turn"
                    : 'Score: $_playerOneScore',
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (finished)
            Expanded(child: Center(child: _buildResultCard()))
          else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1020202A),
                    blurRadius: 18,
                    offset: Offset(0, 7),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(game.emoji, style: const TextStyle(fontSize: 30)),
                  const SizedBox(height: 12),
                  Text(
                    question!.prompt,
                    style: const TextStyle(
                      fontSize: 21,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF20202A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...List.generate(question.options.length, (index) {
              final correctAnswer = index == question.answerIndex;
              final wrongAnswer =
                  _lastAnswerCorrect == false && index == _selectedAnswerIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AnswerButton(
                  label: question.options[index],
                  enabled: _lastAnswerCorrect == null,
                  isCorrect: _lastAnswerCorrect != null && correctAnswer,
                  isWrong: wrongAnswer,
                  onTap: () => _answerQuestion(index),
                ),
              );
            }),
            if (_lastAnswerCorrect != null) ...[
              const SizedBox(height: 2),
              Text(
                _lastAnswerCorrect!
                    ? 'Correct! Great job.'
                    : 'Not quite — the answer is ${question.options[question.answerIndex]}.',
                style: TextStyle(
                  color: _lastAnswerCorrect!
                      ? const Color(0xFF328C72)
                      : const Color(0xFFD95765),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _nextQuestion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7454E9),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    _questionIndex == game.questions.length - 1
                        ? 'See results'
                        : 'Next question',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ] else
              const Spacer(),
          ],
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final total = _activeGame!.questions.length;
    final result = _gameMode == 'Friends'
        ? _playerOneScore == _playerTwoScore
              ? "It's a tie!"
              : _playerOneScore > _playerTwoScore
              ? 'Player 1 wins!'
              : 'Player 2 wins!'
        : 'You got $_playerOneScore out of $total!';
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
              color: Color(0xFF20202A),
            ),
          ),
          if (_gameMode == 'Friends') ...[
            const SizedBox(height: 12),
            Text(
              'Player 1: $_playerOneScore   •   Player 2: $_playerTwoScore',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF777887)),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => setState(() => _activeGame = null),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7454E9),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: const Text('Back to games'),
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
    const labels = ['No password', 'Weak', 'Good', 'Strong'];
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
                      color: Color(0xFF20202A),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF777887),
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
      color: selected ? const Color(0xFF7454E9) : Colors.white,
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
                color: selected ? Colors.white : const Color(0xFF7454E9),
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
                            : const Color(0xFF777887),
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
      color: const Color(0xFFECE8FF),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Color(0xFF7454E9),
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.enabled,
    required this.isCorrect,
    required this.isWrong,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final bool isCorrect;
  final bool isWrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = isCorrect
        ? const Color(0xFFE6F7F1)
        : isWrong
        ? const Color(0xFFFFECEE)
        : Colors.white;
    final border = isCorrect
        ? const Color(0xFF58B89F)
        : isWrong
        ? const Color(0xFFE05A67)
        : const Color(0xFFE8E9F0);
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: const Color(0xFF292735),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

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
    title: 'Word Rush',
    emoji: '📚',
    questions: [
      _Question('What does “brave” mean?', [
        'Courageous',
        'Sleepy',
        'Tiny',
        'Angry',
      ], 0),
      _Question('Which word means the opposite of “ancient”?', [
        'Old',
        'Modern',
        'Historic',
        'Famous',
      ], 1),
      _Question('What is a synonym for “rapid”?', [
        'Slow',
        'Quiet',
        'Quick',
        'Soft',
      ], 2),
      _Question('Which one is a fruit?', [
        'Carrot',
        'Potato',
        'Apple',
        'Celery',
      ], 2),
      _Question('What does “curious” mean?', [
        'Eager to learn',
        'Very tired',
        'Not moving',
        'Feeling cold',
      ], 0),
    ],
  ),
  _GameCategory(
    title: 'Geography',
    emoji: '🌍',
    questions: [
      _Question('What is the largest ocean on Earth?', [
        'Atlantic',
        'Indian',
        'Arctic',
        'Pacific',
      ], 3),
      _Question('What is the capital of Mongolia?', [
        'Darkhan',
        'Ulaanbaatar',
        'Erdenet',
        'Khovd',
      ], 1),
      _Question('Which continent is Egypt in?', [
        'Africa',
        'Europe',
        'Asia',
        'South America',
      ], 0),
      _Question('Which is the highest mountain above sea level?', [
        'K2',
        'Kilimanjaro',
        'Mount Everest',
        'Denali',
      ], 2),
      _Question('Which country is shaped like a boot?', [
        'Greece',
        'Italy',
        'Portugal',
        'Norway',
      ], 1),
    ],
  ),
  _GameCategory(
    title: 'Nature',
    emoji: '🌿',
    questions: [
      _Question('What gas do plants absorb from the air?', [
        'Oxygen',
        'Carbon dioxide',
        'Helium',
        'Hydrogen',
      ], 1),
      _Question('What is the largest animal on Earth?', [
        'African elephant',
        'Blue whale',
        'Giraffe',
        'Polar bear',
      ], 1),
      _Question('What do bees collect from flowers?', [
        'Nectar',
        'Sand',
        'Dew',
        'Seeds',
      ], 0),
      _Question('Which part of a plant absorbs water?', [
        'Flower',
        'Leaf',
        'Root',
        'Fruit',
      ], 2),
      _Question('What is a baby frog called?', [
        'Cub',
        'Tadpole',
        'Calf',
        'Chick',
      ], 1),
    ],
  ),
  _GameCategory(
    title: 'History',
    emoji: '🏛️',
    questions: [
      _Question('Which ancient civilization built the pyramids at Giza?', [
        'Romans',
        'Ancient Egyptians',
        'Maya',
        'Vikings',
      ], 1),
      _Question('Who was the first person to walk on the Moon?', [
        'Yuri Gagarin',
        'Neil Armstrong',
        'Buzz Aldrin',
        'John Glenn',
      ], 1),
      _Question('The Mongol Empire was founded by whom?', [
        'Kublai Khan',
        'Genghis Khan',
        'Attila',
        'Ogedei Khan',
      ], 1),
      _Question('Where did the Olympic Games begin?', [
        'Ancient Greece',
        'Ancient Rome',
        'China',
        'Persia',
      ], 0),
      _Question('Which invention is Johannes Gutenberg known for?', [
        'Steam engine',
        'Printing press',
        'Telephone',
        'Compass',
      ], 1),
    ],
  ),
];
