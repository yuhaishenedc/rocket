#include "math.hpp"
#include <limits>
#include <stdexcept>

int checked_add(int a, int b) {
  if ((b > 0 && a > std::numeric_limits<int>::max() - b) ||
      (b < 0 && a < std::numeric_limits<int>::min() - b)) {
    throw std::overflow_error("integer addition overflow");
  }
  int result = a + b; // BREAKPOINT: inspect a, b and result after next.
  return result;
}
