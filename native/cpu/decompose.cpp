#include "core/compute.hpp"
#include <Eigen/Eigenvalues>
#include <algorithm>
#include <cmath>
#include <complex>
#include <numbers>

namespace ipsart {
namespace {
using Complex = std::complex<double>;
using Matrix = Eigen::Matrix<Complex, Eigen::Dynamic, Eigen::Dynamic, 0, 4, 4>;

template <Sample T> bool cloude(uint32_t n, const T *x, T *y, size_t stride) {
  Matrix a(n, n);
  unsigned k = n;
  for (unsigned r = 0; r < n; ++r) {
    a(r, r) = x[r * stride];
    for (unsigned c = r + 1; c < n; ++c) {
      a(c, r) = Complex(x[k * stride], -x[(k + 1) * stride]);
      k += 2;
    }
  }
  Eigen::SelfAdjointEigenSolver<Matrix> solver(a);
  if (solver.info() != Eigen::Success)
    return false;

  auto lambda = solver.eigenvalues().reverse().eval();
  const double tol =
      64 * std::numeric_limits<T>::epsilon() * lambda.cwiseAbs().maxCoeff();
  if (lambda(n - 1) < -tol)
    return false;
  for (unsigned j = 0; j < n; ++j)
    if (lambda(j) < tol)
      lambda(j) = 0;

  double sum = lambda.sum(), entropy = 0, alpha = 0;
  for (unsigned j = 0; j < n && lambda(j) > 0; ++j) {
    double p = lambda(j) / sum;
    entropy -= p * std::log(p);
    alpha +=
        p *
        std::acos(std::min(1., std::abs(solver.eigenvectors()(0, n - 1 - j))));
  }

  int i = n == 2 ? 0 : 1;
  y[0] = T(entropy / std::log(n));
  y[stride] = T(alpha * 180 / std::numbers::pi);
  y[2 * stride] =
      lambda(i) > 0
          ? T((lambda(i) - lambda(i + 1)) / (lambda(i) + lambda(i + 1)))
          : T(0);
  return true;
}

template <Sample T>
void fourPower(bool general, const T *x, T *y, size_t stride) {
  T a = x[0], b = x[stride], c = x[2 * stride], z = x[7 * stride];
  T total = a + b + c;
  T angle = std::atan2(2 * z, b - c) / 2;
  std::complex<T> u(x[3 * stride], x[4 * stride]),
      v(x[5 * stride], x[6 * stride]);
  auto p = u * std::cos(angle) + v * std::sin(angle);
  auto q = v * std::cos(angle) - u * std::sin(angle);
  c = std::max(T(0), (b + c - std::hypot(b - c, 2 * z)) / 2);
  b = total - a - c;
  T helix = 2 * std::abs(x[8 * stride]);
  if (helix > 2 * c)
    helix = 0;

  bool dipole =
      general ? a - b + 7 * c / 8 + helix / 16 > 0 : a > b - helix / 2;
  auto corr = general ? p + q : p;
  T vv = a + b - 2 * p.real(), hh = a + b + 2 * p.real();
  T tol = 16 * std::numeric_limits<T>::epsilon() *
          std::max(std::abs(hh), std::abs(vv));
  bool low = dipole && vv < hh * T(std::pow(10., -0.2)) - tol;
  bool high = dipole && vv > hh * T(std::pow(10., 0.2)) + tol;

  T factor = !dipole ? T(15. / 16) : low || high ? T(15. / 8) : T(2);
  T volume = std::min(total - helix, factor * (2 * c - helix));
  if (low)
    corr -= volume / 6;
  if (high)
    corr += volume / 6;

  T remaining = total - helix - volume;
  T s = dipole ? a - volume / 2 : a, d = remaining - s;
  if (dipole && 2 * a + helix > total) {
    if (s > 0)
      s += std::norm(corr) / s;
  } else if (d > 0) {
    s -= std::norm(corr) / d;
  }

  y[0] = std::min(remaining, std::max(T(0), s));
  y[stride] = remaining - y[0];
  y[2 * stride] = volume;
  y[3 * stride] = helix;
}
} // namespace

template <Sample T>
void decompose(Model model, uint32_t n, std::span<const T> x, std::span<T> y) {
  if (n < 2 || n > 4 || x.empty() || x.size() % (n * n) ||
      (model != Model::Cloude &&
       (n != 3 || (model != Model::Yamaguchi && model != Model::G4U))))
    throw std::invalid_argument("Invalid coherency matrix or decomposition");
  const auto pixels = x.size() / (n * n);
  if (y.size() != pixels * (model == Model::Cloude ? 3 : 4))
    throw std::invalid_argument("Invalid decomposition output");
  bool failed = false;
#ifdef _OPENMP
#pragma omp parallel for reduction(|| : failed) if (pixels >= 4096)
#endif
  for (int64_t i = 0; i < int64_t(pixels); ++i) {
    if (model == Model::Cloude)
      failed |= !cloude(n, x.data() + i, y.data() + i, pixels);
    else
      fourPower(model == Model::G4U, x.data() + i, y.data() + i, pixels);
  }
  if (failed)
    throw std::invalid_argument("Invalid PSD matrix or eigensolver failure");
}

template void decompose<float>(Model, uint32_t, std::span<const float>,
                               std::span<float>);
template void decompose<double>(Model, uint32_t, std::span<const double>,
                                std::span<double>);
} // namespace ipsart
