#include "kernels.hpp"
#include <array>
#include <cstdlib>
#include <iostream>
#include <numeric>
#include <random>
#include <string>

using lab::Buffer;
const bool debug = std::getenv("LAB_DEBUG") && std::string(std::getenv("LAB_DEBUG")) == "1";

std::ostream &operator<<(std::ostream &os, const Buffer &v) {
    os << '[';
    for (size_t i = 0; i < v.size(); ++i)
        os << (i ? ", " : "") << v[i];
    return os << ']';
}

template <class T> void check(const std::string &label, const T &actual, const T &expected) {
    if (debug || actual != expected)
        std::cerr << label << " expected=" << expected << " actual=" << actual << '\n';
    if (actual != expected)
        throw std::runtime_error(label);
}

template <class F> void reject(const char *label, F call) {
    try {
        call();
    } catch (const std::invalid_argument &e) {
        if (debug)
            std::cout << label << " rejected: " << e.what() << '\n';
        return;
    }
    throw std::runtime_error(std::string("accepted invalid case: ") + label);
}

int main() try {
    for (uint32_t a : {0u, 1u, 48u, 97u, 0xffffffffu})
        for (uint32_t b : {0u, 1u, 18u, 89u, 0x80000000u})
            check("gcd " + std::to_string(a) + " " + std::to_string(b), lab::gcd(a, b), std::gcd(a, b));
    std::cout << "gcd: 25 pairs passed\n";

    std::mt19937 rng(42);
    std::uniform_int_distribution<int32_t> sample(-100000, 100000);
    for (size_t n = 0; n <= 33; ++n) {
        Buffer a(n), b(n), result(n, -777), expected(n, -777);
        uint32_t sum = 0;
        for (size_t i = 0; i < n; ++i) {
            a[i] = sample(rng);
            b[i] = sample(rng);
            // Unsigned arithmetic matches the low 32 bits without signed overflow.
            sum += uint32_t(a[i]) * uint32_t(b[i]);
        }
        check("dot n=" + std::to_string(n), uint32_t(lab::dot(a, b)), sum);
        for (size_t i = 1; i + 1 < n; ++i)
            expected[i] = a[i - 1] - 2 * a[i] + a[i + 1];
        lab::stencil(a, result);
        check("stencil n=" + std::to_string(n), result, expected);
    }
    std::cout << "dot and stencil: 34 lengths each passed\n";

    std::uniform_int_distribution<int32_t> small(-8, 8);
    const std::array<int, 3> shapes[] = {{2, 3, 2}, {1, 1, 1}, {3, 5, 4}, {2, 0, 3}, {0, 2, 3}, {3, 2, 0}};
    for (auto [m, k, n] : shapes) {
        Buffer a(m * k), b(k * n), c(m * n, 7), expected = c;
        for (auto &v : a)
            v = small(rng);
        for (auto &v : b)
            v = small(rng);
        for (int i = 0; i < m; ++i)
            for (int j = 0; j < n; ++j)
                for (int t = 0; t < k; ++t)
                    expected[i * n + j] += a[i * k + t] * b[t * n + j];
        lab::multiply(lab::matrix(a, m, k), lab::matrix(b, k, n), lab::matrix(c, m, n));
        check("matmul " + std::to_string(m) + "x" + std::to_string(k) + "x" + std::to_string(n), c, expected);
    }
    std::cout << "matmul: 6 shapes passed\n";

    Buffer x(4), y(2), z(4);
    reject("length", [&] { lab::dot(x, y); });
    reject("alias", [&] { lab::stencil(x, x); });
    reject("shape", [&] { lab::matrix(x, 3, 2); });
    reject("inner dimension", [&] { lab::multiply(lab::matrix(x, 2, 2), lab::matrix(y, 1, 2), lab::matrix(z, 2, 2)); });
    std::cout << "PASS: 99 native cases and 4 invalid inputs\n";
    return 0;
} catch (const std::exception &error) {
    std::cerr << "FAIL: " << error.what() << '\n';
    return 1;
}
