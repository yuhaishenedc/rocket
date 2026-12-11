#include "math.hpp"
#include <limits>
#include <stdexcept>
#include <iostream>
int main() {
  int failures = 0;
  auto check = [&](bool ok) { if (!ok) ++failures; };
  check(checked_add(20, 22) == 42);
  check(checked_add(-2, 2) == 0);
  check(checked_add(0, 0) == 0);
  check(checked_add(std::numeric_limits<int>::min(), 0) == std::numeric_limits<int>::min());
  for (int sign : {-1, 1}) {
    bool threw = false;
    try { checked_add(sign > 0 ? std::numeric_limits<int>::max() : std::numeric_limits<int>::min(), sign); }
    catch (const std::overflow_error&) { threw = true; }
    check(threw);
  }
  if (failures) std::cerr << failures << " failed checks\n";
  return failures ? 1 : 0;
}
