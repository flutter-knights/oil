abstract class AssetsDir {
  static String fontsDir(String fontName) => 'assets/fonts/$fontName';
  static String imagesDir(String imageName) => 'assets/images/$imageName';
  static String iconsDir(String iconName) => 'assets/icons/$iconName';
  static String svgsDir(String svgName) => 'assets/svgs/$svgName';
}

extension AssetExtension on String {
  String get svg => '$this.svg';
  String get png => '$this.png';
  String get jpg => '$this.jpg';
  String get ttf => '$this.ttf';
  String get otf => '$this.otf';
}
