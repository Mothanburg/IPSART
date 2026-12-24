#pragma once
#include <concepts>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <span>
#include <stdexcept>
#include <string>

namespace ipsart {
template <class T>
concept Sample = std::same_as<T, float> || std::same_as<T, double>;

struct Job {
  uint32_t height, width, planes;
  bool lee;
  uint32_t a, b; // Lee: diagonal count, ENL. Mean: row and column looks.
  uint32_t rows() const { return lee ? height : height / a; }
  uint32_t cols() const { return lee ? width : width / b; }
  void check(size_t input) const {
    if (!height || !width || !planes || !a || !b || height > INT32_MAX - 8 ||
        width > INT32_MAX - 8 ||
        uint64_t(height) * width > UINT32_MAX / planes ||
        uint64_t(height) * width * planes != input || !rows() || !cols() ||
        (lee && (a < 2 || a > 4 || planes != a * a)))
      throw std::invalid_argument(
          "Invalid image, look factors or polarimetric dimension");
  }
  size_t outputSize() const { return size_t(rows()) * cols() * planes; }
};

struct Metrics {
  double transferSeconds{};
  uint64_t deviceBytes{}, transferBytes{};
  std::string device;
  uint32_t driver{};
  bool physical{};
};

enum class Model : uint32_t { Cloude = 2, Yamaguchi, G4U };
template <Sample T>
void decompose(Model, uint32_t, std::span<const T>, std::span<T>);

template <Sample T> Metrics cpu(Job, std::span<const T>, std::span<T>);
template <Sample T> Metrics vulkan(Job, std::span<const T>, std::span<T>);
} // namespace ipsart
