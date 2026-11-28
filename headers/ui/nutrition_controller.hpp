#ifndef KHAUPHANDINHDUONG_NUTRITION_CONTROLLER_HPP
#define KHAUPHANDINHDUONG_NUTRITION_CONTROLLER_HPP

#include <QObject>
#include <QString>
#include <QVariantList>

class NutritionController final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList foodOptions READ foodOptions CONSTANT)
    Q_PROPERTY(double proteinMinimum READ proteinMinimum NOTIFY nutritionChanged)
    Q_PROPERTY(double proteinMaximum READ proteinMaximum NOTIFY nutritionChanged)
    Q_PROPERTY(double lipidMinimum READ lipidMinimum NOTIFY nutritionChanged)
    Q_PROPERTY(double lipidMaximum READ lipidMaximum NOTIFY nutritionChanged)
    Q_PROPERTY(double carbohydrateMinimum READ carbohydrateMinimum NOTIFY nutritionChanged)
    Q_PROPERTY(double carbohydrateMaximum READ carbohydrateMaximum NOTIFY nutritionChanged)

public:
    explicit NutritionController(QObject* parent = nullptr);

    [[nodiscard]] QVariantList foodOptions() const;
    [[nodiscard]] double proteinMinimum() const;
    [[nodiscard]] double proteinMaximum() const;
    [[nodiscard]] double lipidMinimum() const;
    [[nodiscard]] double lipidMaximum() const;
    [[nodiscard]] double carbohydrateMinimum() const;
    [[nodiscard]] double carbohydrateMaximum() const;

    Q_INVOKABLE void calculateNutrition(double minimumCalories, double maximumCalories);
    Q_INVOKABLE void setProteinMinimum(double value);
    Q_INVOKABLE void setProteinMaximum(double value);
    Q_INVOKABLE void setLipidMinimum(double value);
    Q_INVOKABLE void setLipidMaximum(double value);
    Q_INVOKABLE void setCarbohydrateMinimum(double value);
    Q_INVOKABLE void setCarbohydrateMaximum(double value);
    Q_INVOKABLE void findOptimalPlan(double minimumCalories, double maximumCalories,
                                     const QVariantList& selectedFoodIds);

signals:
    void nutritionChanged();
    void resultReady(const QString& result, double kcal, double protein, double lipid,
                     double carbohydrate);
    void errorOccurred(const QString& message);

private:
    double m_proteinMinimum = 0.0;
    double m_proteinMaximum = 0.0;
    double m_lipidMinimum = 0.0;
    double m_lipidMaximum = 0.0;
    double m_carbohydrateMinimum = 0.0;
    double m_carbohydrateMaximum = 0.0;
};

#endif
