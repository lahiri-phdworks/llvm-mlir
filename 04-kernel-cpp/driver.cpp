#include "kernels.hpp"
#include <iostream>

int main() {
    std::cout << "gcd(48, 18) = " << lab::gcd(48, 18) << '\n';

    lab::Buffer samples{1, 4, 9, 16, 25}, result(samples.size(), 0);
    lab::stencil(samples, result);
    std::cout << "second differences = [";
    for (size_t i = 0; i < result.size(); ++i)
        std::cout << (i ? ", " : "") << result[i];
    std::cout << "]\n";

    lab::Buffer x{1, 2, 3, 4, 5, 6}, y(x.size(), 2);
    std::cout << "dot product = " << lab::dot(x, y) << '\n';

    lab::Buffer a{1, 2, 3, 4, 5, 6}, b{7, 8, 9, 10, 11, 12}, c(4, 0);
    lab::multiply(lab::matrix(a, 2, 3), lab::matrix(b, 3, 2), lab::matrix(c, 2, 2));
    std::cout << "matrix product = [" << c[0] << ", " << c[1] << "] [" << c[2] << ", " << c[3] << "]\n";
}
