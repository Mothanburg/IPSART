#include "core/compute.hpp"
#include <algorithm>
#include <cmath>
#include <iostream>
#include <random>
#include <string_view>
#include <vector>

void require(bool ok) {
  if (!ok)
    throw std::runtime_error("Native regression failed");
}

template <class T> void test(bool gpu) {
  using namespace ipsart;
  (void)gpu;
  bool zeroRejected = false;
  try {
    Job{3, 3, 1, false, 0, 2, 1.}.check(9);
  } catch (const std::invalid_argument &) {
    zeroRejected = true;
  }
  require(zeroRejected);
  auto run = [&](Job j, const std::vector<T> &x) {
    std::vector<T> expected(j.outputSize());
    cpu<T>(j, x, expected);
#ifdef IPSART_VULKAN
    if (gpu) {
      std::vector<T> actual(j.outputSize());
      auto m = vulkan<T>(j, x, actual);
      require(m.transferBytes == (x.size() + actual.size()) * sizeof(T));
      for (size_t k = 0; k < actual.size(); ++k)
        require(std::abs(actual[k] - expected[k]) <
                (sizeof(T) == 4 ? 1e-4 : 1e-11));
    }
#endif
    return expected;
  };
  std::vector<T> matrix = {7, 3, 1, 2, 0, 0, 1, 0, 0};
  std::vector<T> powers(4);
  for (auto model : {Model::Yamaguchi, Model::G4U}) {
    decompose<T>(model, 3, matrix, powers);
    double s = 5.125 + (1.375 * 1.375 + (model == Model::G4U)) / 5.125;
    require(std::abs(powers[0] - s) < 1e-6 &&
            std::abs(powers[1] - (7.25 - s)) < 1e-6 && powers[2] == T(3.75) &&
            powers[3] == 0);
  }
  matrix = {1, 1, 0, 0, 0, 0, 0, 0, 0};
  std::vector<T> haa(3);
  decompose<T>(Model::Cloude, 3, matrix, haa);
  require(std::abs(haa[0] - std::log(2.) / std::log(3.)) < 1e-6 &&
          haa[1] == 45 && haa[2] == 1);
  matrix[2] = -1;
  try {
    decompose<T>(Model::Cloude, 3, matrix, haa);
    require(false);
  } catch (const std::invalid_argument &) {
  }
  std::vector<T> ramp(60);
  for (size_t i = 0; i < ramp.size(); ++i)
    ramp[i] = T(i);
  auto mean = run({5, 6, 2, false, 2, 3, 1.0}, ramp);
  require(mean ==
          std::vector<T>({5.5, 7.5, 20.5, 22.5, 35.5, 37.5, 50.5, 52.5}));
  std::mt19937 rng(42);
  for (unsigned n : {2u, 3u, 4u}) {
    Job job{19, 23, n * n, true, n, 1, 4.25};
    std::vector<T> x(job.outputSize(), T(2));
    require(run(job, x) == x);
    std::generate(x.begin(), x.end(),
                  [&] { return std::uniform_real_distribution<T>(0, 5)(rng); });
    auto nearFlat = x;
    for (size_t i = 0; i < job.height * job.width * n; ++i)
      nearFlat[i] = T(1) + T(i % 3) * std::numeric_limits<T>::epsilon();
    run(job, nearFlat);
    x[100] = T(100);
    auto y = run(job, x);
    require(y[100] > 10 && y[100] < 100);
  }
  try {
    Job{3, 2, 2, true, 3, 1, 4.0}.check(12);
    require(false);
  } catch (const std::invalid_argument &) {
  }
  try {
    Job{3, 2, 4, true, 2, 1, 0.0}.check(24);
    require(false);
  } catch (const std::invalid_argument &) {
  }
}

int main(int argc, char **) {
  try {
    test<float>(argc > 1);
    try {
      test<double>(argc > 1);
    } catch (const std::runtime_error &e) {
      if (argc == 1 || std::string_view(e.what()) !=
                           "No Vulkan compute device supporting FP64")
        throw;
      std::cout << "FP64 unavailable, precision rejection verified\n";
    }
#ifdef IPSART_VULKAN
    if (argc > 1) {
      // Verify explicit Vulkan cleanup and clean re-initialization.
      ipsart::shutdownVulkan();
      test<float>(true);
      ipsart::shutdownVulkan();
    }
#endif
  } catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
  }
}
