#include "clipper2/clipper.h"
#include "clipper2/clipper.export.h"

#include <cstdint>

namespace {

constexpr std::uint8_t kUnion = 2;
constexpr std::uint8_t kNonZero = 1;
constexpr std::uint8_t kRound = 2;
constexpr std::uint8_t kPolygon = 0;

std::int64_t subject[] = {
    12, 1, 4, 0,
    0, 0, 100, 0, 100, 100, 0, 100,
};

std::int64_t clip[] = {
    12, 1, 4, 0,
    50, -20, 120, -20, 120, 80, 50, 80,
};

}  // namespace

int main() {
  using namespace Clipper2Lib;

  constexpr int kIterations = 500;
  const CRect64 rectangle{0, 0, 100, 100};

  for (int iteration = 0; iteration < kIterations; ++iteration) {
    CPaths64 closed = nullptr;
    CPaths64 open = nullptr;
    if (BooleanOp64(kUnion, kNonZero, subject, nullptr, clip, closed, open) != 0) {
      return 1;
    }

    CPaths64 inflated = InflatePaths64(closed, 3.0, kRound, kPolygon);
    CPaths64 clipped = RectClip64(rectangle, inflated);

    DisposeArray64(clipped);
    DisposeArray64(inflated);
    DisposeArray64(open);
    DisposeArray64(closed);
  }

  return 0;
}
