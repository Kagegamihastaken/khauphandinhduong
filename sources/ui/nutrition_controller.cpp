#include "ui/nutrition_controller.hpp"

#include <Highs.h>
#include <fmt/format.h>
#include <magic_enum/magic_enum.hpp>
#include <model/HighsModel.h>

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
    MFCPP::Log::InfoPrint("Calculating dinh duong...");
    m_proteinMinimum = minimumCalories * 0.1 / 4.0;
    m_proteinMaximum = maximumCalories * 0.35 / 4.0;
    m_lipidMinimum = minimumCalories * 0.2 / 9.0;
    m_lipidMaximum = maximumCalories * 0.3 / 9.0;
    m_carbohydrateMinimum = minimumCalories * 0.45 / 4.0;
    m_carbohydrateMaximum = maximumCalories * 0.65 / 4.0;
    emit nutritionChanged();
}

void NutritionController::findOptimalPlan(const double minimumCalories, const double maximumCalories,
                                           const QVariantList& selectedFoodIds) {
    if (selectedFoodIds.isEmpty()) {
        emit errorOccurred(QStringLiteral("Vui lòng chọn ít nhất một món ăn trước khi tìm thực đơn."));
        return;
    }
    if (minimumCalories > maximumCalories) {
        emit errorOccurred(QStringLiteral("Mức calo tối thiểu không được lớn hơn mức tối đa."));
        return;
    }

    calculateNutrition(minimumCalories, maximumCalories);

    MFCPP::Log::InfoPrint("Selected Food:");
    MFCPP::Database::setAllFoodSelected(false);
    for (const QVariant& value : selectedFoodIds) {
        const auto id = static_cast<FoodID>(value.toInt());
        MFCPP::Database::setFoodSelected(id, true);
        MFCPP::Log::InfoPrint(fmt::format("FoodID: {}, Name: {}", value.toInt(),
                                          MFCPP::Database::getFood(id).name));
    }

    HighsModel model;
    std::vector<int64_t> solution;
    const MFCPP::Solver::Boundary boundary{
        minimumCalories, maximumCalories,
        m_proteinMinimum, m_proteinMaximum,
        m_lipidMinimum, m_lipidMaximum,
        m_carbohydrateMinimum, m_carbohydrateMaximum
    };
    MFCPP::Solver::Generate(model, boundary);
    if (!MFCPP::Solver::Solve(solution, model)) {
        emit errorOccurred(QStringLiteral("Không thể tìm thấy thực đơn phù hợp. Vui lòng chọn lại món ăn hoặc điều chỉnh lượng calo."));
        return;
    }

    QString result = QStringLiteral("Thành công tìm thấy phương án tối ưu phù hợp\n\nThực đơn của bạn:\n");
    double totalCost = 0.0;
    size_t solutionIndex = 0;
    constexpr auto entries = magic_enum::enum_entries<FoodID>();
    for (const auto& [id, name] : entries) {
        Q_UNUSED(name);
        if (id == FoodID::FOOD_NULL) continue;
        if (MFCPP::Database::getFoodSelected(id) == 0) continue;
        if (solutionIndex >= solution.size()) {
            MFCPP::Log::ErrorPrint("Solver returned fewer portions than selected foods");
            emit errorOccurred(QStringLiteral("Không thể đọc đầy đủ kết quả thực đơn. Vui lòng thử lại."));
            return;
        }
        const int64_t quantity = solution[solutionIndex++];
        if (quantity == 0) continue;

        const Food& food = MFCPP::Database::getFood(id);
        if (quantity == 1) {
            result += QString::fromStdString(fmt::format("{}x {} ({}k)\n", quantity, food.name, food.price));
            MFCPP::Log::InfoPrint(fmt::format("{}x {} ({}k)", quantity, food.name, food.price));
        } else {
            result += QString::fromStdString(fmt::format("{}x {} ({}*{}k)\n", quantity, food.name, quantity, food.price));
            MFCPP::Log::InfoPrint(fmt::format("{}x {} ({}*{}k)", quantity, food.name, quantity, food.price));
        }
        totalCost += quantity * food.price;
    }
    result += QString::fromStdString(fmt::format("\nChi phí: {}k VND", totalCost));
    MFCPP::Log::InfoPrint(fmt::format("Price: {}k", totalCost));
    emit resultReady(result);
}
