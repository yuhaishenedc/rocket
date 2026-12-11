#include "math.hpp"
#include <chrono>
#include <iostream>
#include <string>
#include <thread>

int main(int argc, char** argv) {
  if (argc > 1 && std::string(argv[1]) == "--wait")
    std::this_thread::sleep_for(std::chrono::seconds(30));
  int answer = 0;
  std::thread worker([&answer] { answer = checked_add(20, 22); });
  worker.join();
  std::cout << "answer=" << answer << '\n';
  return answer == 42 ? 0 : 1;
}
