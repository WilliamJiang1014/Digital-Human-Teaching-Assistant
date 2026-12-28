import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:hive/hive.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('chat_box');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI党史助教',
      theme: ThemeData(
        // 🎨 中国红+金色主题配色
        primarySwatch: Colors.red,
        primaryColor: const Color(0xFFD32F2F), // 中国红
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD32F2F),
          primary: const Color(0xFFD32F2F), // 主红色
          secondary: const Color(0xFFFFD700), // 金色
          tertiary: const Color(0xFF8B0000), // 深红色
          surface: const Color(0xFFFFFBF5), // 温暖白色
          background: const Color(0xFFFAF6F0), // 米白色背景
        ),
        scaffoldBackgroundColor: const Color(0xFFFAF6F0),
        
        // 全局文本主题 - 支持中文字符
        textTheme: const TextTheme(
          displayLarge: TextStyle(
            fontFamily: 'PingFang SC',
            fontFamilyFallback: [
              'Hiragino Sans GB',
              'Microsoft YaHei',
              'Source Han Sans SC', 
              'Noto Sans CJK SC',
              'SimSun',
            ],
          ),
          displayMedium: TextStyle(
            fontFamily: 'PingFang SC',
            fontFamilyFallback: [
              'Hiragino Sans GB',
              'Microsoft YaHei',
              'Source Han Sans SC',
              'Noto Sans CJK SC', 
              'SimSun',
            ],
          ),
          bodyLarge: TextStyle(
            fontFamily: 'PingFang SC',
            fontFamilyFallback: [
              'Hiragino Sans GB',
              'Microsoft YaHei',
              'Source Han Sans SC',
              'Noto Sans CJK SC',
              'SimSun',
            ],
          ),
          bodyMedium: TextStyle(
            fontFamily: 'PingFang SC', 
            fontFamilyFallback: [
              'Hiragino Sans GB',
              'Microsoft YaHei',
              'Source Han Sans SC',
              'Noto Sans CJK SC',
              'SimSun',
            ],
          ),
        ),
        
        // AppBar主题 - 渐变效果
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFD32F2F),
          foregroundColor: Colors.white,
          elevation: 8,
          shadowColor: Color(0x40D32F2F),
          toolbarHeight: 64,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 1.0,
          ),
        ),
        
        // 浮动按钮主题
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFFFFD700), // 金色
          foregroundColor: Color(0xFF8B0000), // 深红色图标
          elevation: 8,
          splashColor: Color(0x40FFD700),
        ),
        
        // 底部导航主题
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: Color(0xFFD32F2F),
          unselectedItemColor: Color(0xFF9E9E9E),
          elevation: 16,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        
        // 卡片主题
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 4,
          shadowColor: const Color(0x20D32F2F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        
        // 输入框主题
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD32F2F), width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        
        // 按钮主题
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD32F2F),
            foregroundColor: Colors.white,
            elevation: 4,
            shadowColor: const Color(0x40D32F2F),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// 启动页（Splash Screen）
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> 
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    
    // 淡入动画
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    
    // 缩放动画
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );
    
    // 滑动动画
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOutQuart));
    
    // 启动动画序列
    _startAnimations();
    
    // 2秒后自动跳转到主页面（可被“跳过”中断）
    _navTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && !_navigated) {
        _goHome();
      }
    });
  }
  
  void _startAnimations() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _fadeController.forward();
    
    await Future.delayed(const Duration(milliseconds: 500));
    _scaleController.forward();
    
    await Future.delayed(const Duration(milliseconds: 300));
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    _slideController.dispose();
    _navTimer?.cancel();
    super.dispose();
  }

  void _goHome() {
    if (_navigated) return;
    _navigated = true;
    _navTimer?.cancel();
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          // 🌅 渐变背景 - 中国红到深红
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFD32F2F),  // 中国红
              Color(0xFF8B0000),  // 深红色
            ],
            stops: [0.0, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // 🎨 装饰性金色光芒背景
            Positioned.fill(
              child: CustomPaint(
                painter: RadialGlowPainter(),
              ),
            ),
            
            // 主要内容
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 🏛️ Logo区域 - 带金色装饰边框
                    ScaleTransition(
                      scale: _scaleAnimation,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFFFD700), // 金色
                              Color(0xFFFFA500), // 橙金色
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFFD700).withOpacity(0.6),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          padding: const EdgeInsets.all(12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(80),
                            child: const Icon(Icons.school, size: 80, color: Colors.red),
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // 🎯 应用标题 - 带动画滑入效果
                    SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        children: [
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFFFFD700), // 金色
                                Color(0xFFFFFBF5), // 米白色
                                Color(0xFFFFD700), // 金色
                              ],
                            ).createShader(bounds),
                            child: const Text(
              'AI党史助教',
              style: TextStyle(
                                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                                letterSpacing: 2.0,
                                shadows: [
                                  Shadow(
                                    offset: Offset(2, 2),
                                    blurRadius: 4,
                                    color: Color(0x80000000),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFFFD700).withOpacity(0.6),
                                width: 1,
                              ),
                            ),
                            child: const Text(
              '智慧学习，红色传承',
              style: TextStyle(
                fontSize: 18,
                                color: Color(0xFFFFFBF5),
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 60),
                    
                    // 🔄 加载指示器
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        children: [
                          SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFFD700)),
                              strokeWidth: 3,
                              backgroundColor: Colors.white.withOpacity(0.3),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            '正在初始化...',
                            style: TextStyle(
                              color: Color(0xFFFFFBF5),
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 跳过按钮
                    ElevatedButton(
                      onPressed: _goHome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD700),
                        foregroundColor: const Color(0xFF8B0000),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: const Text('跳过'),
                    ),
                  ],
                ),
              ),
            ),
            
            // 🎊 底部装饰
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.star,
                      color: const Color(0xFFFFD700).withOpacity(0.8),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '传承红色基因 · 汇聚奋进力量',
                      style: TextStyle(
                        color: Color(0xFFFFFBF5),
                        fontSize: 12,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.star,
                      color: const Color(0xFFFFD700).withOpacity(0.8),
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 🎨 自定义画笔 - 放射状光芒效果
class RadialGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.6;
    
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFD700).withOpacity(0.1),
          const Color(0xFFFFD700).withOpacity(0.05),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    
    canvas.drawCircle(center, radius, paint);
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// 🎨 视频背景装饰画笔 - 美化黑边区域
class VideoBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD32F2F).withOpacity(0.1)
      ..style = PaintingStyle.fill;

    // 绘制装饰性几何图形
    final width = size.width;
    final height = size.height;
    
    // 左上角装饰
    _drawCornerDecoration(canvas, Offset(0, 0), width * 0.3, true);
    
    // 右下角装饰
    _drawCornerDecoration(canvas, Offset(width, height), width * 0.3, false);
    
    // 绘制中心放射状线条
    _drawRadialLines(canvas, size);
    
    // 绘制星形装饰
    _drawStarDecorations(canvas, size);
  }

  void _drawCornerDecoration(Canvas canvas, Offset corner, double size, bool isTopLeft) {
    final paint = Paint()
      ..color = const Color(0xFFFFD700).withOpacity(0.08)
      ..style = PaintingStyle.fill;

    final path = Path();
    if (isTopLeft) {
      path.moveTo(corner.dx, corner.dy);
      path.lineTo(corner.dx + size, corner.dy);
      path.lineTo(corner.dx, corner.dy + size);
    } else {
      path.moveTo(corner.dx, corner.dy);
      path.lineTo(corner.dx - size, corner.dy);
      path.lineTo(corner.dx, corner.dy - size);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawRadialLines(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = const Color(0xFFFFD700).withOpacity(0.03)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // 绘制12条放射线
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30) * (pi / 180); // 每30度一条线
      final startRadius = size.width * 0.1;
      final endRadius = size.width * 0.4;
      
      final startX = center.dx + startRadius * cos(angle);
      final startY = center.dy + startRadius * sin(angle);
      final endX = center.dx + endRadius * cos(angle);
      final endY = center.dy + endRadius * sin(angle);
      
      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);
    }
  }

  void _drawStarDecorations(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFD700).withOpacity(0.06)
      ..style = PaintingStyle.fill;

    // 在四个角落绘制小五角星
    final starSize = 20.0;
    final positions = [
      Offset(starSize * 2, starSize * 2), // 左上
      Offset(size.width - starSize * 2, starSize * 2), // 右上
      Offset(starSize * 2, size.height - starSize * 2), // 左下
      Offset(size.width - starSize * 2, size.height - starSize * 2), // 右下
    ];

    for (final position in positions) {
      _drawStar(canvas, paint, position, starSize, 5);
    }
  }

  void _drawStar(Canvas canvas, Paint paint, Offset center, double radius, int points) {
    final path = Path();
    final angle = (pi * 2) / points;
    final innerRadius = radius * 0.4;

    for (int i = 0; i < points * 2; i++) {
      final isOuter = i % 2 == 0;
      final currentRadius = isOuter ? radius : innerRadius;
      final currentAngle = i * angle / 2 - pi / 2;
      
      final x = center.dx + currentRadius * cos(currentAngle);
      final y = center.dy + currentRadius * sin(currentAngle);
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


// 首页
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> 
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _navAnimationController;
  late Animation<double> _navAnimation;

  final List<Widget> _pages = [
    const ChatPage(),
    const VideoChatPage(),
  ];

  @override
  void initState() {
    super.initState();
    _navAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _navAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _navAnimationController, curve: Curves.easeInOut),
    );
    _navAnimationController.forward();
  }

  @override
  void dispose() {
    _navAnimationController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (index != _selectedIndex) {
      _navAnimationController.reset();
    setState(() {
      _selectedIndex = index;
    });
      _navAnimationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.1, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: _pages[_selectedIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD32F2F).withOpacity(0.1),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Container(
            height: 65, // 减少高度
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), // 减少padding
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  icon: Icons.chat_bubble_outline,
                  activeIcon: Icons.chat_bubble,
                  label: "文本聊天",
                ),
                _buildNavItem(
                  index: 1,
                  icon: Icons.video_call_outlined,
                  activeIcon: Icons.video_call,
                  label: "视频聊天",
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _selectedIndex == index;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => _onItemTapped(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected 
                ? const Color(0xFFD32F2F).withOpacity(0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isSelected 
                ? Border.all(color: const Color(0xFFD32F2F).withOpacity(0.3))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 🎯 图标
              AnimatedScale(
                scale: isSelected ? 1.05 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? const Color(0xFFD32F2F) 
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    color: isSelected ? Colors.white : const Color(0xFF9E9E9E),
                    size: 20,
                  ),
                ),
              ),
              
              if (isSelected) ...[
                const SizedBox(width: 6),
                // 🎯 选中时显示文字
                Flexible(
                  child: AnimatedOpacity(
                    opacity: isSelected ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Color(0xFFD32F2F),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// 文本聊天页
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> with TickerProviderStateMixin {
  List<List<Map<String, String>>> chatHistory = [[]];
  int currentChatIndex = 0;
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late AnimationController _messageAnimationController;
  late AnimationController _inputAnimationController;
  bool _canSend = false;
  bool _showScrollToBottom = false;
  late Box _chatBox;
  bool _loadedFromStorage = false;

  @override
  void initState() {
    super.initState();
    _chatBox = Hive.box('chat_box');
    _loadChats();
    _messageAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    )..repeat();
    _inputAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _controller.addListener(() {
      final canSend = _controller.text.trim().isNotEmpty;
      if (canSend != _canSend) {
        setState(() {
          _canSend = canSend;
        });
      }
    });

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      final atBottom = position.pixels >= (position.maxScrollExtent - 100);
      if (_showScrollToBottom == atBottom) {
        setState(() {
          _showScrollToBottom = !atBottom;
        });
      }
    });
  }

  @override
  void dispose() {
    _messageAnimationController.dispose();
    _inputAnimationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    String text = _controller.text.trim();
    if (text.isEmpty) return;

    // 输入动画
    _inputAnimationController.forward().then((_) {
      _inputAnimationController.reverse();
    });

    // 添加用户消息
    setState(() {
      chatHistory[currentChatIndex].add({
        'role': 'user', 
        'text': text, 
        'timestamp': DateTime.now().toString(),
        'status': 'sent'
      });
    });

    _controller.clear();
    FocusScope.of(context).unfocus();
    _autoScroll();
    _saveChats();

    // 添加AI思考状态消息
    setState(() {
      chatHistory[currentChatIndex].add({
        'role': 'ai', 
        'text': '正在思考中...', 
        'timestamp': DateTime.now().toString(),
        'status': 'thinking'
      });
    });
    _autoScroll();

    // 获取AI回答
    String aiResponse = await fetchAIResponse(text);

    // 移除思考状态消息，添加真实回答
    setState(() {
      chatHistory[currentChatIndex].removeLast(); // 移除"正在思考中..."
      chatHistory[currentChatIndex].add({
        'role': 'ai', 
        'text': aiResponse, 
        'timestamp': DateTime.now().toString(),
        'status': 'sent'
      });
    });

    _autoScroll();
    _saveChats();
  }

  Future<String> fetchAIResponse(String userMessage) async {
    // 调用自有党史大模型API
    const apiBase = String.fromEnvironment('API_BASE', defaultValue: 'http://127.0.0.1:8300');
    final url = Uri.parse('$apiBase/api/text');
    try {
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode({'question': userMessage}),
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final responseBody = utf8.decode(response.bodyBytes);
        final data = jsonDecode(responseBody);
        if (data['status'] == 'success') {
          final answer = (data['answer'] as String?) ?? '';
          return String.fromCharCodes(answer.codeUnits);
        } else {
          return "党史大模型返回错误: ${data['message'] ?? '未知错误'}";
        }
      } else {
        return "党史大模型服务请求失败（${response.statusCode}）";
      }
    } catch (e) {
      return "请求党史大模型出错: $e";
    }
  }

  void _autoScroll() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      }
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _startNewChat() {
    setState(() {
      chatHistory.add([]);
      currentChatIndex = chatHistory.length - 1;
    });
    _saveChats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD700).withOpacity(0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Icon(
                Icons.psychology,
                color: Color(0xFFD32F2F),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '党史AI助教',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '智能问答 · 深度学习',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('📚 可以问我任何党史相关问题！'),
                  backgroundColor: Color(0xFFD32F2F),
                ),
              );
            },
          ),
        ],
      ),
      
      drawer: Drawer(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFBF5),
                Color(0xFFFAF6F0),
              ],
            ),
          ),
          child: SafeArea(
        child: Column(
          children: [
                // 抽屉头部
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFD32F2F),
                        Color(0xFF8B0000),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFD32F2F).withOpacity(0.3),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFD700),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFFD700).withOpacity(0.5),
                              blurRadius: 15,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.auto_stories,
                          color: Color(0xFFD32F2F),
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "聊天记录",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Text(
                        "Chat History",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // 新建聊天按钮
                Container(
                  margin: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: () {
                _startNewChat();
                Navigator.pop(context);
              },
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text("新建聊天"),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
                
                // 聊天列表
            Expanded(
                  child: chatHistory.isNotEmpty
                      ? ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: chatHistory.length,
                itemBuilder: (context, index) {
                            final isSelected = index == currentChatIndex;
                            final chatMessages = chatHistory[index];
                            final hasMessages = chatMessages.isNotEmpty;
                            
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        currentChatIndex = index;
                      });
                      Navigator.pop(context);
                    },
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFFD32F2F).withOpacity(0.1)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFD32F2F)
                                            : Colors.grey.shade300,
                                        width: isSelected ? 2 : 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: isSelected 
                                              ? const Color(0xFFD32F2F).withOpacity(0.1)
                                              : Colors.grey.withOpacity(0.05),
                                          blurRadius: 4,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? const Color(0xFFD32F2F)
                                                : const Color(0xFFFFD700),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            hasMessages ? Icons.chat_bubble : Icons.chat_bubble_outline,
                                            color: isSelected ? Colors.white : const Color(0xFFD32F2F),
                                            size: 16,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                "聊天 ${index + 1}",
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: isSelected
                                                      ? const Color(0xFFD32F2F)
                                                      : Colors.black87,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              if (hasMessages)
                                                Text(
                                                  "${chatMessages.length} 条消息",
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: isSelected
                                                        ? const Color(0xFFD32F2F).withOpacity(0.7)
                                                        : Colors.grey[600],
                                                  ),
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
                          },
                        )
                      : const Center(
                          child: Text(
                            '暂无聊天记录',
                            style: TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 14,
                            ),
                          ),
                        ),
                ),
                
                // 底部信息
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Divider(color: Color(0xFFD32F2F)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.flag,
                            color: const Color(0xFFD32F2F),
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '传承红色基因',
                            style: TextStyle(
                              color: Color(0xFFD32F2F),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFBF5),
              Color(0xFFFAF6F0),
            ],
          ),
        ),
        child: Stack(
        children: [
            // 🎨 背景装饰图案
            Positioned.fill(
              child: CustomPaint(
                painter: ChatBackgroundPainter(),
              ),
            ),
            
            Column(
              children: [
                // 聊天消息区域
          Expanded(
                  child: chatHistory[currentChatIndex].isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
              controller: _scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              itemCount: chatHistory[currentChatIndex].length,
              itemBuilder: (context, index) {
                final message = chatHistory[currentChatIndex][index];
                final isUser = message['role'] == 'user';

                            // 日期分隔符
                            Widget bubble = _buildMessageBubble(message, isUser);
                            final currentTime = message['timestamp'] != null
                                ? DateTime.tryParse(message['timestamp']!)
                                : null;
                            DateTime? previousTime;
                            if (index > 0) {
                              final prevMsg = chatHistory[currentChatIndex][index - 1];
                              previousTime = prevMsg['timestamp'] != null
                                  ? DateTime.tryParse(prevMsg['timestamp']!)
                                  : null;
                            }

                            final showDateHeader = _shouldShowDateHeader(previousTime, currentTime);
                            if (showDateHeader) {
                              bubble = Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildDateSeparator(currentTime),
                                  const SizedBox(height: 8),
                                  bubble,
                                ],
                              );
                            }

                            return GestureDetector(
                              onLongPress: () => _onLongPressMessage(message, index),
                              child: bubble,
                            );
                          },
                        ),
                ),
                
                // 输入区域
                _buildInputArea(),
              ],
            ),

            if (_showScrollToBottom)
              Positioned(
                right: 16,
                bottom: 90,
                child: _buildScrollToBottomButton(),
              ),
          ],
        ),
      ),
    );
  }

  bool _shouldShowDateHeader(DateTime? previous, DateTime? current) {
    if (current == null) return false;
    if (previous == null) return true;
    return DateTime(previous.year, previous.month, previous.day) !=
        DateTime(current.year, current.month, current.day);
  }

  Widget _buildDateSeparator(DateTime? time) {
    if (time == null) return const SizedBox.shrink();
    final label = _formatDateHeader(time);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFD32F2F).withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD32F2F).withOpacity(0.15)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8B0000),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDateHeader(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(time.year, time.month, time.day);
    if (date == today) return '今天';
    if (date == today.subtract(const Duration(days: 1))) return '昨天';
    return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
  }

  Widget _buildScrollToBottomButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _scrollToBottom,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD700),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD32F2F).withOpacity(0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(
            Icons.arrow_downward,
            color: Color(0xFF8B0000),
            size: 22,
          ),
        ),
      ),
    );
  }

  void _onLongPressMessage(Map<String, String> message, int index) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('复制'),
                onTap: () async {
                  final text = message['text'] ?? '';
                  await Clipboard.setData(ClipboardData(text: text));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('已复制到剪贴板')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.format_quote),
                title: const Text('引用到输入框'),
                onTap: () {
                  final text = message['text'] ?? '';
                  _controller.text = text;
                  _controller.selection = TextSelection.fromPosition(
                    TextPosition(offset: _controller.text.length),
                  );
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('删除该消息'),
                onTap: () {
                  setState(() {
                    chatHistory[currentChatIndex].removeAt(index);
                  });
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFD32F2F),
                  Color(0xFF8B0000),
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD32F2F).withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(
              Icons.psychology,
              color: Colors.white,
              size: 50,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '欢迎来到党史AI助教！',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFFD32F2F),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '我可以回答您关于党史的任何问题\n让我们一起探索红色历史的精彩故事',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF8B0000),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildSuggestionChip('中国共产党成立背景'),
              _buildSuggestionChip('长征的历史意义'),
              _buildSuggestionChip('改革开放的重要性'),
              _buildSuggestionChip('新时代党的建设'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionChip(String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: () {
            _controller.text = text;
            _sendMessage();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFBF5), Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: const Color(0xFFD32F2F).withOpacity(0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD32F2F).withOpacity(0.1),
                  blurRadius: 8,
                  spreadRadius: 0,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  size: 16,
                  color: const Color(0xFFD32F2F),
                ),
                const SizedBox(width: 8),
                Text(
                  text,
                  style: const TextStyle(
                    color: Color(0xFFD32F2F),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, String> message, bool isUser) {
    final timestamp = message['timestamp'] != null 
        ? DateTime.tryParse(message['timestamp']!) 
        : null;
    final timeString = timestamp != null 
        ? _formatTime(timestamp) 
        : '';
    final status = message['status'] ?? 'sent';
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // 时间戳
          if (timeString.isNotEmpty)
            Container(
              margin: EdgeInsets.only(
                left: isUser ? 0 : 52,
                right: isUser ? 52 : 0,
                bottom: 4,
              ),
              child: Text(
                timeString,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          
          // 消息内容行
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                // AI头像
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFD32F2F), Color(0xFF8B0000)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFD32F2F).withOpacity(0.3),
                        blurRadius: 12,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              
              // 消息气泡
              Flexible(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: isUser 
                        ? const LinearGradient(
                            colors: [Color(0xFFD32F2F), Color(0xFF8B0000)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : const LinearGradient(
                            colors: [Colors.white, Color(0xFFFFFBF5)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(24),
                      topRight: const Radius.circular(24),
                      bottomLeft: Radius.circular(isUser ? 24 : 8),
                      bottomRight: Radius.circular(isUser ? 8 : 24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isUser 
                            ? const Color(0xFFD32F2F).withOpacity(0.25)
                            : Colors.grey.withOpacity(0.15),
                        blurRadius: 12,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: isUser 
                        ? null 
                        : Border.all(
                            color: const Color(0xFFD32F2F).withOpacity(0.08),
                            width: 1,
                          ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 消息文本或思考状态
                      if (status == 'thinking')
                        Row(
                          children: [
                            _buildThinkingAnimation(),
                            const SizedBox(width: 12),
                            Text(
                              '正在思考中...',
                              style: TextStyle(
                                color: const Color(0xFF8B0000),
                                fontSize: 16,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        )
                      else
                        (isUser
                            ? Text(
                                message['text'] ?? '',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  height: 1.5,
                                  fontFamily: 'PingFang SC',
                                  fontFamilyFallback: const [
                                    'Hiragino Sans GB',
                                    'Microsoft YaHei',
                                    'Source Han Sans SC',
                                    'Noto Sans CJK SC',
                                    'SimSun',
                                  ],
                                ),
                              )
                            : MarkdownBody(
                                data: message['text'] ?? '',
                                selectable: true,
                                onTapLink: (text, href, title) async {
                                  if (href == null) return;
                                  final uri = Uri.tryParse(href);
                                  if (uri != null) {
                                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  }
                                },
                                styleSheet: MarkdownStyleSheet(
                                  p: const TextStyle(
                                    color: Color(0xFF2E2E2E),
                                    fontSize: 16,
                                    height: 1.5,
                                  ),
                                  a: const TextStyle(
                                    color: Color(0xFFD32F2F),
                                    decoration: TextDecoration.underline,
                                  ),
                                  strong: const TextStyle(fontWeight: FontWeight.bold),
                                  h1: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                  h2: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                  h3: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                  listBullet: const TextStyle(color: Color(0xFF2E2E2E)),
                                  code: TextStyle(
                                    color: const Color(0xFF2E2E2E),
                                    backgroundColor: Colors.grey.shade200,
                                    fontFamily: 'monospace',
                                  ),
                                  blockquote: const TextStyle(color: Color(0xFF555555)),
                                ),
                              )),
                      
                      // AI回答的额外信息
                      if (!isUser && status == 'sent' && message['text'] != null && message['text']!.contains('【出处】'))
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD700).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFFFD700).withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.source,
                                size: 16,
                                color: const Color(0xFFFFD700),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '参考来源',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: const Color(0xFFFFD700),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              
              if (isUser) ...[
                const SizedBox(width: 12),
                // 用户头像
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withOpacity(0.4),
                        blurRadius: 12,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Color(0xFFD32F2F),
                    size: 24,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // 格式化时间显示
  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(time.year, time.month, time.day);
    
    if (messageDate == today) {
      // 今天显示时间
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      // 昨天
      return '昨天 ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (now.difference(time).inDays < 7) {
      // 一周内显示星期
      final weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      final weekday = weekdays[time.weekday - 1];
      return '$weekday ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else {
      // 更早显示日期
      return '${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _loadChats() async {
    try {
      final raw = _chatBox.get('chats');
      if (raw is String) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final loaded = <List<Map<String, String>>>[];
          for (final conv in decoded) {
            if (conv is List) {
              final msgs = <Map<String, String>>[];
              for (final m in conv) {
                if (m is Map) {
                  msgs.add({
                    'role': m['role']?.toString() ?? 'ai',
                    'text': m['text']?.toString() ?? '',
                    'timestamp': m['timestamp']?.toString() ?? DateTime.now().toString(),
                    'status': m['status']?.toString() ?? 'sent',
                  });
                }
              }
              loaded.add(msgs);
            }
          }
          setState(() {
            chatHistory = loaded.isNotEmpty ? loaded : [[]];
            currentChatIndex = 0;
            _loadedFromStorage = true;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _saveChats() async {
    try {
      final serialized = jsonEncode(chatHistory);
      await _chatBox.put('chats', serialized);
    } catch (_) {}
  }

  // 思考动画组件
  Widget _buildThinkingAnimation() {
    return SizedBox(
      width: 20,
      height: 20,
      child: Stack(
        children: List.generate(3, (index) {
          return Positioned(
            left: index * 8.0,
            child: AnimatedBuilder(
              animation: _messageAnimationController,
              builder: (context, child) {
                final delay = index * 0.2;
                final animationValue = (_messageAnimationController.value + delay) % 1.0;
                final scale = 0.5 + (0.5 * Curves.easeInOut.transform(animationValue));
                
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD32F2F),
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              },
            ),
          );
        }),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 0,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
            child: Row(
              children: [
                Expanded(
              child: AnimatedBuilder(
                animation: _inputAnimationController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: 1.0 + (_inputAnimationController.value * 0.02),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBF5),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: const Color(0xFFD32F2F).withOpacity(0.2),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFD32F2F).withOpacity(0.1),
                            blurRadius: 8,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                  child: TextField(
                    controller: _controller,
                        maxLines: null,
                    decoration: const InputDecoration(
                          hintText: "请输入您想了解的党史问题...",
                          hintStyle: TextStyle(color: Color(0xFF9E9E9E)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF2E2E2E),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            AnimatedBuilder(
              animation: _inputAnimationController,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1.0 + (_inputAnimationController.value * 0.1),
                  child: Container
                    (
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: _canSend
                          ? const LinearGradient(
                              colors: [Color(0xFFD32F2F), Color(0xFF8B0000)],
                            )
                          : LinearGradient(
                              colors: [
                                Colors.grey.shade400,
                                Colors.grey.shade600,
                              ],
                            ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD32F2F).withOpacity(0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(25),
                        onTap: _canSend ? _sendMessage : null,
                        child: const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// 🎨 聊天背景装饰画笔
class ChatBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD32F2F).withOpacity(0.03)
      ..style = PaintingStyle.fill;

    // 绘制装饰性图案
    for (int i = 0; i < 6; i++) {
      final center = Offset(
        size.width * (0.1 + (i % 3) * 0.4),
        size.height * (0.1 + (i ~/ 3) * 0.8),
      );
      canvas.drawCircle(center, 40, paint);
    }

    // 绘制党徽轮廓
    final starPaint = Paint()
      ..color = const Color(0xFFFFD700).withOpacity(0.05)
      ..style = PaintingStyle.fill;

    final starCenter = Offset(size.width * 0.9, size.height * 0.1);
    _drawStar(canvas, starPaint, starCenter, 25, 5);
  }

  void _drawStar(Canvas canvas, Paint paint, Offset center, double radius, int points) {
    final path = Path();
    final angle = (3.14159 * 2) / points;

    for (int i = 0; i < points; i++) {
      final x = center.dx + radius * cos(i * angle - 3.14159 / 2);
      final y = center.dy + radius * sin(i * angle - 3.14159 / 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// 连接状态枚举
enum ConnectionStatus { connecting, connected, failed, disconnected }

// 视频聊天页
class VideoChatPage extends StatefulWidget {
  const VideoChatPage({super.key});

  @override
  State<VideoChatPage> createState() => _VideoChatPageState();
}

class _VideoChatPageState extends State<VideoChatPage> {
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  RTCPeerConnection? _audioPeerConnection; // 音频上传连接
  RTCPeerConnection? _videoPeerConnection; // 视频接收连接
  MediaStream? _localStream;
  MediaStreamTrack? _audioTrack;
  bool _micEnabled = true;
  bool _isConnecting = true;
  bool _isUsingFallback = false;
  String _connectionStatus = "正在连接...";
  ConnectionStatus _status = ConnectionStatus.connecting;
  String _statusMessage = "正在连接...";

  bool _showControls = true;
  Timer? _controlsTimer;
  Timer? _statsTimer;

  // 网络统计
  int _prevBytesReceived = 0;
  int _prevFramesDecoded = 0;
  int _prevTimestampMs = 0;
  int _bitrateKbps = 0;
  int _fps = 0;
  double _packetLossPercent = 0.0;
  int _rttMs = 0;
  String _qualityLabel = "良好";
  double _audioLevel = 0.0;
  // 移除全屏状态
  MediaStreamTrack? _remoteAudioTrack; // 远端音频轨
  bool _videoTrackArrived = false;     // 视频轨是否已到达

  static const srsServer = String.fromEnvironment('SRS_API', defaultValue: 'http://127.0.0.1:1985');
  static const streamHost = String.fromEnvironment('STREAM_HOST', defaultValue: '127.0.0.1');



  @override
  void initState() {
    super.initState();
    initRenderers();
    // 5秒后自动隐藏控制界面
    _startControlsTimer();
    // 启动后先标记为连接中
    _status = ConnectionStatus.connecting;
    _statusMessage = "正在连接...";
    // 视频页保持屏幕常亮
    WakelockPlus.enable();
  }

  void _startControlsTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  Future<void> initRenderers() async {
    await _remoteRenderer.initialize();
    await _startWebRTC();
  }

  Future<void> _startWebRTC() async {
    setState(() {
      _isConnecting = true;
      _status = ConnectionStatus.connecting;
      _statusMessage = "正在连接...";
      _connectionStatus = _statusMessage;
    });

    // 先上传音频流，再接收视频流
    await _publishAudioStream();
    await _playVideoStream();
  }

  Future<void> _publishAudioStream() async {
    try {
      print("🎤 开始上传音频流...");
      print("📡 SRS服务器地址: $srsServer");
      
      setState(() {
        _statusMessage = "正在获取麦克风权限...";
        _connectionStatus = _statusMessage;
    });

    final config = {
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
          {'urls': 'stun:stun1.l.google.com:19302'},
        ]
    };

      _audioPeerConnection = await createPeerConnection(config);
      print("✅ 音频PeerConnection创建成功");
      
      // 🎯 简单的连接状态监听
      _audioPeerConnection?.onConnectionState = (RTCPeerConnectionState state) {
        print("🔗 音频连接状态: $state");
      };

      // 获取麦克风音频流
      setState(() {
        _statusMessage = "正在获取麦克风音频...";
      _connectionStatus = _statusMessage;
      });
      
      // 🎯 最简单的音频约束 - 让系统自动选择最佳配置
      final constraints = {
        'audio': true,  // 只要音频，不设置任何具体参数
        'video': false,
      };
      
      print("🎤 获取音频流 (最简配置 - 无约束)...");
      _localStream = await navigator.mediaDevices.getUserMedia(constraints);
      print("✅ 音频流获取成功 - 系统自动选择参数");
      
      // 🔍 检查音频轨道是否有实际音频输入
      Timer.periodic(Duration(seconds: 2), (timer) {
        if (timer.tick > 10) timer.cancel(); // 20秒后停止检查
        _checkMicrophoneInput();
      });

      if (_localStream != null && _localStream!.getAudioTracks().isNotEmpty) {
        _audioTrack = _localStream!.getAudioTracks()[0];
        _audioTrack!.enabled = true;
        
        // 添加音频轨道到PeerConnection
        _audioPeerConnection?.addTrack(_audioTrack!, _localStream!);
        print("✅ 音频轨道添加成功");
      } else {
        throw Exception("无法获取音频轨道");
      }

      setState(() {
        _statusMessage = "正在创建音频推流连接...";
      _connectionStatus = _statusMessage;
      });

      // 🎯 创建简单的Offer - 使用默认配置
    final offerSdpConstraints = {
      'mandatory': {
          'OfferToReceiveAudio': false,
          'OfferToReceiveVideo': false,
      },
      'optional': [],
    };

      final offer = await _audioPeerConnection!.createOffer(offerSdpConstraints);
      await _audioPeerConnection!.setLocalDescription(offer);
      print("✅ 音频Offer创建成功");

      setState(() {
        _statusMessage = "正在连接SRS服务器...";
      _connectionStatus = _statusMessage;
      });

      // 🎯 发送到SRS的publish接口 - 简单直接
      final publishUrl = '$srsServer/rtc/v1/publish/';
      final requestBody = {
        'api': publishUrl,
        'clientip': null,
        'sdp': offer.sdp,
        'streamurl': 'webrtc://$streamHost/live/audio',
      };
      
      print("📤 发送音频推流请求...");
      
      final response = await http.post(
        Uri.parse(publishUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final session = jsonDecode(response.body);
        
        if (session.containsKey('code') && session['code'] == 0) {
          if (session.containsKey('sdp')) {
            final answer = RTCSessionDescription(session['sdp'], 'answer');
            await _audioPeerConnection!.setRemoteDescription(answer);
            print("✅ 音频流连接建立成功");
            
            setState(() {
              _statusMessage = "音频流已连接，正在获取视频...";
              _connectionStatus = _statusMessage;
            });
          } else {
            throw Exception("SRS响应格式错误: 缺少sdp字段");
          }
        } else {
          // 详细分析SRS错误
          int errorCode = session.containsKey('code') ? session['code'] : -1;
          String errorMsg = session.containsKey('msg') ? session['msg'] : '未提供错误信息';
          
          print("❌ SRS详细错误分析:");
          print("   - 错误码: $errorCode");
          print("   - 错误信息: $errorMsg");
          print("   - 完整响应: ${jsonEncode(session)}");
          
          // 根据错误码提供具体建议
          String detailedError;
          switch (errorCode) {
            case 400:
              detailedError = "SRS请求格式错误 - 可能是SDP格式不兼容";
              print("💡 建议: 检查SDP格式是否符合SRS要求");
              break;
            case 404:
              detailedError = "SRS API端点不存在";
              break;
            case 500:
              detailedError = "SRS服务器内部错误";
              break;
            default:
              detailedError = "SRS API错误 (代码: $errorCode): $errorMsg";
          }
          
          throw Exception(detailedError);
        }
      } else {
        String errorDetail = "HTTP ${response.statusCode}";
        try {
          final errorData = jsonDecode(response.body);
          if (errorData.containsKey('msg')) {
            errorDetail += ": ${errorData['msg']}";
          }
        } catch (_) {
          errorDetail += ": ${response.body}";
        }
        throw Exception("SRS服务器响应错误 - $errorDetail");
      }
    } catch (e) {
      print("❌ 音频流上传失败: $e");
      String detailedError = "音频流上传失败";
      
      if (e.toString().contains('TimeoutException')) {
        detailedError = "连接SRS服务器超时，请检查网络连接";
      } else if (e.toString().contains('SocketException')) {
        detailedError = "无法连接到SRS服务器，请检查服务器状态";
      } else if (e.toString().contains('getUserMedia')) {
        detailedError = "无法获取麦克风权限，请允许浏览器访问麦克风";
      } else {
        detailedError = "音频上传失败: ${e.toString()}";
      }
      
      setState(() {
        _status = ConnectionStatus.failed;
        _statusMessage = detailedError;
        _connectionStatus = _statusMessage;
        _isConnecting = false;
      });
    }
  }

  Future<void> _checkAudioDataTransmission() async {
    try {
      print("🔍 检查音频数据传输状态...");
      
      // 基本的音频轨道检查
      if (_audioTrack != null) {
        print("🎤 音频轨道状态: 启用=${_audioTrack!.enabled}");
        _audioTrack!.enabled = true;  // 确保启用
      }
      
      // 简单的WebRTC统计检查
      if (_audioPeerConnection != null) {
        final stats = await _audioPeerConnection!.getStats();
        for (var report in stats) {
          if (report.type == 'outbound-rtp' && report.values['kind'] == 'audio') {
            final bytesSent = report.values['bytesSent'] ?? 0;
            final packetsSent = report.values['packetsSent'] ?? 0;
            print("📊 音频发送状态: 发送字节=$bytesSent, 发送包数=$packetsSent");
            break;
          }
        }
      }
      
      // 检查SRS服务器状态
      await _verifyAudioStreamOnSRS();
      
    } catch (e) {
      print("❌ 音频数据传输检查失败: $e");
    }
  }



  Future<void> _checkMicrophoneInput() async {
    try {
      if (_audioPeerConnection != null && _audioTrack != null) {
        final stats = await _audioPeerConnection!.getStats();
        
        for (var report in stats) {
          // 检查音频源统计
          if (report.type == 'media-source' && report.values['kind'] == 'audio') {
            final audioLevel = report.values['audioLevel'] ?? 0.0;
            final totalAudioEnergy = report.values['totalAudioEnergy'] ?? 0.0;
            final totalSamplesDuration = report.values['totalSamplesDuration'] ?? 0.0;
            
            print("🎤 麦克风输入检测:");
            print("   - 音频级别: $audioLevel");
            print("   - 总音频能量: $totalAudioEnergy");
            print("   - 采样时长: ${totalSamplesDuration}秒");
            
            // 更精确的检测逻辑
            if (audioLevel == 0.0 && totalAudioEnergy < 1e-6) {
              print("⚠️ 音频信号极其微弱 - 可能的原因：");
              print("   1. 🤖 正在Android模拟器运行 - 模拟器麦克风通常有问题");
              print("   2. 📱 建议在真机上测试");
              print("   3. 🔊 检查系统音量和麦克风增益");
              print("   4. 🎙️ 尝试对着设备大声说话");
            } else if (audioLevel > 0.0 || totalAudioEnergy > 1e-6) {
              print("✅ 麦克风正在捕获音频输入");
              if (audioLevel > 0.01) {
                print("🎉 音频信号强度良好！");
              } else {
                print("⚠️ 音频信号较弱，建议调高音量或靠近麦克风");
              }
            }
            break;
          }
          
          // 检查发送统计
          if (report.type == 'outbound-rtp' && report.values['kind'] == 'audio') {
            final bytesSent = report.values['bytesSent'] ?? 0;
            final packetsSent = report.values['packetsSent'] ?? 0;
            print("📤 音频发送统计: 字节=$bytesSent, 包=$packetsSent");
          }
        }
      }
    } catch (e) {
      print("❌ 麦克风检测失败: $e");
    }
  }

  Future<void> _verifyAudioStreamOnSRS() async {
    try {
      print("🔍 检查SRS音频流状态...");
      final response = await http.get(
        Uri.parse('$srsServer/api/v1/streams/'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final streams = data['streams'] as List? ?? [];
        
        for (var stream in streams) {
          if (stream['app'] == 'live' && stream['name'] == 'audio') {
            final frames = stream['frames'] ?? 0;
            print("📊 SRS音频流状态: frames=$frames");
            
            if (frames > 0) {
              print("✅ 音频数据传输正常！");
            } else {
              print("⚠️ SRS显示frames=0，音频数据未传输");
            }
            break;
          }
        }
      }
    } catch (e) {
      print("❌ 检查SRS状态失败: $e");
    }
  }

  Future<void> _playVideoStream() async {
    try {
      print("开始接收视频流...");
      
      final config = {
        'iceServers': [{'urls': 'stun:stun.l.google.com:19302'}]
      };

      _videoPeerConnection = await createPeerConnection(config);
      
      // 监听远端轨道（音频可能先于视频到达）
      _videoPeerConnection?.onTrack = (RTCTrackEvent event) {
        // 先绑定远端流，确保音视频共享同一 MediaStream 上下文
        if (event.streams.isNotEmpty && _remoteRenderer.srcObject == null) {
          _remoteRenderer.srcObject = event.streams[0];
        }

        if (event.track.kind == 'audio') {
          // 缓启动：在视频轨就绪前先静音远端音频，避免开头音频抢跑
          _remoteAudioTrack = event.track;
          if (!_videoTrackArrived) {
            _remoteAudioTrack!.enabled = false;
          } else {
            _remoteAudioTrack!.enabled = true;
          }
        }

        if (event.track.kind == 'video') {
          _videoTrackArrived = true;
          setState(() {
            if (_remoteRenderer.srcObject == null && event.streams.isNotEmpty) {
              _remoteRenderer.srcObject = event.streams[0];
            }
            _isConnecting = false;
            _status = ConnectionStatus.connected;
            _statusMessage = "已连接";
            _connectionStatus = _statusMessage;
            _startStatsTimer();
          });
          // 视频就绪后开启远端音频
          if (_remoteAudioTrack != null) {
            _remoteAudioTrack!.enabled = true;
          }
        }
      };

      _videoPeerConnection?.onConnectionState = (RTCPeerConnectionState state) {
        print("视频连接状态: $state");
      setState(() {
        switch (state) {
          case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
              _status = ConnectionStatus.connected;
            _statusMessage = "已连接";
            _connectionStatus = _statusMessage;
            _isConnecting = false;
            // 连接建立后再统一设置扬声器
            Helper.setSpeakerphoneOn(true);
            break;
          case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
              _status = ConnectionStatus.failed;
            _statusMessage = "视频连接失败";
            _connectionStatus = _statusMessage;
            _isConnecting = false;
            break;
          case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
              _status = ConnectionStatus.disconnected;
            _statusMessage = "视频已断开";
            _connectionStatus = _statusMessage;
            _isConnecting = false;
            break;
          default:
              break;
        }
      });
    };

      // 创建offer
      final offerSdpConstraints = {
        'mandatory': {
          'OfferToReceiveAudio': true,
          'OfferToReceiveVideo': true,
        },
        'optional': [],
      };
      
      final offer = await _videoPeerConnection!.createOffer(offerSdpConstraints);
      await _videoPeerConnection!.setLocalDescription(offer);

      // 发送到SRS的play接口
      final playUrl = '$srsServer/rtc/v1/play/';
      print("📤 发送拉流请求到: $playUrl");
      
      final requestBody = {
        'api': playUrl,
        'clientip': null,
        'sdp': offer.sdp,
        'streamurl': 'webrtc://$streamHost/live/video',
      };
      
      print("📤 请求体: ${jsonEncode(requestBody)}");
      
      final response = await http.post(
        Uri.parse(playUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        final session = jsonDecode(response.body);
        print("📥 视频SRS完整响应: ${jsonEncode(session)}");
        
        // SRS WebRTC API响应格式检查
        if (session.containsKey('code') && session['code'] == 0) {
          if (session.containsKey('sdp')) {
            final answer = RTCSessionDescription(session['sdp'], 'answer');
            await _videoPeerConnection!.setRemoteDescription(answer);
            print("✅ 视频流连接成功");
            setState(() {
              _status = ConnectionStatus.connected;
              _statusMessage = "已连接";
              _connectionStatus = _statusMessage;
              _isConnecting = false;
              _startStatsTimer();
            });
          } else {
            throw Exception("视频SRS响应格式错误: 缺少sdp字段");
        }
      } else {
          String errorMsg = session.containsKey('msg') ? session['msg'] : '未知错误';
          throw Exception("视频SRS API错误: $errorMsg");
        }
      } else {
        String errorDetail = "HTTP ${response.statusCode}";
        try {
          final errorData = jsonDecode(response.body);
          if (errorData.containsKey('msg')) {
            errorDetail += ": ${errorData['msg']}";
          }
        } catch (_) {
          errorDetail += ": ${response.body}";
        }
        throw Exception("视频流连接失败 - $errorDetail");
      }
    } catch (e) {
      print("❌ 视频流连接失败: $e");
      setState(() {
        _status = ConnectionStatus.failed;
        _statusMessage = "视频流连接失败: ${e.toString()}";
        _connectionStatus = _statusMessage;
        _isConnecting = false;
      });
    }
  }

  @override
  void dispose() {
    _controlsTimer?.cancel();
    _remoteRenderer.dispose();
    _audioPeerConnection?.close();
    _videoPeerConnection?.close();
    _localStream?.dispose();
    _statsTimer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  void _toggleMic() {
    if (_audioTrack != null) {
      setState(() {
        _micEnabled = !_micEnabled;
        _audioTrack!.enabled = _micEnabled;
      });
    }
    _showControlsTemporarily();
  }

  void _reconnect() {
    _audioPeerConnection?.close();
    _videoPeerConnection?.close();
    _localStream?.dispose();
    _statsTimer?.cancel();
    _prevBytesReceived = 0;
    _prevFramesDecoded = 0;
    _prevTimestampMs = 0;
    initRenderers();
    _showControlsTemporarily();
  }



  void _showControlsTemporarily() {
    setState(() {
      _showControls = true;
    });
    _startControlsTimer();
  }

  void _startStatsTimer() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      await _updateStats();
    });
  }

  Future<void> _updateStats() async {
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      // 下行视频统计
      if (_videoPeerConnection != null) {
        final stats = await _videoPeerConnection!.getStats();
        int? bytesReceived;
        int? framesDecoded;
        int? packetsReceived;
        int? packetsLost;
        int? rttMs;

        for (final report in stats) {
          final type = report.type;
          final v = report.values;
          if (type == 'inbound-rtp' && v['kind'] == 'video') {
            bytesReceived = _toInt(v['bytesReceived']);
            framesDecoded = _toInt(v['framesDecoded']);
            packetsReceived = _toInt(v['packetsReceived']);
            packetsLost = _toInt(v['packetsLost']);
          }
          if (type == 'candidate-pair' && (v['state'] == 'succeeded' || v['selected'] == true)) {
            final rttSec = _toDouble(v['currentRoundTripTime']);
            if (rttSec != null) rttMs = (rttSec * 1000).round();
          }
        }

        if (bytesReceived != null) {
          if (_prevTimestampMs != 0 && _prevBytesReceived != 0) {
            final dtMs = (nowMs - _prevTimestampMs).clamp(1, 10000);
            final db = (bytesReceived - _prevBytesReceived).clamp(0, 1 << 31);
            _bitrateKbps = ((db * 8) / dtMs).round();
          }
          _prevBytesReceived = bytesReceived;
          _prevTimestampMs = nowMs;
        }

        if (framesDecoded != null && _prevFramesDecoded != 0) {
          final df = (framesDecoded - _prevFramesDecoded).clamp(0, 1 << 31);
          _fps = df; // 每秒统计一次
        }
        if (framesDecoded != null) _prevFramesDecoded = framesDecoded;

        if (packetsLost != null && packetsReceived != null && (packetsLost + packetsReceived) > 0) {
          _packetLossPercent = (packetsLost * 100.0) / (packetsLost + packetsReceived);
        }
        if (rttMs != null) _rttMs = rttMs;
      }

      // 上行音频电平
      if (_audioPeerConnection != null) {
        final stats = await _audioPeerConnection!.getStats();
        for (final report in stats) {
          if (report.type == 'media-source' && report.values['kind'] == 'audio') {
            final level = _toDouble(report.values['audioLevel']) ?? 0.0;
            _audioLevel = level.clamp(0.0, 1.0);
            break;
          }
        }
      }

      _qualityLabel = _computeQualityLabel();
      if (mounted) setState(() {});
    } catch (_) {
      // 忽略统计异常
    }
  }

  int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is double) return v.round();
    if (v is String) return int.tryParse(v);
    return null;
  }

  double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  String _computeQualityLabel() {
    if (_packetLossPercent > 10 || _rttMs > 400 || _bitrateKbps < 300) return '较差';
    if (_packetLossPercent > 3 || _rttMs > 200 || _bitrateKbps < 800) return '一般';
    return '良好';
  }

  Color _statusDotColor() {
    switch (_status) {
      case ConnectionStatus.connected:
        return Colors.green;
      case ConnectionStatus.connecting:
        return Colors.orange;
      case ConnectionStatus.failed:
        return Colors.red;
      case ConnectionStatus.disconnected:
        return Colors.grey;
    }
  }

  // 全屏逻辑已移除

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD700).withOpacity(0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Icon(
                Icons.video_call,
                color: Color(0xFFD32F2F),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI视频党史教学',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '实时互动 · 智能问答',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // 可以在这里添加其他功能按钮，如设置、帮助等
        ],
        backgroundColor: const Color(0xFFD32F2F),
        elevation: 8,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFBF5),
              Color(0xFFFAF6F0),
            ],
          ),
        ),
        child: Stack(
          children: [
            // 背景装饰
            Positioned.fill(
              child: CustomPaint(
                painter: VideoBackgroundPainter(),
              ),
            ),
            
            // 主要内容区域
            Column(
              children: [
                // 顶部状态栏
                _buildStatusBar(),
                
                // 视频显示区域（加大比例）
                Expanded(
                  flex: 6,
                  child: _buildVideoArea(),
                ),
                
                // 底部控制区域
                Expanded(
                  flex: 3,
                  child: _buildControlArea(),
                ),
              ],
            ),
            

            
            // 连接错误提示（基于枚举状态）
            if (_status == ConnectionStatus.failed || _status == ConnectionStatus.disconnected)
              _buildErrorOverlay(),
          ],
        ),
      ),
    );
  }

  // 顶部状态栏
  Widget _buildStatusBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD32F2F), Color(0xFF8B0000)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD32F2F).withOpacity(0.3),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // 连接状态指示器
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: _statusDotColor(),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _statusDotColor().withOpacity(0.6),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          
          // 状态文本 + 实时统计
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _isConnecting ? "正在连接..." : _statusMessage,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!_isConnecting)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      "码率 ${_bitrateKbps}kbps · FPS ${_fps} · 丢包 ${_packetLossPercent.toStringAsFixed(1)}% · RTT ${_rttMs}ms",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          
          // 连接质量指示器
          if (!_isConnecting)
            Row(
              children: [
                Icon(
                  _qualityLabel == '良好'
                      ? Icons.signal_cellular_4_bar
                      : _qualityLabel == '一般'
                          ? Icons.network_cell
                          : Icons.signal_cellular_off,
                  color: _qualityLabel == '良好'
                      ? Colors.white.withOpacity(0.9)
                      : _qualityLabel == '一般'
                          ? Colors.orangeAccent
                          : Colors.redAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  _qualityLabel,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // 视频显示区域
  Widget _buildVideoArea() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD32F2F).withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 3,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _isConnecting
                ? _buildConnectingState()
                : _buildVideoContent(),
          ),
        ),
      ),
    );
  }

  // 连接中状态
  Widget _buildConnectingState() {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.2,
          colors: [
            const Color(0xFF8B0000),
            const Color(0xFF4A0000),
            const Color(0xFF1A0000),
          ],
          stops: const [0.3, 0.7, 1.0],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 旋转的连接图标
            TweenAnimationBuilder<double>(
              duration: const Duration(seconds: 2),
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Transform.rotate(
                  angle: value * 2 * 3.14159,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.video_call,
                      color: Color(0xFFD32F2F),
                      size: 40,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              "正在连接AI党史老师...",
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "请稍候，正在建立视频连接",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 视频内容
  Widget _buildVideoContent() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 视频层
        RTCVideoView(
          _remoteRenderer,
          objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
        ),
        
        // 视频信息覆盖层
        Positioned(
          top: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.live_tv,
                  color: Colors.red,
                  size: 16,
                ),
                const SizedBox(width: 6),
                const Text(
                  "直播中",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // 轻微渐变遮罩
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 100,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.3),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // 底部控制区域
  Widget _buildControlArea() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildControlButton(
            icon: _micEnabled ? Icons.mic : Icons.mic_off,
            label: _micEnabled ? "麦克风" : "静音",
            color: _micEnabled ? const Color(0xFFD32F2F) : Colors.grey,
            onPressed: _toggleMic,
            level: _micEnabled ? _audioLevel : 0.0,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFD32F2F).withOpacity(0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFD32F2F).withOpacity(0.15)),
              ),
              child: Text(
                _connectionStatus,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFD32F2F),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildControlButton(
            icon: Icons.refresh,
            label: "重连",
            color: Colors.blue,
            onPressed: _reconnect,
          ),
        ],
      ),
    );
  }

  // 控制按钮组件
  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
    double? level,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 2,
            ),
            shape: BoxShape.circle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (level != null)
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: CircularProgressIndicator(
                    value: level.clamp(0.0, 1.0),
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    backgroundColor: color.withOpacity(0.15),
                  ),
                ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: onPressed,
                  child: Icon(
                    icon,
                    color: color,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }





  // 错误覆盖层
  Widget _buildErrorOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.8),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 30,
                spreadRadius: 10,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                "连接失败",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFD32F2F),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _connectionStatus,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _reconnect,
                icon: const Icon(Icons.refresh),
                label: const Text("重新连接"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD32F2F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
}
