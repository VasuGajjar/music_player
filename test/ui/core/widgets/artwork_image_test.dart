import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/ui/core/widgets/artwork_image.dart';

void main() {
  const google = 'https://yt3.googleusercontent.com/abc=w120-h120-l90-rj';

  test('asks for a size that fits', () {
    expect(artworkUrlFor(google, pixels: 100), endsWith('=w120-h120-l90-rj'));
    expect(artworkUrlFor(google, pixels: 144), endsWith('=w226-h226-l90-rj'));
    expect(artworkUrlFor(google, pixels: 900), endsWith('=w544-h544-l90-rj'));
  });

  test('keeps a wide photo cropped to a square', () {
    const photo = 'https://lh3.googleusercontent.com/abc=w544-h544-p-l90-rj';
    expect(artworkUrlFor(photo, pixels: 100), endsWith('=w120-h120-p-l90-rj'));
  });

  test('leaves other pictures alone', () {
    const still = 'https://i.ytimg.com/vi/x/hqdefault.jpg?sqp=a&rs=b';
    expect(artworkUrlFor(still, pixels: 100), still);
  });
}
