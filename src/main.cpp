#include "activity.h"
#include "device.h"
#include "alarmmodel.h"
#include "hardware.h"
#include "ringer.h"
#include "settings.h"

#include <QCommandLineParser>
#include <QDir>
#include <QFont>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSocketNotifier>
#include <QStandardPaths>
#include <QTimer>

#include <csignal>
#include <memory>
#include <sys/socket.h>
#include <unistd.h>

// SIGTERM (systemctl stop/reboot) must exit cleanly so charging is re-enabled.
// SIGUSR1 saves a screenshot of the real screen to /tmp/phone-clock.png
// (tools/screenshot.sh fetches it).
static int sigFd[2];
static void onSignal(int sig)
{
    char c = sig == SIGUSR1 ? 2 : 1;
    [[maybe_unused]] auto n = ::write(sigFd[0], &c, 1);
}

static QString dataDir()
{
    QString dir = qEnvironmentVariable("PHONE_CLOCK_DATA");
    if (dir.isEmpty())
        dir = geteuid() == 0 ? QStringLiteral("/var/lib/phone-clock")
                             : QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    return dir;
}

int main(int argc, char *argv[])
{
    const DeviceConfig device = DeviceConfig::load();
    if (device.kiosk) {
        // Full screen straight on the display (no desktop). The systemd unit
        // sets the same, so starting it by hand also works.
        if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM"))
            qputenv("QT_QPA_PLATFORM", "eglfs");
        if (qEnvironmentVariableIsEmpty("QT_QPA_EGLFS_INTEGRATION"))
            qputenv("QT_QPA_EGLFS_INTEGRATION", "eglfs_kms");
        qputenv("QT_QPA_EGLFS_HIDECURSOR", "1");
        // Size everything like an Android phone: ~411 dp across the short side.
        const double scale = device.scale > 0 ? device.scale : DeviceConfig::screenScale();
        if (qEnvironmentVariableIsEmpty("QT_SCALE_FACTOR") && scale > 0)
            qputenv("QT_SCALE_FACTOR", QByteArray::number(scale, 'f', 3));
    }

    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("phone-clock");
    QGuiApplication::setApplicationVersion(APP_VERSION);
    QQuickStyle::setStyle("Material");
    QGuiApplication::setFont(QFont("Roboto"));

    QCommandLineParser parser;
    parser.setApplicationDescription("Fullscreen clock and alarm for an old phone");
    parser.addHelpOption();
    QCommandLineOption shots("screenshots", "Render every screen to PNG files in <dir> and exit.", "dir");
    parser.addOption(shots);
    parser.process(app);

    const QString dir = dataDir();
    Settings settings(dir);
    AlarmModel alarms(dir);
    Hardware hw(dir, &settings, device);
    hw.restoreClock();
    if (device.kiosk)
        hw.setWifi(settings.flag("wifi"));
    Ringer ringer(&settings, &alarms, &hw, device);
    Activity activity;
    app.installEventFilter(&activity);

    QQmlApplicationEngine engine;
    if (::socketpair(AF_UNIX, SOCK_STREAM, 0, sigFd) == 0) {
        auto *notifier = new QSocketNotifier(sigFd[1], QSocketNotifier::Read, &app);
        QObject::connect(notifier, &QSocketNotifier::activated, &app, [&engine] {
            char c = 0;
            if (::read(sigFd[1], &c, 1) == 1 && c == 2) {
                if (auto *w = qobject_cast<QQuickWindow *>(engine.rootObjects().value(0)))
                    w->grabWindow().save("/tmp/phone-clock.png");
            } else {
                QCoreApplication::quit();
            }
        });
        std::signal(SIGTERM, onSignal);
        std::signal(SIGINT, onSignal);
        std::signal(SIGUSR1, onSignal);
    }
    QObject::connect(&app, &QGuiApplication::aboutToQuit, [&] {
        ringer.dismiss();
        hw.shutdown();
    });

    engine.rootContext()->setContextProperty("AppSettings", &settings);
    engine.rootContext()->setContextProperty("Alarms", &alarms);
    engine.rootContext()->setContextProperty("Hw", &hw);
    engine.rootContext()->setContextProperty("Ringer", &ringer);
    engine.rootContext()->setContextProperty("Activity", &activity);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("PhoneClock", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    if (parser.isSet(shots)) {
        // Walk through every screen, grab it, save it.
        ringer.setSilent(true);
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        const QString out = parser.value(shots);
        QDir().mkpath(out);
        const QStringList names{"clock", "alarm", "alarm-expanded", "picker", "settings", "ring", "saver", "power", "clock-light",
                                "clock-analog"};
        auto step = std::make_shared<int>(0);
        auto *timer = new QTimer(&app);
        QObject::connect(timer, &QTimer::timeout, [=, &app] {
            const int i = *step / 2;
            if (i >= names.size()) {
                app.quit();
                return;
            }
            if (*step % 2 == 0)
                QMetaObject::invokeMethod(window, "snapshot", Q_ARG(QVariant, names[i]));
            else
                window->grabWindow().save(QDir(out).filePath(names[i] + ".png"));
            ++*step;
        });
        timer->start(900);
    }

    return app.exec();
}
