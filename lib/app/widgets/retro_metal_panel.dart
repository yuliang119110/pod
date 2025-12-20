import 'package:flutter/material.dart';

/// 金属拉丝质感背景条
class MetalBarPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;

  const MetalBarPanel({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: borderRadius ?? BorderRadius.circular(4),
        // 模拟金属光泽的线性渐变
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE0E0E0), // 顶部高光
            Color(0xFFB0B0B0), // 过渡
            Color(0xFFD8D8D8), // 中间亮部
            Color(0xFF909090), // 底部阴影
          ],
          stops: [0.0, 0.1, 0.5, 1.0],
        ),
        boxShadow: [
          // 底部投射阴影
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            offset: const Offset(0, 4),
            blurRadius: 6,
          ),
          // 顶部高光边框效果
          BoxShadow(
            color: Colors.white.withOpacity(0.3),
            offset: const Offset(0, -1),
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
        border: Border.all(
          color: const Color(0xFF606060),
          width: 1,
        ),
      ),
      child: child,
    );
  }
}

/// 拟物化金属旋钮/按钮
class MetalKnob extends StatelessWidget {
  final IconData icon;
  final String label;
  final double size;
  final VoidCallback? onTap;

  const MetalKnob({
    super.key,
    required this.icon,
    required this.label,
    this.size = 60,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // 旋钮侧面的金属渐变
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF0F0F0), // 左上高光
                  Color(0xFF808080), // 右下阴影
                ],
              ),
              boxShadow: [
                // 旋钮投下的阴影
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  offset: const Offset(2, 4),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(3.0),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  // 旋钮顶面材质
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFC0C0C0),
                      Color(0xFFA0A0A0),
                    ],
                  ),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF333333).withOpacity(0.7),
                  size: size * 0.45,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // 蚀刻文字效果
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF404040),
              shadows: [
                Shadow(
                  color: Colors.white.withOpacity(0.5),
                  offset: const Offset(0, 1),
                  blurRadius: 0,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// 带金色边框的金属旋钮（更高级版本）
class GoldRimMetalKnob extends StatelessWidget {
  final IconData icon;
  final String label;
  final double size;
  final VoidCallback? onTap;

  const GoldRimMetalKnob({
    super.key,
    required this.icon,
    required this.label,
    this.size = 58,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 金色外圈
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFD4A84B),
                  Color(0xFFB8860B),
                  Color(0xFF8B6914),
                  Color(0xFF6B5210),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  offset: const Offset(0, 3),
                  blurRadius: 4,
                ),
                BoxShadow(
                  color: const Color(0xFFD4A84B).withOpacity(0.3),
                  offset: const Offset(0, -1),
                  blurRadius: 2,
                ),
              ],
            ),
            child: Container(
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFD0D0D0),
                    Color(0xFFB8B8B8),
                    Color(0xFFA0A0A0),
                    Color(0xFF888888),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ],
              ),
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF606060),
                      Color(0xFF484848),
                      Color(0xFF383838),
                      Color(0xFF282828),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      offset: const Offset(0, 2),
                      blurRadius: 3,
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFFB0B0B0),
                  size: size * 0.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF404040),
              letterSpacing: 0.3,
              shadows: [
                Shadow(
                  color: Colors.white.withOpacity(0.5),
                  offset: const Offset(0, 1),
                  blurRadius: 0,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 金属播放按钮（用于列表项）
class MetalPlayButton extends StatelessWidget {
  final bool isPlaying;
  final double size;
  final VoidCallback? onTap;

  const MetalPlayButton({
    super.key,
    this.isPlaying = false,
    this.size = 38,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE8E8E8),
              Color(0xFFD0D0D0),
              Color(0xFFB0B0B0),
              Color(0xFF909090),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              offset: const Offset(1, 2),
              blurRadius: 3,
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.4),
              offset: const Offset(-1, -1),
              blurRadius: 1,
            ),
          ],
        ),
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF686868),
                Color(0xFF505050),
                Color(0xFF383838),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                offset: const Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          child: Icon(
            isPlaying ? Icons.pause : Icons.play_arrow,
            color: const Color(0xFFCCCCCC),
            size: size * 0.47,
          ),
        ),
      ),
    );
  }
}

/// 复古纸张背景面板
class VintagePaperPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;

  const VintagePaperPanel({
    super.key,
    required this.child,
    this.margin,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: borderRadius ?? BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 8,
            spreadRadius: -2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius ?? BorderRadius.circular(6),
        child: Stack(
          children: [
            // 复古纸张背景
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF5E6C8),
                    Color(0xFFEAD9B5),
                    Color(0xFFDFCCA3),
                    Color(0xFFD4BF91),
                  ],
                ),
              ),
            ),
            // 纸张纹理叠加
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.5,
                  colors: [
                    Colors.transparent,
                    Colors.brown.withOpacity(0.08),
                  ],
                ),
              ),
            ),
            // 边缘暗角效果
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.brown.withOpacity(0.15),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.brown.withOpacity(0.2),
                  ],
                  stops: const [0.0, 0.1, 0.9, 1.0],
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// 木纹边框容器
class WoodFrameContainer extends StatelessWidget {
  final Widget child;

  const WoodFrameContainer({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF2D1B0E),
            Color(0xFF4A2C17),
            Color(0xFF5C3A1E),
            Color(0xFF4A2C17),
            Color(0xFF2D1B0E),
          ],
          stops: [0.0, 0.03, 0.5, 0.97, 1.0],
        ),
      ),
      child: child,
    );
  }
}
