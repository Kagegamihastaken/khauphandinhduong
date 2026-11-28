#include "ui/nutrition_controller.hpp"

#include <Highs.h>
#include <fmt/format.h>
#include <magic_enum/magic_enum.hpp>
#include <model/HighsModel.h>

#include <algorithm>

#include "common/database.hpp"
#include "common/logging.hpp"
#include "common/solver.hpp"

NutritionController::NutritionController(QObject* parent) : QObject(parent) {}

QVariantList NutritionController::foodOptions() const {
    QVariantList foods;
    constexpr auto entries = magic_enum::enum_entries<FoodID>();
    for (const auto& [id, name] : entries) {
        Q_UNUSED(name);
        if (id == FoodID::FOOD_NULL) continue;
        foods.append(QVariantMap{
            {QStringLiteral("id"), static_cast<int>(id)},
            {QStringLiteral("name"), QString::fromStdString(MFCPP::Database::getFood(id).name)}
        });
    }
    return foods;
}

double NutritionController::proteinMinimum() const { return m_proteinMinimum; }
double NutritionController::proteinMaximum() const { return m_proteinMaximum; }
double NutritionController::lipidMinimum() const { return m_lipidMinimum; }
double NutritionController::lipidMaximum() const { return m_lipidMaximum; }
double NutritionController::carbohydrateMinimum() const { return m_carbohydrateMinimum; }
double NutritionController::carbohydrateMaximum() const { return m_carbohydrateMaximum; }

void NutritionController::calculateNutrition(const double minimumCalories, const double maximumCalories) {
    MFCPP::Log::InfoPrint("Resetting dinh duong...");
    m_proteinMinimum = minimumCalories * 0.1 / 4.0;
    m_proteinMaximum = maximumCalories * 0.35 / 4.0;
    m_lipidMinimum = minimumCalories * 0.2 / 9.0;
    m_lipidMaximum = maximumCalories * 0.3 / 9.0;
    m_carbohydrateMinimum = minimumCalories * 0.45 / 4.0;
    m_carbohydrateMaximum = maximumCalories * 0.65 / 4.0;
    emit nutritionChanged();
}

void NutritionController::setProteinMinimum(const double value) {
    m_proteinMinimum = std::clamp(value, 0.0, m_proteinMaximum);
    emit nutritionChanged();
}

void NutritionController::setProteinMaximum(const double value) {
    m_proteinMaximum = std::max(value, m_proteinMinimum);
    emit nutritionChanged();
}

void NutritionController::setLipidMinimum(const double value) {
    m_lipidMinimum = std::clamp(value, 0.0, m_lipidMaximum);
    emit nutritionChanged();
}

void NutritionController::setLipidMaximum(const double value) {
    m_lipidMaximum = std::max(value, m_lipidMinimum);
    emit nutritionChanged();
}

void NutritionController::setCarbohydrateMinimum(const double value) {
    m_carbohydrateMinimum = std::clamp(value, 0.0, m_carbohydrateMaximum);
    emit nutritionChanged();
}

void NutritionController::setCarbohydrateMaximum(const double value) {
    m_carbohydrateMaximum = std::max(value, m_carbohydrateMinimum);
    emit nutritionChanged();
}

