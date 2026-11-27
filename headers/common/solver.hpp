#ifndef KHAUPHANDINHDUONG_SOLVER_HPP
#define KHAUPHANDINHDUONG_SOLVER_HPP
#include <model/HighsModel.h>

#include <cstdint>
#include <vector>

#include "common/food_enum.hpp"

namespace MFCPP::Solver {
    struct Boundary {
        double k_min, k_max; //calories
        double p_min, p_max; // protein
        double l_min, l_max; // lipid
        double c_min, c_max; // carbonhydrate
    };

    struct QuantityBounds {
        FoodID foodId;
        int64_t minimum;
        int64_t maximum;
    };

    bool Solve(std::vector<int64_t>&vec, HighsModel& model);
    void Generate(HighsModel& model, const Boundary& data,
                  const std::vector<QuantityBounds>& quantityBounds);
}

#endif //KHAUPHANDINHDUONG_SOLVER_HPP
