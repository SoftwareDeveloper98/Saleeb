/// Banner height / width for each configurable aspect.
double bannerRatio(String aspect) => switch (aspect) {
  'banner' => 3 / 1,
  'card' => 4 / 3,
  _ => 16 / 7,
};

/// How much of the width one page takes (phones show one banner with a peek
/// of the next; tablets and web show more banners side by side).
double carouselFraction(double width) => width >= 1000 ? 0.46 : (width >= 640 ? 0.72 : 0.92);

/// Which banner is next when sliding automatically (wraps around).
int nextBannerIndex(int current, int count) => count <= 1 ? 0 : (current + 1) % count;
