#include <QGuiApplication>
#include <QQuickStyle>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "common/logging.hpp"
#include <config.h>
#include <cpptrace/from_current.hpp>
#include "common/handler.hpp"
#include "common/io.hpp"
#include "common/database.hpp"
#include "ui/nutrition_controller.hpp"

#if DEVELOPMENT_BUILD
int main(int argc, char** argv) {
#else
int WinMain(int argc, char** argv) {
#endif
    MFCPP::Handler::HandlerInit();
    int exit_code = 0;
    CPPTRACE_TRY {
        MFCPP::Log::SuccessPrint(fmt::format("Version: {}", PROJECT_VERSION));
        MFCPP::IO::Init();
        MFCPP::Database::Init();
        QQuickStyle::setStyle(QStringLiteral("Basic"));
        QGuiApplication app(argc, argv);
        app.setQuitOnLastWindowClosed(true);
        NutritionController controller;
        QQmlApplicationEngine engine;
        engine.rootContext()->setContextProperty("nutritionController", &controller);
        QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                         &app, [] { QCoreApplication::exit(EXIT_FAILURE); },
                         Qt::QueuedConnection);
        engine.loadFromModule("NutritionApp", "Main");
        exit_code = app.exec();
        MFCPP::Log::InfoPrint("Application closing...");
    } CPPTRACE_CATCH (std::exception& e) {
        MFCPP::Log::ExceptionPrint(&e);
        MFCPP::Log::printCurrentTrace();
        return EXIT_FAILURE;
    }
    MFCPP::IO::Deinit();
    return 0;
}
