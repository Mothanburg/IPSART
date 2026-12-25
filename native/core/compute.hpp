#pragma once
#include <cmath>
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

enum class Op : uint32_t {
  Multilook = 0,
  RefinedLee = 1,
  Cloude = 2,
  Yamaguchi = 3,
  G4U = 4
};

struct Job {
  uint32_t height{};
  uint32_t width{};
  uint32_t planes{};
  bool lee{};
  uint32_t a{};     // Lee: polarimetric dim (2..4). Multilook: row looks.
  uint32_t b{};     // Multilook: column looks. Ignored when lee == true.
  double looks{1.}; // Lee: positive finite equivalent number of looks (ENL).

  uint32_t rows() const { return lee ? height : height / a; }

  uint32_t cols() const { return lee ? width : width / b; }

  void check(size_t input) const {
    if (!height || !width || !planes || !a || height > INT32_MAX - 8 ||
        width > INT32_MAX - 8 ||
        uint64_t(height) * width > UINT32_MAX / planes ||
        uint64_t(height) * width * planes != input)
      throw std::invalid_argument(
          "Invalid image, look factors or polarimetric dimension");
    if (lee && (a < 2 || a > 4 || planes != a * a || !std::isfinite(looks) ||
                looks <= 0.0))
      throw std::invalid_argument(
          "Invalid image, look factors or polarimetric dimension");
    if (!lee && (!b || !rows() || !cols()))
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

enum class Model : uint32_t { Cloude = 2, Yamaguchi = 3, G4U = 4 };
template <Sample T>
void decompose(Model, uint32_t, std::span<const T>, std::span<T>);

template <Sample T> Metrics cpu(Job, std::span<const T>, std::span<T>);
template <Sample T> Metrics vulkan(Job, std::span<const T>, std::span<T>);
void shutdownVulkan() noexcept;
} // namespace ipsart
