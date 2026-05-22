// features/home/widgets/post_carousel.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class PostCarousel extends StatefulWidget {
  const PostCarousel({Key? key}) : super(key: key);

  @override
  State<PostCarousel> createState() => _PostCarouselState();
}

class _PostCarouselState extends State<PostCarousel> {
  late final PageController _controller;
  int _currentPage = 0;
  Timer? _autoScrollTimer;

  // ── Post data ───────────────────────────────────────────────────────────────
  final List<_PostData> _posts = const [
    _PostData(
      imagePath: 'assets/post1.png',
      tag: 'Style Tip',
      headline: 'Dress smart,\ndress right',
      highlight: 'smart',
      body: "We'll help you pick the perfect match!",
      accentColor: Color(0xFF2E7D7A),
    ),
    _PostData(
      imagePath: 'assets/post2.png',
      tag: 'AI Powered',
      headline: 'Your wardrobe,\nreimagined',
      highlight: 'wardrobe',
      body: 'Let AI curate outfits tailored just for you.',
      accentColor: Color(0xFF1F5956),
    ),
    _PostData(
      imagePath: 'assets/post3.png',
      tag: 'Weather Ready',
      headline: 'Dress for\nthe weather',
      highlight: 'weather',
      body: 'Real-time suggestions based on today\'s forecast.',
      accentColor: Color(0xFF3DA3A0),
    ),
    _PostData(
      imagePath: 'assets/post4.png',
      tag: 'Explore',
      headline: 'Find shops\nnear you',
      highlight: 'shops',
      body: 'Discover the best fashion stores in your area.',
      accentColor: Color(0xFFC9A227),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 1.0);
    _startAutoScroll();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_currentPage + 1) % _posts.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  void _resetAutoScroll() {
    _startAutoScroll();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section header ─────────────────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Style Feed',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            // Dot indicators
            Row(
              children: List.generate(_posts.length, (i) {
                final active = i == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.only(left: 5),
                  width: active ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primary
                        : (isDark ? AppColors.darkBorder : AppColors.border),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // ── PageView ───────────────────────────────────────────────────────
        SizedBox(
          height: 148,
          child: PageView.builder(
            controller: _controller,
            itemCount: _posts.length,
            onPageChanged: (page) {
              setState(() => _currentPage = page);
              _resetAutoScroll();
            },
            itemBuilder: (_, index) => _PostCard(
              data: _posts[index],
              isDark: isDark,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Post Card ──────────────────────────────────────────────────────────────────
class _PostCard extends StatefulWidget {
  final _PostData data;
  final bool isDark;

  const _PostCard({required this.data, required this.isDark});

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.97)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) => _ctrl.reverse(),
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          margin: const EdgeInsets.only(right: 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: data.accentColor.withOpacity(0.22),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                // ── Full-bleed image ───────────────────────────────────────
                Positioned.fill(
                  child: Image.asset(
                    data.imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            data.accentColor.withOpacity(0.15),
                            data.accentColor.withOpacity(0.05),
                          ],
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.image_outlined,
                          size: 40,
                          color: data.accentColor.withOpacity(0.4),
                        ),
                      ),
                    ),
                  ),
                ),

                // ── Gradient overlay (left side for text readability) ──────
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.black.withOpacity(0.55),
                          Colors.black.withOpacity(0.25),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),

                // ── Text content ────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tag pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: data.accentColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: data.accentColor.withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          data.tag,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),

                      const Spacer(),

                      // Headline with highlighted word
                      _HighlightedText(
                        text: data.headline,
                        highlight: data.highlight,
                        highlightColor: Color.lerp(
                            data.accentColor, Colors.white, 0.5) ??
                            data.accentColor,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.2,
                          letterSpacing: -0.3,
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Body text
                      Text(
                        data.body,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withOpacity(0.82),
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // ── Accent line at bottom ───────────────────────────────────
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          data.accentColor,
                          data.accentColor.withOpacity(0),
                        ],
                      ),
                    ),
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

// ── Highlighted Text ───────────────────────────────────────────────────────────
class _HighlightedText extends StatelessWidget {
  final String text;
  final String highlight;
  final Color highlightColor;
  final TextStyle style;

  const _HighlightedText({
    required this.text,
    required this.highlight,
    required this.highlightColor,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    final lowerText = text.toLowerCase();
    final lowerHighlight = highlight.toLowerCase();
    final idx = lowerText.indexOf(lowerHighlight);

    if (idx == -1) {
      return Text(text, style: style);
    }

    final before = text.substring(0, idx);
    final matched = text.substring(idx, idx + highlight.length);
    final after = text.substring(idx + highlight.length);

    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (before.isNotEmpty) TextSpan(text: before),
          TextSpan(
            text: matched,
            style: TextStyle(color: highlightColor),
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
    );
  }
}

// ── Data model ─────────────────────────────────────────────────────────────────
class _PostData {
  final String imagePath;
  final String tag;
  final String headline;
  final String highlight;
  final String body;
  final Color accentColor;

  const _PostData({
    required this.imagePath,
    required this.tag,
    required this.headline,
    required this.highlight,
    required this.body,
    required this.accentColor,
  });
}