#include "core/compute.hpp"
#include <Eigen/Core>
#include <algorithm>
#include <array>
#include <cmath>
#include <ranges>

namespace ipsart {
namespace {
template <Sample T> void filter(Job j, std::span<const T> x, std::span<T> y) {
  const auto pixels = j.height * j.width;
  using Vector = Eigen::Matrix<T, Eigen::Dynamic, 1>;
  Vector power = Eigen::Map<const Vector>(x.data(), pixels);
  for (uint32_t k = 1; k < j.a; ++k)
    power += Eigen::Map<const Vector>(x.data() + k * pixels, pixels);
  const T looks = static_cast<T>(j.looks);
  constexpr int dr[] = {1, 0, 1, -1}, dc[] = {0, 1, 1, 1};

#ifdef _OPENMP
#pragma omp parallel for if (pixels >= 65536)
#endif
  for (int64_t i = 0; i < int64_t(pixels); ++i) {
    auto at = [&](int r, int c) -> uint32_t {
      auto row = std::clamp(int(i % j.height) + r, 0, int(j.height) - 1);
      auto col = std::clamp(int(i / j.height) + c, 0, int(j.width) - 1);
      return row + col * j.height;
    };

    auto box = [&](int r, int c) {
      T s{};
      for (int v = -1; v <= 1; ++v)
        for (int u = -1; u <= 1; ++u)
          s += power[at(r + u, c + v)];
      return s;
    };

    T center = box(0, 0), best = -1;
    int dy = 0, dx = 0;
    for (int k : std::views::iota(0, 4)) {
      T plus = box(2 * dr[k], 2 * dc[k]), minus = box(-2 * dr[k], -2 * dc[k]);
      T gradient = std::abs(plus - minus);
      T tol = 32 * std::numeric_limits<T>::epsilon() *
              std::max({std::abs(center), std::abs(plus), std::abs(minus)});
      if (k == 0 || gradient > best + tol) {
        best = gradient;
        int side =
            std::abs(plus - center) > std::abs(minus - center) + tol ? -1 : 1;
        dy = side * dr[k];
        dx = side * dc[k];
      }
    }

    std::array<T, 16> sums{};
    T sum{}, diff{}, sq{};
    for (int c = -3; c <= 3; ++c)
      for (int r = -3; r <= 3; ++r) {
        if (r * dy + c * dx < 0)
          continue;
        auto index = at(r, c);
        T s = power[index];
        sum += s;
        T delta = s - power[i];
        diff += delta;
        sq += delta * delta;
        for (uint32_t k = 0; k < j.planes; ++k)
          sums[k] += x[index + k * pixels];
      }

    T mu = sum / 28;
    T variance = std::max(T(0), (sq - diff * (diff / 28)) / 27);
    T gain = variance > 0
                 ? std::max(T(0), (looks - mu * mu / variance) / (looks + 1))
                 : 0;
    for (uint32_t k = 0; k < j.planes; ++k) {
      T mean = sums[k] / 28;
      auto pos = i + k * pixels;
      y[pos] = mean + gain * (x[pos] - mean);
    }
  }
}
} // namespace

template <Sample T> Metrics cpu(Job j, std::span<const T> x, std::span<T> y) {
  j.check(x.size());
  if (y.size() != j.outputSize())
    throw std::invalid_argument("Output size mismatch");
  if (j.lee)
    filter(j, x, y);
  else {
    const auto rows = j.rows(), cols = j.cols();
#ifdef _OPENMP
#pragma omp parallel for if (x.size() >= 262144)
#endif
    for (int64_t col = 0; col < int64_t(cols) * j.planes; ++col) {
      auto first = (col / cols * j.width + col % cols * j.b) * j.height;
      for (uint32_t r = 0; r < rows; ++r) {
        T sum{};
        for (uint32_t v = 0; v < j.b; ++v) {
          auto offset = first + v * j.height + r * j.a;
          for (uint32_t u = 0; u < j.a; ++u)
            sum += x[offset + u];
        }
        y[col * rows + r] = sum / (j.a * j.b);
      }
    }
  }
  return {};
}

template Metrics cpu<float>(Job, std::span<const float>, std::span<float>);
template Metrics cpu<double>(Job, std::span<const double>, std::span<double>);
} // namespace ipsart