void NutritionController::findOptimalPlan(const double minimumCalories, const double maximumCalories,
                                           const QVariantList& selectedFoods) {
    if (selectedFoods.isEmpty()) {
        emit errorOccurred(QStringLiteral("Vui lòng chọn ít nhất một món ăn trước khi tìm thực đơn."));
        return;
    }
    if (minimumCalories > maximumCalories) {
        emit errorOccurred(QStringLiteral("Mức calo tối thiểu không được lớn hơn mức tối đa."));
        return;
    }

    std::vector<MFCPP::Solver::QuantityBounds> quantityBounds;
    quantityBounds.reserve(static_cast<size_t>(selectedFoods.size()));
    for (const QVariant& selectedFood : selectedFoods) {
        const QVariantMap food = selectedFood.toMap();
        bool validFoodId = false;
        bool validMinimum = false;
        bool validMaximum = false;
        const int foodIdValue = food.value(QStringLiteral("foodId")).toInt(&validFoodId);
        const int minimum = food.value(QStringLiteral("minimumQuantity")).toInt(&validMinimum);
        const int maximum = food.value(QStringLiteral("maximumQuantity")).toInt(&validMaximum);
        const auto foodId = magic_enum::enum_cast<FoodID>(foodIdValue);
        if (!validFoodId || !validMinimum || !validMaximum || !foodId.has_value() ||
            foodId.value() == FoodID::FOOD_NULL || minimum < 0 || maximum < minimum || maximum > 99) {
            emit errorOccurred(QStringLiteral("Giới hạn số lượng món ăn không hợp lệ."));
            return;
        }
        if (std::any_of(quantityBounds.cbegin(), quantityBounds.cend(),
                        [id = foodId.value()](const MFCPP::Solver::QuantityBounds& bounds) {
                            return bounds.foodId == id;
                        })) {
            emit errorOccurred(QStringLiteral("Danh sách món ăn có món bị trùng."));
            return;
        }
        quantityBounds.push_back({foodId.value(), minimum, maximum});
    }

    MFCPP::Log::InfoPrint("Selected Food:");
    for (const auto& bounds : quantityBounds) {
        MFCPP::Log::InfoPrint(fmt::format("FoodID: {}, Name: {}, quantity: {}-{}",
                                          static_cast<int>(bounds.foodId),
                                          MFCPP::Database::getFood(bounds.foodId).name,
                                          bounds.minimum, bounds.maximum));
    }

    HighsModel model;
    std::vector<int64_t> solution;
    const MFCPP::Solver::Boundary boundary{
        minimumCalories, maximumCalories,
        m_proteinMinimum, m_proteinMaximum,
        m_lipidMinimum, m_lipidMaximum,
        m_carbohydrateMinimum, m_carbohydrateMaximum
    };
    MFCPP::Solver::Generate(model, boundary, quantityBounds);
    if (!MFCPP::Solver::Solve(solution, model)) {
        emit errorOccurred(QStringLiteral("Không thể tìm thấy thực đơn phù hợp. Vui lòng chọn lại món ăn hoặc điều chỉnh lượng calo."));
        return;
    }

    QString result = QStringLiteral("Thành công tìm thấy phương án tối ưu phù hợp\n\nThực đơn của bạn:\n");
    double totalCost = 0.0;
    double totalKcal = 0.0;
    double totalProtein = 0.0;
    double totalLipid = 0.0;
    double totalCarbohydrate = 0.0;
    if (solution.size() != quantityBounds.size()) {
        MFCPP::Log::ErrorPrint("Solver returned a different number of portions than selected foods");
        emit errorOccurred(QStringLiteral("Không thể đọc đầy đủ kết quả thực đơn. Vui lòng thử lại."));
        return;
    }
    for (size_t i = 0; i < quantityBounds.size(); ++i) {
        const int64_t quantity = solution[i];
        if (quantity == 0) continue;

        const Food& food = MFCPP::Database::getFood(quantityBounds[i].foodId);
        if (quantity == 1) {
            result += QString::fromStdString(fmt::format("{}x {} ({}k VND)\n", quantity, food.name, food.price));
            MFCPP::Log::InfoPrint(fmt::format("{}x {} ({}k)", quantity, food.name, food.price));
        } else {
            result += QString::fromStdString(fmt::format("{}x {} ({}*{}k VND)\n", quantity, food.name, quantity, food.price));
            MFCPP::Log::InfoPrint(fmt::format("{}x {} ({}*{}k)", quantity, food.name, quantity, food.price));
        }
        totalCost += quantity * food.price;
        totalKcal += quantity * food.kcal;
        totalProtein += quantity * food.protein;
        totalLipid += quantity * food.lipid;
        totalCarbohydrate += quantity * food.carbohydrate;
    }
    result += QString::fromStdString(fmt::format("\nChi phí: {}k VND", totalCost));
    MFCPP::Log::InfoPrint(fmt::format("Price: {}k", totalCost));
    emit resultReady(result, totalKcal, totalProtein, totalLipid, totalCarbohydrate);
}
