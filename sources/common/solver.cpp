#include "common/solver.hpp"

#include <Highs.h>

#include <cmath>

#include "common/database.hpp"
#include "common/food_enum.hpp"
#include "common/logging.hpp"
#include "magic_enum/magic_enum.hpp"

void print(const std::vector<double>& vec) {
    constexpr auto food_entries = magic_enum::enum_entries<FoodID>();
    std::string out = "[";
    for (int i = 0; i < food_entries.size(); ++i) {
        if (food_entries[i].first == FoodID::FOOD_NULL) continue;
        out += std::to_string(vec[i]) + ", ";
    }
    out.pop_back();
    out.pop_back();
    out += "]";
    MFCPP::Log::InfoPrint(out);
}

bool MFCPP::Solver::Solve(std::vector<int64_t>&vec, HighsModel &model) {
    Highs highs;
    highs.setOptionValue("output_flag", false);
    HighsStatus return_status = highs.passModel(model);
    assert(return_status == HighsStatus::kOk);

    const HighsLp& lp = highs.getLp();
    //solve
    return_status = highs.run();
    assert(return_status == HighsStatus::kOk);
    const HighsModelStatus& model_status = highs.getModelStatus();
    bool return_value = false;
    switch (model_status) {
        case HighsModelStatus::kOptimal: {
            Log::SuccessPrint("Solver: Success Find Optimal Solution");
            const HighsSolution& solution = highs.getSolution();
            for (size_t i = 0; i < solution.col_value.size(); ++i)
                vec.push_back(static_cast<int64_t>(std::llround(solution.col_value[i])));
            return_value = true;
            break;
        }
        case HighsModelStatus::kInfeasible: {
            Log::ErrorPrint("Solver: Model is infeasible");
            break;
        }
        case HighsModelStatus::kMemoryLimit: {
            Log::ErrorPrint("Solver: Out of memory while finding solution");
            break;
        }
        case HighsModelStatus::kUnbounded: {
            Log::ErrorPrint("Solver: Model can be improved infinitely");
            break;
        }
        default: {
            Log::ErrorPrint("Solver: An error occured while solving the model");
            break;
        }
    }
    highs.resetGlobalScheduler(true);
    highs.releaseMemory();
    return return_value;
    //double cost_ans = 0.0;
    //for (size_t i = 0; i < solution.col_value.size(); ++i) {
    //    cost_ans += solution.col_value[i] * model.lp_.col_cost_[i];
    //}
    //MFCPP::Log::InfoPrint(fmt::format("Cost: {}", cost_ans));
}

void MFCPP::Solver::Generate(HighsModel &model, const Boundary& data,
                             const std::vector<QuantityBounds>& quantityBounds) {
    model.clear();
    Log::InfoPrint(fmt::format("k_min: {}, k_max: {}, p_min: {}, p_max: {}", data.k_min, data.k_max, data.p_min, data.p_max));
    Log::InfoPrint(fmt::format("l_min: {}, l_max: {}, c_min: {}, c_max: {}", data.l_min, data.l_max, data.c_min, data.c_max));
    // Min        f  = a_0*x_0 + a_1*x_1 + ...           where a_i is price of food, x_i is amount of food
    // s.t.   k_min <= k_0*x_0 + k_1*x_1 + ... <= k_max  where k_i is amount calories of food
    //        p_min <= p_0*x_0 + p_1*x_1 + ... <= p_max  where p_i is amount protein of food
    //        l_min <= l_0*x_0 + l_1*x_1 + ... <= l_max  where l_i is amount lipid of food
    //        c_min <= c_0*x_0 + c_1*x_1 + ... <= c_max  where c_i is amount carbonhydrate of food
    Log::InfoPrint(fmt::format("Solver: Generating model with {} selected foods", quantityBounds.size()));
    model.lp_.num_col_ = static_cast<HighsInt>(quantityBounds.size());
    model.lp_.num_row_ = 4;
    model.lp_.sense_ = ObjSense::kMinimize;
    model.lp_.offset_ = 0;
    model.lp_.integrality_.resize(quantityBounds.size(), HighsVarType::kInteger);
    model.lp_.row_lower_ = {data.k_min, data.p_min, data.l_min, data.c_min};
    model.lp_.row_upper_ = {data.k_max, data.p_max, data.l_max, data.c_max};
    model.lp_.a_matrix_.format_ = MatrixFormat::kColwise;
    for (const QuantityBounds& bounds : quantityBounds) {
        const Food& food = Database::getFood(bounds.foodId);
        model.lp_.col_cost_.push_back(food.price);
        model.lp_.col_lower_.push_back(static_cast<double>(bounds.minimum));
        model.lp_.col_upper_.push_back(static_cast<double>(bounds.maximum));
        model.lp_.a_matrix_.index_.insert(model.lp_.a_matrix_.index_.end(), {0, 1, 2, 3});
        model.lp_.a_matrix_.value_.insert(
            model.lp_.a_matrix_.value_.end(),
            {food.kcal, food.protein, food.lipid, food.carbohydrate});
        model.lp_.a_matrix_.start_.push_back(
            static_cast<HighsInt>(model.lp_.a_matrix_.value_.size()));
    }
}